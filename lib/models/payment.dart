// ignore_for_file: constant_identifier_names

/// Status pembayaran sesuai enum PaymentStatus di Class Diagram.
enum PaymentStatus { PENDING, PAID, FAILED, EXPIRED }

/// Kelas Payment sesuai Class Diagram MyStudio.
/// Relasi: Reservation "dibayar melalui" Payment (1 ke 0..*).
class Payment {
  final String paymentId;
  final String reservationId;
  final int amount;
  final String method;
  PaymentStatus status;
  final int attemptNo;
  final DateTime createdAt;
  final DateTime expiresAt;
  DateTime? paidAt;

  Payment({
    required this.paymentId,
    required this.reservationId,
    required this.amount,
    required this.method,
    this.status = PaymentStatus.PENDING,
    this.attemptNo = 1,
    required this.createdAt,
    required this.expiresAt,
    this.paidAt,
  });

  /// initiate(): string -> memulai pembayaran dan mengembalikan kode/referensi
  /// pembayaran (di sini disimulasikan karena belum ada payment gateway).
  String initiate() {
    status = PaymentStatus.PENDING;
    return 'PAY-${reservationId.hashCode.abs()}-$attemptNo';
  }

  /// handleCallback(status): void -> dipanggil saat gateway memberi hasil.
  void handleCallback(PaymentStatus result) {
    if (status != PaymentStatus.PENDING) return; // hasil akhir tidak diubah lagi
    if (result == PaymentStatus.PAID) {
      status = PaymentStatus.PAID;
      paidAt = DateTime.now();
    } else {
      status = result;
    }
  }

  /// expire(): void -> pembayaran kedaluwarsa karena waktu hold habis.
  void expire() {
    if (status == PaymentStatus.PENDING) status = PaymentStatus.EXPIRED;
  }

  Map<String, dynamic> toMap() {
    return {
      'paymentId': paymentId,
      'reservationId': reservationId,
      'amount': amount,
      'method': method,
      'status': status.name,
      'attemptNo': attemptNo,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'paidAt': paidAt?.toIso8601String(),
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map, {String? docId}) {
    final statusName = map['status'] as String? ?? 'PENDING';
    return Payment(
      paymentId: docId ?? (map['paymentId'] as String? ?? ''),
      reservationId: map['reservationId'] as String? ?? '',
      amount: (map['amount'] as num?)?.toInt() ?? 0,
      method: map['method'] as String? ?? '',
      status: PaymentStatus.values.firstWhere(
        (e) => e.name == statusName,
        orElse: () => PaymentStatus.PENDING,
      ),
      attemptNo: (map['attemptNo'] as num?)?.toInt() ?? 1,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      expiresAt:
          DateTime.tryParse(map['expiresAt'] as String? ?? '') ??
          DateTime.now().add(const Duration(minutes: 15)),
      paidAt: DateTime.tryParse(map['paidAt'] as String? ?? ''),
    );
  }
}
