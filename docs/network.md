# Network layer

How the template talks to a server: Retrofit call sites, a dio interceptor pipeline that handles auth invisibly, and a set of providers you override instead of editing transport code.

## The one rule at call sites

Repositories call Retrofit methods on `RestClient` and nothing else. No `dio.get`/`dio.post`, no token handling, no retry logic. Everything below this line is infrastructure the call site never sees.

```dart
final response = await remote.currentUser(); // token attach + 401 retry happen inside
```

## Marking endpoints: `RequestAuth`

One annotation on the Retrofit endpoint is the single source of truth for how a request participates in authentication. Both the header interceptor and the 401-retry interceptor read it.

```dart
/// Unmarked → RequestAuth.public: never carries a token.
@POST(Endpoints.login)
Future<HttpResponse> login(@Body() Map<String, dynamic> request);

/// Protected: bearer attached; 401 triggers refresh + replay.
@Extra({requestAuthKey: RequestAuth.protected})
@GET(Endpoints.currentUser)
Future<HttpResponse> currentUser();
```

Three modes:

- **`public`** (and every unmarked endpoint) — the interceptor never *attaches* a token, even when one exists. Login, signup, password reset, and the refresh call itself. A manually set `Authorization` header passes through untouched, so do not set one on public endpoints.
- **`optional`** — attach the token when one exists, proceed anonymously otherwise. For endpoints that serve guests but personalize for signed-in users.
- **`protected`** — attach the token; with no token available (and no recoverable refresh token), reject with `MissingAccessTokenException`, which the failure chain turns into `BusinessFailure.unauthenticated` — the session-expired UX path.

Unmarked-means-public is deliberate: the refresh call runs on the same transport with no extras, so "unmarked never carries a token" keeps the refresh path safe by construction. The cost is remembering to mark protected endpoints — a missing annotation fails loudly (401 on first use) rather than leaking a token.

## The pipeline

`DioBuilder` (in `lib/src/data/services/network/transport/dio_builder.dart`) assembles the transport. Interceptors run in this order:

1. **`LocaleHeaderInterceptor`** — stamps `Accept-Language` from the locale resolver wired in `externals.dart`.
2. **`AuthHeaderInterceptor`** — reads the endpoint's `RequestAuth` mode and attaches `Authorization: Bearer <token>`. When the access token is missing but a refresh token exists, it first attempts a recovery refresh so a lost access token heals silently.
3. **`ErrorAttachmentInterceptor`** — parses failing bodies via `ServerErrorParser` and attaches the structured `ServerError` to `DioException.error`, so nothing downstream reparses the body.
4. **Your extras** (`DioBuilder`'s `extraInterceptors` argument) — the seam for telemetry (Sentry, Datadog, Firebase Performance) and any other cross-cutting concern. Positioned here so your interceptor sees the enriched request (bearer attached) and the parsed error.
5. **Logger** (`DioBuilder`'s `logger` argument) — see "Logging and redaction".
6. **`RefreshRetryInterceptor`** — last, so the logger has already recorded the failed attempt before the refresh + replay.

## The refresh contract

`TokenManager` owns tokens: an in-memory cache over a pluggable `TokenStore` (default: `flutter_secure_storage`), with single-flight refresh — concurrent callers share one HTTP roundtrip.

On a 401 whose request went out carrying a token, `RefreshRetryInterceptor` refreshes and replays the request once through the full chain. Guard rails:

- **One refresh + one replay per request.** The replay is stamped so its own 401 propagates instead of looping.
- **A late 401 never double-refreshes.** If the failed request carried a token that is no longer current (it raced a refresh that completed meanwhile), the interceptor replays directly with the fresh token — one rotation per expiry, even across concurrent requests. This matters on backends with single-use refresh tokens.
- **Anonymous 401s propagate untouched.** A guest hitting a members-only endpoint is a server signal, not a refresh trigger.
- **One-shot bodies (`FormData`) are not replayed** — the upload must be re-initiated by the caller.
- **Refresh failure ≠ logout.** Only an auth-definitive outcome — the server rejecting the refresh token (400/401/403), a malformed success response, or no refresh token at all — clears stored tokens. A timeout, connection error, or 5xx keeps them: a network blip or a refresh-endpoint outage must not log the user out.
- **A failed refresh says why the request failed.** When the session is over, the request fails with its original 401, which the UI maps to "Sign in again". When the refresh failed for a passing reason, the request fails with that reason (timeout, no connection, 5xx) instead, so the UI offers a retry rather than a sign-in the user does not need.
- **A refresh belongs to the session it started in.** `persist` and `clear` each start a new session. A refresh still waiting on the network when the user logs out, or logs in again, is abandoned: its reply cannot write the old tokens back, and a late rejection cannot clear the new ones.

The wire contract is the one backend-specific piece: a `POST` to `Endpoints.refreshToken` (`/auth/refresh`) with `{"refreshToken": …}` in the body, response parsed for `accessToken` (required) and `refreshToken` (optional rotation). All of it lives in `TokenManager._performRefresh` — the single method to adapt when your backend differs.

Session lifecycle from the app side: `tokens.persist(...)` after login, `tokens.clear()` on logout, and `restoreSession()` at startup, which clears a previous run's tokens unless the user asked to be remembered (see `AuthenticationRepositoryImpl`). The router's session gate reads the stored refresh token — the tokens, not a cached flag, decide whether the user is signed in.

## Logging and redaction

The default logger is `pretty_dio_logger`, gated to debug builds and configured without request headers, so the bearer token never prints. Its package defaults do print response bodies — including the tokens in login and refresh responses, and personal data such as the name and email in the profile response — which suits local debugging but not a shared log sink.

The pipeline itself guarantees nothing here: whatever interceptor you pass as `DioBuilder`'s `logger` sees the real request, bearer token included, and owns its release gate and redaction. Two alternatives ship with the template: `DebugLoggerInterceptor`, the strict option (no bodies, no header values, debug-only — for compliance-sensitive work or shared sinks), and `null`, which disables request logging entirely.

## The adaptation points

All are arguments to `DioBuilder` inside the `networkStack` provider in `lib/src/core/di/providers/externals.dart`; edit them there, never in transport code.

| Argument | Default | Change to |
|---|---|---|
| `config` | `Endpoints.base`, 10 s timeouts | Switch base URL per flavor, tune timeouts, add default headers |
| `errorParser` | `DefaultServerErrorParser` (`{message, statusCode | code}` envelope; whole body kept in `ServerError.details`) | Match your backend's error envelope |
| `localeResolver` | Reads the locale repository | Source `Accept-Language` differently |
| `extraInterceptors` | `[]` | Add telemetry or other cross-cutting interceptors |
| `logger` | Debug-gated `PrettyDioLogger` (no request headers) | Swap in `DebugLoggerInterceptor` (strict), another logger, or `null` to silence |

(`store` is a sixth, rarely needed: swap secure storage for another `TokenStore`.)

One override provider remains outside `DioBuilder`: `crashReporterProvider` (default `LoggingCrashReporter`) — override it to ship crash telemetry (Crashlytics, Sentry) for reported bugs.

## Error flow

The transport never surfaces raw exceptions to features. The chain is:

```
DioException (+attached ServerError)
  → Object.toInfraFailure()        // data/failures/exception_classifier.dart
  → InfraFailure.toBusinessFailure() // data/failures/infra_failure_mapper.dart
  → Result<T, BusinessFailure>       // via Repository.asyncGuard
  → FailureUIModel                   // presentation/core/failure/, at render time
```

The last arrow is the presentation boundary: `BusinessFailureUIMapper` turns the domain failure into finished, localized copy plus a recovery action, and `FailureView` renders it — degrading to a generic model for errors that are not a `BusinessFailure` at all. No user-facing copy lives on the domain type; a server-provided message still takes precedence over the generic localized text.

That chain is the recoverable path, and it only handles `Exception`s. A Dart `Error` (a programmer bug — null dereference, bad cast) takes a different path: `Repository` reports it to `crashReporterProvider`, rethrows it with its original stack in debug builds, and folds it to `BusinessFailure.defect` in release. Uncaught errors outside repositories reach the same reporter through `installGlobalErrorHandlers`, wired in `lib/src/core/bootstrap.dart`. Swap `crashReporterProvider` for a Crashlytics- or Sentry-backed implementation to ship crash telemetry.

Endpoints where a specific failure is a valid business outcome (a 404 that means "nothing set") use the guards' `recover` hook instead of hand-written `try`/`catch` — see `Repository`'s doc comment for the contract.

## Cancellation

The template ships no request-cancellation helper, on purpose. Riverpod's provider lifecycle already prevents the stale-response bug cancellation usually targets: when a provider is invalidated or disposed, a late response resolves into state nobody reads. Cancelling also saves little on typical small JSON calls — the server has already processed the request by the time the client cancels.

If your app moves large payloads (uploads, downloads, media) or drives aggressive search-as-you-type, add cancellation as a domain concept rather than passing dio's `CancelToken` through the layers: define a small pure-Dart `CancellationToken` interface in `domain/`, bridge it to a dio `CancelToken` inside the repository implementation, give the Retrofit endpoint a `@CancelRequest()` parameter, and expose a `Ref` extension in the presentation layer that cancels on dispose. The failure pipeline already maps a cancelled request to its own failure variant.

## Testing

`test/data/services/network/` shows the patterns (shared fakes live in its `helpers.dart`; `test/integration/dummyjson_smoke.dart` runs the stack against the live demo API):

- **Stub the adapter, not Dio**: `http_mock_adapter`'s `DioAdapter` with header-matched stubs lets one test distinguish the original request from its replay (`dio_builder_test.dart`).
- **Swap the whole stack in DI tests**: override `networkStackProvider` with `(transport: stubbedDio, tokens: testTokenManager)` and everything downstream (`restClientServiceProvider`) follows (`rest_client_test.dart`).
- **Count roundtrips with an interceptor**, not stub callbacks — `http_mock_adapter` fires its callback at registration, not per invocation (`refresh_retry_interceptor_test.dart`).
