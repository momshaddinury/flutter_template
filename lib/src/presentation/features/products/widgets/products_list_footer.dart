import 'package:flutter/material.dart';

import '../../../../core/extensions/localization.dart';
import '../../../../domain/entities/product_entity.dart';
import '../../../core/failure/business_failure_ui_mapper.dart';
import '../../../core/pagination/pagination_state.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/text/typography.dart';

/// The row under the last item: a spinner while the next page loads, the
/// error with a retry when it failed, an end marker once complete.
class ProductsListFooter extends StatelessWidget {
  const ProductsListFooter({
    required this.state,
    required this.onRetry,
    super.key,
  });

  final PaginationState<ProductEntity> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = state.nextPageError;

    return Padding(
      padding: EdgeInsets.all(context.dimensions.space.s16),
      child: Center(
        child: switch (state) {
          _ when error != null => Column(
            children: [
              BodySmallText.muted(
                BusinessFailureUIMapper.map(error, context.locale).message,
                textAlign: TextAlign.center,
              ),
              TextButton(onPressed: onRetry, child: Text(context.locale.retry)),
            ],
          ),
          PaginationState(hasMore: true) => const CircularProgressIndicator(),
          _ => BodySmallText.muted(context.locale.productsEndOfList),
        },
      ),
    );
  }
}
