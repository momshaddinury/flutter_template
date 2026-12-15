class ProductEntity {
  ProductEntity({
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
