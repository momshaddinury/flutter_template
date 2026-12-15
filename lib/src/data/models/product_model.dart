import 'package:dart_mappable/dart_mappable.dart';

part 'product_model.mapper.dart';

@MappableClass(generateMethods: GenerateMethods.decode)
class ProductModel with ProductModelMappable {
  ProductModel({
    required this.id,
    required this.title,
    required this.category,
    required this.price,
    required this.thumbnail,
  });

  final int id;
  final String title;
  final String category;
  final double price;
  final String thumbnail;
}

/// The envelope of dummyjson's list endpoints: offset pagination with
/// the [total] match count.
@MappableClass(generateMethods: GenerateMethods.decode)
class ProductPageModel with ProductPageModelMappable {
  ProductPageModel({
    required this.products,
    required this.total,
    required this.skip,
    required this.limit,
  });

  final List<ProductModel> products;
  final int total;
  final int skip;
  final int limit;

  static const fromJson = ProductPageModelMapper.fromJson;
}
