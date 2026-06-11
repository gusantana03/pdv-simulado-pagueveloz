enum PaymentStatus { approved, declined, timeout, error }

class CardPaymentResult {
  final PaymentStatus status;
  final String? authCode;
  final String? message;

  const CardPaymentResult({
    required this.status,
    this.authCode,
    this.message,
  });
}
