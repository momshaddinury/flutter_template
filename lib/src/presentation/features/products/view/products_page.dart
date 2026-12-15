import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/extensions/localization.dart';
import '../../../../domain/failures/business_failure.dart';
import '../../../core/failure/business_failure_ui_mapper.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/failure_view.dart';
import '../../../core/widgets/text/typography.dart';
import '../riverpod/products_provider.dart';
import '../widgets/product_tile.dart';
import '../widgets/products_list_footer.dart';

/// The pagination example: dummyjson's offset-paginated product search.
class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  /// How close to the end of the list (in pixels) the next page starts
  /// loading.
  static const _prefetchExtent = 600.0;
  static const _debounce = Duration(milliseconds: 300);

  String _search = '';
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () => setState(() => _search = value));
  }

  bool _onScroll(ScrollNotification notification) {
    final current = ref.read(productsProvider(_search)).value;
    final nearEnd = notification.metrics.extentAfter < _prefetchExtent;
    // A failed page waits for the retry button instead of re-firing on
    // every scroll event.
    if (nearEnd && current?.nextPageError == null) {
      ref.read(productsProvider(_search).notifier).loadNextPage();
    }

    return false;
  }

  Future<void> _onRefresh() async {
    final provider = productsProvider(_search);
    ref.invalidate(provider);
    try {
      await ref.read(provider.future);
    } catch (_) {
      // Surfaced by the listener below; the old items stay on screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = productsProvider(_search);
    final products = ref.watch(provider);

    ref.listen(provider, (previous, next) {
      if (next case AsyncError(:final error, hasValue: true)) {
        final model = error is BusinessFailure
            ? BusinessFailureUIMapper.map(error, context.locale)
            : BusinessFailureUIMapper.unexpected(context.locale);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(model.message)));
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: HeadingLevel3Text(context.locale.products),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: context.dimensions.space.s16,
              vertical: context.dimensions.space.s8,
            ),
            child: TextField(
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: context.locale.searchProducts,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
          ),
        ),
      ),
      body: switch (products) {
        AsyncValue(value: final state?) when state.items.isEmpty => Center(
          child: BodySmallText.muted(context.locale.noProductsFound),
        ),
        AsyncValue(value: final state?) => RefreshIndicator(
          onRefresh: _onRefresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: ListView.builder(
              itemCount: state.items.length + 1,
              itemBuilder: (context, index) => index < state.items.length
                  ? ProductTile(product: state.items[index])
                  : ProductsListFooter(
                      state: state,
                      onRetry: ref.read(provider.notifier).loadNextPage,
                    ),
            ),
          ),
        ),
        AsyncError(:final error) => FailureView(
          error: error,
          onRetry: () => ref.invalidate(provider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
