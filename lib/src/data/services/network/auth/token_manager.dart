import 'dart:async';

import 'package:dio/dio.dart';

import '../../../../core/logger/log.dart';
import 'token_store.dart';

/// In-memory cache over a [TokenStore] with single-flight refresh.
///
/// The constructor starts the store read; readers await it once, then
/// read from memory. Writes are write-through: memory updates *after* the
/// store does, so a failed write cannot leave memory ahead of disk.
/// Refresh is single-flight — concurrent callers share one HTTP roundtrip
/// via an inflight [Completer]; while a [refresh] is in progress, later
/// callers await its outcome.
///
/// A refresh belongs to the session it started in. [persist] and [clear]
/// each begin a new session, so a refresh still waiting on the network
/// when the user logs out (or logs in again) is abandoned: its reply can
/// neither write the old session's tokens back nor clear the new ones.
/// It fails with [RefreshSupersededException].
///
/// Refresh uses the same transport [Dio] as ordinary requests. The
/// refresh call is *unmarked*, which defaults to `RequestAuth.public`, so
/// the auth-header interceptor skips it; this class sends the refresh
/// token itself (see [_performRefresh] for the backend contract).
class TokenManager {
  TokenManager({
    required this._store,
    required this._transport,
    required this._refreshEndpoint,
  }) {
    _ready = _load();
  }

  final TokenStore _store;
  final Dio _transport;
  final String _refreshEndpoint;

  late final Future<void> _ready;
  String? _accessToken;
  String? _refreshToken;
  Completer<String>? _inflightRefresh;

  /// Counts sessions. [persist] and [clear] move it on synchronously, so
  /// a refresh can tell that the session it started in has ended.
  int _session = 0;

  /// Token writes run one at a time through this chain, so a refresh
  /// that is committing its tokens cannot interleave with a [persist] or
  /// a [clear].
  Future<void> _writes = Future.value();

  Future<String?> get accessToken async {
    await _ready;
    return _accessToken;
  }

  Future<String?> get refreshToken async {
    await _ready;
    return _refreshToken;
  }

  /// Stores [access] (and optionally [refresh]) in memory and the underlying
  /// store. Call after a successful login or signup response.
  ///
  /// Unlike reads (which swallow store errors and return null), a store
  /// *write* failure propagates by design: memory only updates after the
  /// store does, so a keystore failure surfaces as a failed login instead
  /// of a session that silently disappears on the next launch.
  Future<void> persist({required String access, String? refresh}) {
    _startSession();

    return _serialized(() async {
      await _store.write(.access, access);
      _accessToken = access;
      if (refresh != null) {
        await _store.write(.refresh, refresh);
        _refreshToken = refresh;
      }
    });
  }

  /// Refreshes the access token. Concurrent callers share one HTTP roundtrip.
  ///
  /// On success the new access token is persisted and returned. On failure
  /// the underlying error rethrows — but what happens to the stored tokens
  /// depends on *why* the refresh failed:
  ///
  /// - **Auth-definitive** — the server rejected the refresh token (400/401/
  ///   403), the success response was malformed, or no refresh token exists.
  ///   The session is over; both tokens are [clear]ed.
  /// - **Transient** — timeout, connection error, 5xx, or any other fault
  ///   that proves nothing about the token's validity. Tokens are *kept*:
  ///   a momentary network failure or a refresh-endpoint outage must not
  ///   log the user out. The next 401 triggers a fresh attempt.
  /// - **Superseded** — the session ended while the refresh was in flight.
  ///   Nothing is written or cleared; see [RefreshSupersededException].
  Future<String> refresh() async {
    await _ready;
    // Let a queued persist or clear land first, so the refresh sends the
    // token of the session it is counted in.
    await _writes;

    final existing = _inflightRefresh;
    if (existing != null) return existing.future;

    final completer = Completer<String>();
    _inflightRefresh = completer;
    unawaited(_runRefresh(completer, _session));
    return completer.future;
  }

  Future<void> _runRefresh(Completer<String> completer, int session) async {
    try {
      final newAccess = await _performRefresh(session);
      completer.complete(newAccess);
    } catch (e, stackTrace) {
      // A rejection that arrives after the session ended says nothing
      // about the tokens stored now, so it must not clear them.
      if (session == _session && endsSession(e)) {
        try {
          await clear();
        } catch (clearError, clearStack) {
          Log.error('TokenManager.clear failed: $clearError\n$clearStack');
        }
      }
      completer.completeError(e, stackTrace);
    } finally {
      if (identical(_inflightRefresh, completer)) _inflightRefresh = null;
    }
  }

  /// Whether a refresh failure proves the session is over. Clearing tokens
  /// is destructive, so the default is to keep them: only an explicit
  /// rejection of the refresh token (400/401/403) or a [StateError] from
  /// [_performRefresh] (no refresh token, malformed success response)
  /// qualifies. Timeouts, connection errors, and 5xx are transient.
  bool endsSession(Object error) {
    if (error is StateError) return true;
    if (error is DioException && error.type == DioExceptionType.badResponse) {
      return switch (error.response?.statusCode) {
        400 || 401 || 403 => true,
        _ => false,
      };
    }

    return false;
  }

  /// Empties memory and the underlying store.
  Future<void> clear() {
    _startSession();

    return _serialized(() async {
      _accessToken = null;
      _refreshToken = null;
      await _store.clear();
    });
  }

  /// Ends the current session: a refresh still in flight is abandoned,
  /// and the next [refresh] call starts its own roundtrip.
  void _startSession() {
    _session++;
    _inflightRefresh = null;
  }

  /// Runs [write] after the initial load and after every earlier write.
  /// A failed write does not block the ones queued behind it.
  Future<void> _serialized(Future<void> Function() write) {
    final result = _writes.then((_) => _ready).then((_) => write());
    _writes = result.then<void>((_) {}, onError: (_) {});

    return result;
  }

  Future<void> _load() async {
    try {
      _accessToken = await _store.read(.access);
      _refreshToken = await _store.read(.refresh);
    } catch (e, stackTrace) {
      Log.error('TokenManager._load failed: $e\n$stackTrace');
    }
  }

  Future<String> _performRefresh(int session) async {
    final refreshToken = _refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) {
      throw StateError('No refresh token available');
    }

    final response = await _transport.post<dynamic>(
      _refreshEndpoint,
      data: {'refreshToken': refreshToken},
    );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw StateError('Refresh response was not a JSON object');
    }

    final newAccess = data['accessToken'];
    if (newAccess is! String || newAccess.isEmpty) {
      throw StateError('Refresh response missing accessToken');
    }

    await _serialized(() async {
      if (session != _session) throw const RefreshSupersededException();

      await _store.write(.access, newAccess);
      _accessToken = newAccess;

      final newRefresh = data['refreshToken'];
      if (newRefresh is String && newRefresh.isNotEmpty) {
        await _store.write(.refresh, newRefresh);
        _refreshToken = newRefresh;
      }
    });

    return newAccess;
  }
}

/// Thrown by [TokenManager.refresh] when the session the refresh started
/// in ended (logout, or a new login) before the server replied. The reply
/// was discarded; the stored tokens are whatever the newer session left.
class RefreshSupersededException implements Exception {
  const RefreshSupersededException();

  @override
  String toString() => 'Token refresh was superseded by a newer session';
}
