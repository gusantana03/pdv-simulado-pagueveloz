enum RefundStatus { approved, declined, error }

class RefundResult {
  final RefundStatus status;
  final String? refundAuthCode;
  final String? message;

  const RefundResult({
    required this.status,
    this.refundAuthCode,
    this.message,
  });
}
