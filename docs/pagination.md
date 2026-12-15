# Pagination

A paginated list is three pieces, each in the layer that owns it:

| Piece | Where | Knows about |
|---|---|---|
| `Paged<T>` / `LoadPage<T>` | `domain/entities/paged.dart` | a page's items and the function that loads the next one |
| `PaginatedRepository` | `data/base/paginated_repository.dart` | the key `K` (page, offset, cursor), via the feature's `fetch` |
| `PaginationNotifier<T>` | `presentation/core/pagination/` | loading, appending, retry, stale responses |

The key is a data-layer concern and never leaves it. A repository that
pages mixes in `PaginatedRepository` and calls `paginate<T, K>(fetch)`;
`fetch` turns a key into items and the next key. `paginate` returns a
`LoadPage<T>`, and every loaded `Paged<T>` carries the `LoadPage<T>` for
the page after it (`null` once the list is complete), with the key
captured inside. Domain and presentation only ever hold these loaders.
Moving a feature from page numbers to cursors changes its `fetch`, and
nothing outside the data layer.

A `LoadPage` never changes: it always loads the same key. Calling a failed
one again retries that page, and a response that lands late cannot move
anyone's position.

The example is the products screen (`/home/products`, opened from the
home page), backed by dummyjson's offset-paginated product search.

## Adding a paginated list

1. **Repository contract** (domain): a feature-specific method returning
   the first page's `LoadPage<Entity>`, taking the query as arguments. No
   key, and no generic paging repository.
2. **Repository impl** (data): mix in `PaginatedRepository` and return
   `paginate<Entity, K>((key) async { ... })`. Inside, call the endpoint
   (`null` key = first page), map the items, and return
   `(items: ..., nextKey: ...)`. Return a `null` `nextKey` when the list is
   complete, and also on an empty page, so a backend that miscounts cannot
   loop the client. `paginate` runs each call through `asyncGuard`.
3. **Use case**: a plain `GetXUseCase` forwarding to the repository.
4. **Notifier** (presentation): an `@riverpod` `AsyncNotifier` that mixes
   in `PaginationNotifier<Entity>`. Put the query (search term, filter) in
   the `build` arguments and return `loadFirstPage(useCase(...))` from
   `build`. Override `identity` only if pages can overlap.
5. **Page**: render `AsyncValue` for the first page, the
   `PaginationState` for the rest.

See `ProductRepositoryImpl` and `Products` for a complete example.

## Key strategies

What `fetch` returns as `nextKey`:

| Backend | `K` | `nextKey` |
|---|---|---|
| Page number | `int` | `page < totalPages ? page + 1 : null` |
| Offset | `int` | `skip + items.length < total ? skip + items.length : null` |
| Cursor | `String` | `response.nextCursor` |
| Composite cursor | your own class | built from the last item's sort key and id |

Don't derive "has more" from `items.length == pageSize`. Pages can come
back short or long; let the response say whether there is more.

## Who handles what

Riverpod already covers most of the state, so the mixin only adds the
next page:

| Behaviour | Mechanism |
|---|---|
| First page loading or failed | the provider's `AsyncValue` |
| Refresh (pull-to-refresh) | `ref.invalidate(provider)`; previous items stay while it loads and if it fails, and keep their own `next`, so loading more after a failed refresh continues where they left off |
| Query change | the query is the family argument, so a new query is a new provider instance |
| Next page loading or failed | `PaginationState.isLoadingNextPage` / `nextPageError`; items are kept |
| Duplicate next-page calls | `loadNextPage` ignores calls while one is in flight |
| Retry | call `loadNextPage` again; the state still holds the same `next`, so the same page is requested |
| Late responses | `loadNextPage` drops a response whose provider rebuilt or was disposed |

The last row has a trap. Riverpod keeps the same notifier instance across
a rebuild, and `ref` always returns the current `Ref`. Checking
`ref.mounted` after an `await` therefore passes after a refresh, and a
stale page would land in the fresh list. The mixin captures `ref` before
the request and checks that captured `Ref` instead. Notifiers outside the
mixin that can be refreshed mid-request need the same pattern.

## UI rules

- Trigger `loadNextPage` from a scroll listener when near the end. Skip
  it while `nextPageError` is set, and leave the retry to a button, so a
  failing request does not re-fire on every scroll event.
- Never call `loadNextPage` from `build` or an `itemBuilder`. It sets
  state synchronously, which Riverpod forbids during a build.
- With items on screen, a failed refresh is a snackbar, not a full-screen
  error. With no items, use `FailureView`.
- Layout is the feature's choice. Nothing here depends on `ListView`,
  grids or slivers.

## Prior art

The design borrows its boundary from one library and its mechanism from
two familiar patterns:

- **Android Paging 3** draws the same layer line: `PagingSource<Key, Value>`
  lives in the data layer, and the UI only sees `PagingData<Value>`. It
  keeps the key in a stateful `Pager`; here every `LoadPage` is immutable,
  which is what lets a failed refresh carry on from the old items.
- **Hypermedia "next" links** (`Link: <…>; rel="next"` from RFC 8288, or
  JSON:API's `links.next`) hand the client the way to the next page
  without telling it the scheme. `Paged.next` is the in-process version.
- **Unfold** from functional programming (Haskell's `unfoldrM`, fs2's
  `Stream.unfoldEval`): `paginate` unfolds a key into a lazily loaded
  list of pages, and `Paged` is one step of it.

Deliberately not followed:

- **The UI owns the key.** Flutter's `infinite_scroll_pagination`
  (`PagingController<PageKeyType, ItemType>`), TanStack Query's
  `useInfiniteQuery`, and page-index-as-family-argument Riverpod examples
  keep the key in presentation, which then changes whenever a backend
  changes how it pages.
- **An opaque token passed back** (Google APIs' `nextPageToken`, Relay's
  `pageInfo.endCursor`) hides the key's type but still has presentation
  store it and send it back.
