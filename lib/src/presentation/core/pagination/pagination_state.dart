import '../../../domain/entities/paged.dart';
import '../../../domain/failures/business_failure.dart';

/// Picks the value two items are the same item by, for de-duplicating
/// across pages (e.g. `(product) => product.id`).
typedef ItemIdentity<T> = Object? Function(T item);

/// Everything loaded so far, plus the next-page status.
///
/// The first page's loading, error and refresh states are not here: the
/// notifier holding this state is an `AsyncNotifier`, so those live in
/// its `AsyncValue` (ADR-0001). This class carries only what `AsyncValue`
/// cannot: a failed *next* page must not replace the items already shown.
class PaginationState<T> {
  const PaginationState({
    required this.items,
    required this.next,
    this.isLoadingNextPage = false,
    this.nextPageError,
  });

  PaginationState.firstPage(Paged<T> page, {ItemIdentity<T>? identity})
    : this(items: _unique(page.items, identity), next: page.next);

  final List<T> items;

  /// Loads the next page; `null` once the list is complete. Unchanged by a
  /// failed request, so a retry loads exactly the page that failed.
  final LoadPage<T>? next;

  final bool isLoadingNextPage;
  final BusinessFailure? nextPageError;

  bool get hasMore => next != null;

  PaginationState<T> nextPageLoading() =>
      PaginationState(items: items, next: next, isLoadingNextPage: true);

  PaginationState<T> nextPageFailed(BusinessFailure error) =>
      PaginationState(items: items, next: next, nextPageError: error);

  /// Appends [page]. With an [identity], items already loaded are dropped
  /// from it — offset pagination can repeat a row when the data shifts
  /// between requests. Without one, items append as-is.
  PaginationState<T> appended(Paged<T> page, {ItemIdentity<T>? identity}) {
    return PaginationState(
      items: _unique([...items, ...page.items], identity),
      next: page.next,
    );
  }

  static List<T> _unique<T>(List<T> items, ItemIdentity<T>? identity) {
    if (identity == null) return items;
    final seen = <Object?>{};

    return [
      for (final item in items)
        if (seen.add(identity(item))) item,
    ];
  }
}
