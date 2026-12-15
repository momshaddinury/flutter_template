import '../entities/paged.dart';
import '../entities/product_entity.dart';

abstract interface class ProductRepository {
  /// The first page of products matching [search] (empty matches
  /// everything). Each page carries the loader for the one after it.
  LoadPage<ProductEntity> searchProducts(String search);
}
