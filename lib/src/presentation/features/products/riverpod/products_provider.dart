import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/di/dependency_injection.dart';
import '../../../../domain/entities/product_entity.dart';
import '../../../core/pagination/pagination_notifier.dart';
import '../../../core/pagination/pagination_state.dart';

part 'products_provider.g.dart';

/// Products matching [search], paginated. The search term is the family
/// argument, so a new term is a new instance and a late response for the
/// old term can never land in the new list.
@riverpod
class Products extends _$Products with PaginationNotifier<ProductEntity> {
  @override
  Future<PaginationState<ProductEntity>> build(String search) =>
      loadFirstPage(ref.read(getProductsUseCaseProvider)(search: search));

  @override
  ItemIdentity<ProductEntity> get identity =>
      (product) => product.id;
}
