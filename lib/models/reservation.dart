// ignore_for_file: constant_identifier_names
enum ReservationStatus {
  PENDING,
  CONFIRMED,
  COMPLETED,
  CANCELLED,
  EXPIRED,
}

class Reservation {
  final String reservationId;
  final String customerId;
  final String studioId;
  final String pricingId;
  final String date;
  final String startTime;
  final String endTime;
  final int rentalPrice;
  final int serviceFee;
  final int totalPrice;
  ReservationStatus status;
  final DateTime createdAt;
  final DateTime expiresAt;
  DateTime? confirmedAt;
  DateTime? cancelledAt;
  DateTime? completedAt;

  // Data tambahan untuk tampilan di UI Booking Summary
  final String studioName;
  final String studioLocation;
  final String studioImage;
  final int durationHours;
  final String guestsText;

  Reservation({
    required this.reservationId,
    this.customerId = 'guest_customer',
    required this.studioId,
    this.pricingId = 'default_pricing',
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.rentalPrice,
    this.serviceFee = 5000,
    required this.totalPrice,
    this.status = ReservationStatus.PENDING,
    required this.createdAt,
    required this.expiresAt,
    this.confirmedAt,
    this.cancelledAt,
    this.completedAt,
    required this.studioName,
    required this.studioLocation,
    required this.studioImage,
    required this.durationHours,
    required this.guestsText,
  });

  // Method sesuai Class Diagram
  void confirm() {
    status = ReservationStatus.CONFIRMED;
    confirmedAt = DateTime.now();
  }

  void cancel() {
    status = ReservationStatus.CANCELLED;
    cancelledAt = DateTime.now();
  }

  void expire() {
    status = ReservationStatus.EXPIRED;
  }

  void complete() {
    status = ReservationStatus.COMPLETED;
    completedAt = DateTime.now();
  }

  bool isExpired() => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toMap() {
    return {
      'reservationId': reservationId,
      'customerId': customerId,
      'studioId': studioId,
      'pricingId': pricingId,
      'date': date,
      'startTime': startTime,
      'endTime': endTime,
      'rentalPrice': rentalPrice,
      'serviceFee': serviceFee,
      'totalPrice': totalPrice,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'confirmedAt': confirmedAt?.toIso8601String(),
      'cancelledAt': cancelledAt?.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'studioName': studioName,
      'studioLocation': studioLocation,
      'studioImage': studioImage,
      'durationHours': durationHours,
      'guestsText': guestsText,
    };
  }

  factory Reservation.fromMap(Map<String, dynamic> map, {String? docId}) {
    final statusName = map['status'] as String? ?? 'PENDING';
    final parsedStatus = ReservationStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => ReservationStatus.PENDING,
    );

    return Reservation(
      reservationId: docId ?? (map['reservationId'] as String? ?? ''),
      customerId: map['customerId'] as String? ?? 'guest_customer',
      studioId: map['studioId'] as String? ?? 'studio_1',
      pricingId: map['pricingId'] as String? ?? 'default_pricing',
      date: map['date'] as String? ?? '',
      startTime: map['startTime'] as String? ?? '11:00',
      endTime: map['endTime'] as String? ?? '13:00',
      rentalPrice: (map['rentalPrice'] as num?)?.toInt() ?? 90000,
      serviceFee: (map['serviceFee'] as num?)?.toInt() ?? 5000,
      totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 95000,
      status: parsedStatus,
      createdAt:
          DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
      expiresAt:
          DateTime.tryParse(map['expiresAt'] as String? ?? '') ??
          DateTime.now().add(const Duration(minutes: 15)),
      confirmedAt: DateTime.tryParse(map['confirmedAt'] as String? ?? ''),
      cancelledAt: DateTime.tryParse(map['cancelledAt'] as String? ?? ''),
      completedAt: DateTime.tryParse(map['completedAt'] as String? ?? ''),
      studioName: map['studioName'] as String? ?? 'Atelier Kecil',
      studioLocation:
          map['studioLocation'] as String? ?? 'Nadia Studio · Kemang',
      studioImage: map['studioImage'] as String? ?? '',
      durationHours: (map['durationHours'] as num?)?.toInt() ?? 2,
      guestsText: map['guestsText'] as String? ?? '4 people',
    );
  }
}
