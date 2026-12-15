import '../entities/paged.dart';
import '../entities/product_entity.dart';
import '../repositories/product_repository.dart';

final class GetProductsUseCase {
  GetProductsUseCase(this.repository);

  final ProductRepository repository;

  LoadPage<ProductEntity> call({required String search}) =>
      repository.searchProducts(search.trim());
}
