# Dependency injection

The template wires its dependencies with Riverpod providers. There is no service locator: a class receives what it needs through its constructor, and a provider is the one place that says which implementation that is.

## Structure

```
lib/src/core/di/
├── dependency_injection.dart   # exports the four files below
└── providers/
    ├── externals.dart          # packages and the network stack
    ├── services.dart           # cache and REST client
    ├── repositories.dart       # repository implementations
    └── use_cases.dart          # use cases
```

Each file under `providers/` is an ordinary Dart file with its own imports and its own generated file (`externals.g.dart` and so on). `dependency_injection.dart` only exports them, so the rest of the app imports one file:

```dart
import '../../core/di/dependency_injection.dart';
```

## The chain

A provider depends only on the layer below it:

1. `externals.dart`: `SharedPreferences`, the crash reporter, the network stack and the token manager.
2. `services.dart`: `CacheService` and `RestClient`, built from the externals.
3. `repositories.dart`: each domain repository interface, bound to its implementation in the data layer.
4. `use_cases.dart`: each use case, given the repository it needs.

Feature providers in `presentation/` read use cases, never repositories or services.

## Lifetimes

- Externals, services and repositories are `@Riverpod(keepAlive: true)`. They hold connections and caches that must outlive a screen.
- Use cases are `@riverpod` (auto-dispose). They hold no state, so nothing is lost when one is dropped.

The reasons and the lint settings that go with them are in [ADR 0001](adr/0001-riverpod-provider-usage.md).

## Adding a dependency

Add the provider to the file for its layer:

```dart
// lib/src/core/di/providers/repositories.dart
@Riverpod(keepAlive: true)
OrderRepository orderRepository(Ref ref) {
  return OrderRepositoryImpl(
    remote: ref.watch(restClientServiceProvider),
    crashReporter: ref.watch(crashReporterProvider),
  );
}
```

```dart
// lib/src/core/di/providers/use_cases.dart
@riverpod
GetOrdersUseCase getOrdersUseCase(Ref ref) {
  return GetOrdersUseCase(ref.watch(orderRepositoryProvider));
}
```

Import what the new provider names at the top of that file, then regenerate:

```bash
dart run build_runner build --delete-conflicting-outputs
```

A repository provider must keep `Repository` in its name. Logout resets every provider whose name contains it, so that no data from the last session stays cached.

## In tests

Override the repository and let the real use case run:

```dart
final container = ProviderContainer.test(
  overrides: [
    profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
  ],
);
```
