import 'package:equatable/equatable.dart';
import '../enums/order_status.dart';
import '../enums/payment_method.dart';
import 'cart_item.dart';

// Entidade central do domínio. Representa um pedido em qualquer etapa do ciclo de vida.
// Todos os valores monetários são armazenados em centavos (int) para evitar
// imprecisões de ponto flutuante ao calcular taxas e descontos.
class Order extends Equatable {
  final String id;
  final List<CartItem> items;
  final int subtotalCents;
  final int serviceFeeCents;
  final int discountCents;
  final int totalCents;
  final OrderStatus status;
  final PaymentMethod? paymentMethod;
  final String? paymentAuthCode; // código de autorização retornado pelo terminal
  final DateTime createdAt;
  final String? refundAuthCode;  // código de autorização do estorno
  final DateTime? refundedAt;    // momento em que o estorno foi aprovado

  const Order({
    required this.id,
    required this.items,
    required this.subtotalCents,
    required this.serviceFeeCents,
    required this.discountCents,
    required this.totalCents,
    required this.status,
    required this.createdAt,
    this.paymentMethod,
    this.paymentAuthCode,
    this.refundAuthCode,
    this.refundedAt,
  });

  // Cria um pedido novo a partir dos itens do carrinho, calculando todos os valores.
  // round() garante que a taxa de 10% resulte em centavos inteiros.
  factory Order.create({
    required String id,
    required List<CartItem> items,
    int discountCents = 0,
  }) {
    final subtotal = items.fold(0, (sum, i) => sum + i.subtotalCents);
    final fee = (subtotal * 0.10).round();
    final total = subtotal + fee - discountCents;
    return Order(
      id: id,
      items: items,
      subtotalCents: subtotal,
      serviceFeeCents: fee,
      discountCents: discountCents,
      totalCents: total,
      status: OrderStatus.pending,
      createdAt: DateTime.now(),
    );
  }

  // Itens carregados separadamente pelo DAO (via JOIN).
  factory Order.fromMap(Map<String, dynamic> map, List<CartItem> items) => Order(
        id: map['id'] as String,
        items: items,
        subtotalCents: map['subtotal_cents'] as int,
        serviceFeeCents: map['service_fee_cents'] as int,
        discountCents: map['discount_cents'] as int,
        totalCents: map['total_cents'] as int,
        status: OrderStatus.values.byName(map['status'] as String),
        paymentMethod: map['payment_method'] != null
            ? PaymentMethod.values.byName(map['payment_method'] as String)
            : null,
        paymentAuthCode: map['payment_auth_code'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
        refundAuthCode: map['refund_auth_code'] as String?,
        refundedAt: map['refunded_at'] != null
            ? DateTime.parse(map['refunded_at'] as String)
            : null,
      );

  // Itens não incluídos — persistidos separadamente em cart_items.
  Map<String, dynamic> toMap() => {
        'id': id,
        'subtotal_cents': subtotalCents,
        'service_fee_cents': serviceFeeCents,
        'discount_cents': discountCents,
        'total_cents': totalCents,
        'status': status.name,
        'payment_method': paymentMethod?.name,
        'payment_auth_code': paymentAuthCode,
        'created_at': createdAt.toIso8601String(),
        'refund_auth_code': refundAuthCode,
        'refunded_at': refundedAt?.toIso8601String(),
      };

  // Cria uma cópia do pedido alterando apenas os campos fornecidos.
  // Usado pelo OrderBloc para transições de status (ex.: DRAFT → PAID).
  Order copyWith({
    List<CartItem>? items,
    int? discountCents,
    int? totalCents,
    OrderStatus? status,
    PaymentMethod? paymentMethod,
    String? paymentAuthCode,
    String? refundAuthCode,
    DateTime? refundedAt,
  }) =>
      Order(
        id: id,
        items: items ?? this.items,
        subtotalCents: subtotalCents,
        serviceFeeCents: serviceFeeCents,
        discountCents: discountCents ?? this.discountCents,
        totalCents: totalCents ?? this.totalCents,
        status: status ?? this.status,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        paymentAuthCode: paymentAuthCode ?? this.paymentAuthCode,
        createdAt: createdAt,
        refundAuthCode: refundAuthCode ?? this.refundAuthCode,
        refundedAt: refundedAt ?? this.refundedAt,
      );

  @override
  List<Object?> get props => [
        id,
        items,
        subtotalCents,
        serviceFeeCents,
        discountCents,
        totalCents,
        status,
        paymentMethod,
        paymentAuthCode,
        createdAt,
        refundAuthCode,
        refundedAt,
      ];
}
