import 'package:flutter/foundation.dart';

import '../../core/base/result.dart';
import '../../domain/entities/paged.dart';
import 'repository.dart';

/// Opt-in for repositories that page.
///
/// The feature supplies one `fetch` that turns the backend's key into
/// items and the next key (`null` when the list is complete); [paginate]
/// builds the chain of [LoadPage]s, each run through `asyncGuard`. The key
/// type `K` never leaves this function.
///
/// Every [LoadPage] captures its own key and nothing is mutated, so
/// calling a failed one again retries exactly that page, and a response
/// that arrives late cannot move anyone else's position.
base mixin PaginatedRepository on Repository {
  @protected
  LoadPage<T> paginate<T, K>(
    Future<({List<T> items, K? nextKey})> Function(K? key) fetch, [
    K? key,
  ]) {
    return () async => switch (await asyncGuard(() => fetch(key))) {
      Success(data: (:final items, :final nextKey)) => Success(
        Paged(
          items: items,
          next: nextKey == null ? null : paginate(fetch, nextKey),
        ),
      ),
      Error(:final error) => Error(error),
    };
  }
}
