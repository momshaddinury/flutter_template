import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_template/src/core/base/result.dart';
import 'package:flutter_template/src/domain/entities/paged.dart';
import 'package:flutter_template/src/domain/failures/business_failure.dart';
import 'package:flutter_template/src/presentation/core/pagination/pagination_notifier.dart';
import 'package:flutter_template/src/presentation/core/pagination/pagination_state.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Response = Result<Paged<String>, BusinessFailure>;

/// Stands in for the data layer: every page request is recorded by its
/// (test-only) key in [keys] and answered by the test through [complete].
/// The notifier never sees a key, only the loaders [page] builds.
class _FakeLoader {
  final List<int?> keys = [];
  final List<Completer<_Response>> _pending = [];

  LoadPage<String> load(int? key) => () {
    keys.add(key);
    final completer = Completer<_Response>();
    _pending.add(completer);
    return completer.future;
  };

  /// A page whose `next` requests [next], or ends the list when `null`.
  _Response page(List<String> items, int? next) =>
      Success(Paged(items: items, next: next == null ? null : load(next)));

  /// Answers the oldest unanswered request.
  Future<void> complete(_Response response) async {
    _pending.removeAt(0).complete(response);
    await pumpEventQueue();
  }
}

class _TestPager extends AsyncNotifier<PaginationState<String>>
    with PaginationNotifier<String> {
  _TestPager(this._loader, this._identity);

  final _FakeLoader _loader;
  final ItemIdentity<String>? _identity;

  @override
  Future<PaginationState<String>> build() => loadFirstPage(_loader.load(null));

  @override
  ItemIdentity<String>? get identity => _identity;
}

({
  ProviderContainer container,
  AsyncNotifierProvider<_TestPager, PaginationState<String>> provider,
})
_setUp(_FakeLoader loader, {ItemIdentity<String>? identity}) {
  final provider = AsyncNotifierProvider<_TestPager, PaginationState<String>>(
    () => _TestPager(loader, identity),
  );
  final container = ProviderContainer(retry: (retryCount, error) => null);
  addTearDown(container.dispose);
  // Keep the provider alive the way a watching widget would.
  container.listen(provider, (previous, next) {});

  return (container: container, provider: provider);
}

const _failure = BusinessFailure.unreachable();

void main() {
  test('build loads the first page', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);
    expect(container.read(provider).isLoading, isTrue);

    await loader.complete(loader.page(['a', 'b'], 2));

    final state = container.read(provider).requireValue;
    expect(state.items, ['a', 'b']);
    expect(state.hasMore, isTrue);
    expect(loader.keys, [null]);
  });

  test('a failed first page is the AsyncError', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);

    await loader.complete(const Error(_failure));

    expect(container.read(provider).error, _failure);
  });

  test('pages append until the key runs out', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);
    final notifier = container.read(provider.notifier);
    await loader.complete(loader.page(['a'], 1));

    unawaited(notifier.loadNextPage());
    expect(container.read(provider).requireValue.isLoadingNextPage, isTrue);
    await loader.complete(loader.page(['b'], null));

    final state = container.read(provider).requireValue;
    expect(state.items, ['a', 'b']);
    expect(state.hasMore, isFalse);
    expect(state.isLoadingNextPage, isFalse);

    await notifier.loadNextPage();
    expect(loader.keys, [null, 1], reason: 'complete list: no request');
  });

  test('concurrent next-page calls send one request', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);
    final notifier = container.read(provider.notifier);
    await loader.complete(loader.page(['a'], 1));

    unawaited(notifier.loadNextPage());
    unawaited(notifier.loadNextPage());
    unawaited(notifier.loadNextPage());

    expect(loader.keys, [null, 1]);
  });

  test('no next page while the first page is loading', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);

    await container.read(provider.notifier).loadNextPage();

    expect(loader.keys, [null]);
  });

  test(
    'a failed next page keeps the items and retries the same page',
    () async {
      final loader = _FakeLoader();
      final (:container, :provider) = _setUp(loader);
      final notifier = container.read(provider.notifier);
      await loader.complete(loader.page(['a'], 1));

      unawaited(notifier.loadNextPage());
      await loader.complete(const Error(_failure));

      var state = container.read(provider).requireValue;
      expect(state.items, ['a']);
      expect(state.hasMore, isTrue);
      expect(state.nextPageError, _failure);

      unawaited(notifier.loadNextPage());
      await loader.complete(loader.page(['b'], null));

      state = container.read(provider).requireValue;
      expect(loader.keys, [null, 1, 1]);
      expect(state.items, ['a', 'b']);
      expect(state.nextPageError, isNull);
    },
  );

  test('a next page in flight during a refresh is dropped', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);
    await loader.complete(loader.page(['a'], 1));

    unawaited(container.read(provider.notifier).loadNextPage());
    container.invalidate(provider);
    await pumpEventQueue();
    expect(loader.keys, [null, 1, null]);

    // The stale next page answers first, then the refreshed first page.
    await loader.complete(loader.page(['stale'], 2));
    expect(container.read(provider).isRefreshing, isTrue);
    await loader.complete(loader.page(['fresh'], 1));

    final state = container.read(provider).requireValue;
    expect(state.items, ['fresh']);
    expect(state.isLoadingNextPage, isFalse);
  });

  test('a failed refresh keeps the previous items', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);
    await loader.complete(loader.page(['a'], 1));

    container.invalidate(provider);
    await pumpEventQueue();
    await loader.complete(const Error(_failure));

    final value = container.read(provider);
    expect(value.error, _failure);
    expect(value.value?.items, ['a']);
  });

  test(
    'after a failed refresh, the next page continues the old items',
    () async {
      final loader = _FakeLoader();
      final (:container, :provider) = _setUp(loader);
      await loader.complete(loader.page(['a'], 1));
      container.invalidate(provider);
      await pumpEventQueue();
      await loader.complete(const Error(_failure));

      unawaited(container.read(provider.notifier).loadNextPage());
      await loader.complete(loader.page(['b'], null));

      expect(loader.keys, [null, null, 1]);
      expect(container.read(provider).requireValue.items, ['a', 'b']);
    },
  );

  test('an identity drops items repeated across pages', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader, identity: (item) => item);
    await loader.complete(loader.page(['a', 'b'], 2));

    unawaited(container.read(provider.notifier).loadNextPage());
    await loader.complete(loader.page(['b', 'c'], null));

    expect(container.read(provider).requireValue.items, ['a', 'b', 'c']);
  });

  test('without an identity, repeated items are kept', () async {
    final loader = _FakeLoader();
    final (:container, :provider) = _setUp(loader);
    await loader.complete(loader.page(['a', 'b'], 2));

    unawaited(container.read(provider.notifier).loadNextPage());
    await loader.complete(loader.page(['b'], null));

    expect(container.read(provider).requireValue.items, ['a', 'b', 'b']);
  });
}
