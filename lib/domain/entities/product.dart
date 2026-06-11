import 'package:equatable/equatable.dart';

// Entidade que representa um produto do catálogo.
// priceCents armazena o preço em centavos (int) para evitar imprecisão de ponto flutuante.
class Product extends Equatable {
  final String id;
  final String name;
  final int priceCents;

  const Product({
    required this.id,
    required this.name,
    required this.priceCents,
  });

  Product copyWith({String? name, int? priceCents}) => Product(
        id: id,
        name: name ?? this.name,
        priceCents: priceCents ?? this.priceCents,
      );

  // fromMap é usado tanto para linhas da tabela products quanto para
  // o resultado do JOIN no OrderDao — por isso aceita qualquer Map.
  factory Product.fromMap(Map<String, dynamic> map) => Product(
        id: map['id'] as String,
        name: map['name'] as String,
        priceCents: map['price_cents'] as int,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'price_cents': priceCents,
      };

  @override
  List<Object?> get props => [id, name, priceCents];
}
