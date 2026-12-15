import '../../core/base/result.dart';
import '../failures/business_failure.dart';

/// Loads one page. Calling the same function again retries that page.
typedef LoadPage<T> = Future<Result<Paged<T>, BusinessFailure>> Function();

/// One page of a paginated read: its [items] and [next], which loads the
/// page after it, or `null` when the list is complete.
///
/// The data layer captures the backend's key (page number, offset,
/// cursor) inside [next]; nothing above it ever sees one.
///
/// Named `Paged` rather than `Page` because Flutter's navigator already
/// owns `Page<T>`, and both would be in scope in every presentation file.
class Paged<T> {
  const Paged({required this.items, required this.next});

  final List<T> items;
  final LoadPage<T>? next;
}
