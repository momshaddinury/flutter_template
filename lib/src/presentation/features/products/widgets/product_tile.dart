import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/product_entity.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/text/typography.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({required this.product, super.key});

  final ProductEntity product;

  @override
  Widget build(BuildContext context) {
    final size = context.dimensions.size.iconDisplay;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(context.dimensions.radius.small),
        child: Image.network(
          product.thumbnail,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              SizedBox.square(dimension: size),
        ),
      ),
      title: Text(product.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: BodySmallText.muted(product.category),
      trailing: Text(
        NumberFormat.simpleCurrency(
          name: 'USD',
          locale: locale,
        ).format(product.price),
      ),
    );
  }
}
