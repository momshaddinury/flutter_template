import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/base/result.dart';
import '../../../domain/entities/paged.dart';
import 'pagination_state.dart';

/// The reusable pagination mechanics, mixed into a feature's
/// `AsyncNotifier`. The feature returns [loadFirstPage] from `build`,
/// passing its use case's first-page loader; the mixin owns the rest.
///
/// ```dart
/// @riverpod
/// class Products extends _$Products with PaginationNotifier<ProductEntity> {
///   @override
///   Future<PaginationState<ProductEntity>> build(String search) =>
///       loadFirstPage(ref.read(getProductsUseCaseProvider)(search: search));
/// }
/// ```
///
/// Nothing here knows how the backend pages: each loaded page carries the
/// loader for the next one, built by the data layer.
///
/// What Riverpod already provides, and the mixin relies on:
/// - **First page** — `build`; its loading and error are the `AsyncValue`.
/// - **Refresh** — `ref.invalidate(provider)` rebuilds and keeps the
///   previous items while loading, and on failure (`AsyncError` with a
///   value). The previous items keep their own `next`, so loading more
///   after a failed refresh continues from where they left off.
/// - **Query change** — make the query the family argument. A new query
///   is a new provider instance; the old one is disposed.
///
/// What the mixin adds is [loadNextPage]: one request at a time, append
/// on success, keep the items and the loader on failure, and drop a
/// response whose provider was rebuilt or disposed while it was in flight.
mixin PaginationNotifier<T>
    on AnyNotifier<AsyncValue<PaginationState<T>>, PaginationState<T>> {
  /// Override to de-duplicate items across pages.
  ItemIdentity<T>? get identity => null;

  /// The first page, for `build` to return. A failure throws the
  /// `BusinessFailure`, which becomes the `AsyncError` pages render.
  Future<PaginationState<T>> loadFirstPage(LoadPage<T> firstPage) async {
    return switch (await firstPage()) {
      Success(:final data) => PaginationState.firstPage(
        data,
        identity: identity,
      ),
      Error(:final error) => throw error,
    };
  }

  /// Loads and appends the next page. A no-op while the first page or a
  /// refresh is loading, while a next page is already in flight, and once
  /// the list is complete — so scroll callbacks may call it freely.
  ///
  /// After a failure the same call retries the same page. Scroll-driven
  /// callers should stop calling while `nextPageError` is set and leave
  /// the retry to an explicit user action.
  Future<void> loadNextPage() async {
    final current = state.value;
    if (state.isLoading || current == null) return;
    final next = current.next;
    if (current.isLoadingNextPage || next == null) return;

    // WHY: the notifier instance survives a rebuild (refresh), and `ref`
    // always returns the current Ref. Only a Ref captured before the
    // await turns unmounted when the provider rebuilds or is disposed.
    final requestRef = ref;
    state = AsyncData(current.nextPageLoading());

    final result = await next();
    if (!requestRef.mounted) return;

    state = AsyncData(switch (result) {
      Success(:final data) => current.appended(data, identity: identity),
      Error(:final error) => current.nextPageFailed(error),
    });
  }
}
