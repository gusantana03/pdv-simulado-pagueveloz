abstract class CatalogEvent {}

class CatalogStarted extends CatalogEvent {}

class CatalogProductAdded extends CatalogEvent {
  final String name;
  final int priceCents;
  CatalogProductAdded({required this.name, required this.priceCents});
}

class CatalogProductDeleted extends CatalogEvent {
  final String productId;
  CatalogProductDeleted(this.productId);
}
