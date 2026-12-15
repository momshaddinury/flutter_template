import '../../domain/entities/product_entity.dart';
import '../models/product_model.dart';

class ProductMapper {
  const ProductMapper();

  ProductEntity toEntity(ProductModel model) {
    return ProductEntity(
      id: model.id,
      title: model.title,
      category: model.category,
      price: model.price,
      thumbnail: model.thumbnail,
    );
  }
}
