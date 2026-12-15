import '../../domain/entities/paged.dart';
import '../../domain/entities/product_entity.dart';
import '../../domain/repositories/product_repository.dart';
import '../base/paginated_repository.dart';
import '../base/repository.dart';
import '../mappers/product_mapper.dart';
import '../models/product_model.dart';
import '../services/network/rest_client.dart';

/// The backend paginates by offset (`skip`/`limit` with a `total`). That
/// convention stops here: the offset is the key [paginate] threads through
/// the pages, and callers only see each page's `next` loader.
final class ProductRepositoryImpl extends Repository
    with PaginatedRepository
    implements ProductRepository {
  ProductRepositoryImpl({required this.remote, required super.crashReporter});

  final RestClient remote;

  static const pageSize = 20;
  static const _fields = 'title,category,price,thumbnail';
  static const _mapper = ProductMapper();

  @override
  LoadPage<ProductEntity> searchProducts(String search) {
    return paginate<ProductEntity, int>((offset) async {
      final response = await remote.searchProducts(
        search,
        pageSize,
        offset ?? 0,
        _fields,
      );
      final page = ProductPageModel.fromJson(response.data);
      final next = page.skip + page.products.length;

      return (
        items: page.products.map(_mapper.toEntity).toList(),
        // An empty page ends the list even if `total` disagrees, so a
        // backend that miscounts cannot loop the client forever.
        nextKey: page.products.isNotEmpty && next < page.total ? next : null,
      );
    });
  }
}
