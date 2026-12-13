import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/payment.dart';
import '../models/reservation.dart';
import '../models/studio.dart';

/// Service sederhana untuk operasi CRUD ke Firebase Cloud Firestore.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const Duration _timeout = Duration(seconds: 5);

  CollectionReference<Map<String, dynamic>> get _studiosRef =>
      _db.collection('studios');

  CollectionReference<Map<String, dynamic>> get _reservationsRef =>
      _db.collection('reservations');

  CollectionReference<Map<String, dynamic>> get _paymentsRef =>
      _db.collection('payments');

  /// Mengisi data awal collection 'studios' sekaligus dalam 1 batch jika kosong.
  Future<void> seedStudiosIfEmpty() async {
    final snapshot = await _studiosRef.limit(1).get().timeout(_timeout);
    if (snapshot.docs.isNotEmpty) return;

    final batch = _db.batch();
    for (final studio in dummyStudios) {
      final docId = studio.studioId.isNotEmpty
          ? studio.studioId
          : 'studio_${studio.id}';
      batch.set(_studiosRef.doc(docId), studio.toMap());
    }
    await batch.commit().timeout(_timeout);
  }

  /// READ: Mengambil daftar studio dari Firestore, lalu filter jika ada StudioFilter.
  Future<List<Studio>> getStudios({StudioFilter? filter}) async {
    await seedStudiosIfEmpty();

    final snapshot = await _studiosRef.get().timeout(_timeout);
    final studios = snapshot.docs
        .map((doc) => Studio.fromMap(doc.data(), docId: doc.id))
        .where((s) => s.status == StudioStatus.ACTIVE)
        .toList();

    studios.sort((a, b) => a.id.compareTo(b.id));

    if (filter == null) return studios;

    return studios.where((studio) {
      if (filter.city != null &&
          filter.city!.trim().isNotEmpty &&
          !studio.location.toLowerCase().contains(
            filter.city!.trim().toLowerCase(),
          )) {
        return false;
      }

      if (filter.cooling != null &&
          filter.cooling!.isNotEmpty &&
          filter.cooling!.toLowerCase() != 'any') {
        final target = filter.cooling!.toLowerCase().contains('air')
            ? 'ac'
            : filter.cooling!.toLowerCase();
        if (!studio.cooling.toLowerCase().contains(target)) {
          return false;
        }
      }

      if (filter.category != null &&
          filter.category!.isNotEmpty &&
          studio.category.toLowerCase() != filter.category!.toLowerCase()) {
        return false;
      }

      if (filter.minCapacity != null && studio.capacity < filter.minCapacity!) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Mengubah 'HH:mm' menjadi total menit (contoh '11:00' -> 660).
  static int _toMinutes(String time) {
    final parts = time.split(':');
    final h = int.tryParse(parts[0]) ?? 0;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return h * 60 + m;
  }

  /// Mengecek apakah dua rentang waktu saling bertabrakan.
  static bool hasTimeOverlap(
    String startA,
    String endA,
    String startB,
    String endB,
  ) {
    final aStart = _toMinutes(startA);
    final aEnd = _toMinutes(endA);
    final bStart = _toMinutes(startB);
    final bEnd = _toMinutes(endB);
    return aStart < bEnd && aEnd > bStart;
  }

  /// READ: Mengambil daftar rentang waktu yang sudah dibooking (PENDING belum expired / CONFIRMED).
  Future<List<Map<String, String>>> getBookedRanges(
    String studioId,
    String date,
  ) async {
    final snapshot = await _reservationsRef
        .where('studioId', isEqualTo: studioId)
        .where('date', isEqualTo: date)
        .get()
        .timeout(_timeout);

    final now = DateTime.now();
    final ranges = <Map<String, String>>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final status = data['status'] as String? ?? 'PENDING';

      bool isActive = status == ReservationStatus.CONFIRMED.name;
      if (status == ReservationStatus.PENDING.name) {
        final expiresAt = DateTime.tryParse(data['expiresAt'] as String? ?? '');
        isActive = expiresAt == null || now.isBefore(expiresAt);
      }

      if (isActive) {
        final startTime = data['startTime'] as String?;
        final endTime = data['endTime'] as String?;
        if (startTime != null &&
            startTime.isNotEmpty &&
            endTime != null &&
            endTime.isNotEmpty) {
          ranges.add({'startTime': startTime, 'endTime': endTime});
        }
      }
    }
    return ranges;
  }

  /// Cek apakah rentang waktu tertentu masih tersedia sebelum Hold Slot.
  Future<bool> isSlotAvailable(
    String studioId,
    String date,
    String startTime,
    String endTime,
  ) async {
    final bookedRanges = await getBookedRanges(studioId, date);
    return !bookedRanges.any(
      (r) => hasTimeOverlap(startTime, endTime, r['startTime']!, r['endTime']!),
    );
  }

  /// CREATE: Menyimpan data Reservation baru ke Firestore.
  Future<Reservation> createReservation(Reservation reservation) async {
    final docRef = reservation.reservationId.isNotEmpty
        ? _reservationsRef.doc(reservation.reservationId)
        : _reservationsRef.doc();

    final data = reservation.toMap();
    data['reservationId'] = docRef.id;

    await docRef.set(data).timeout(_timeout);
    return Reservation.fromMap(data, docId: docRef.id);
  }

  /// READ: Mengambil 1 data Reservation berdasarkan ID-nya.
  Future<Reservation?> getReservationById(String reservationId) async {
    final doc = await _reservationsRef.doc(reservationId).get().timeout(_timeout);
    if (!doc.exists || doc.data() == null) return null;
    return Reservation.fromMap(doc.data()!, docId: doc.id);
  }

  /// READ: Mengambil semua data Reservation (opsional filter status).
  Future<List<Reservation>> getReservations({ReservationStatus? status}) async {
    Query<Map<String, dynamic>> query = _reservationsRef;
    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }

    final snapshot = await query.get().timeout(_timeout);
    final list = snapshot.docs
        .map((doc) => Reservation.fromMap(doc.data(), docId: doc.id))
        .toList();

    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// UPDATE: Mengubah field pada Reservation yang sudah ada di Firestore.
  Future<void> updateReservation(
    String reservationId,
    Map<String, dynamic> data,
  ) async {
    await _reservationsRef.doc(reservationId).update(data).timeout(_timeout);
  }

  /// DELETE: Menghapus Reservation dari Firestore.
  Future<void> deleteReservation(String reservationId) async {
    await _reservationsRef.doc(reservationId).delete().timeout(_timeout);
  }

  // ---------------------------------------------------------------------
  // CRUD Payment (koleksi 'payments') sesuai Class Diagram
  // ---------------------------------------------------------------------

  /// CREATE: Menyimpan Payment baru. attemptNo dihitung dari percobaan sebelumnya.
  Future<Payment> createPayment(Payment payment) async {
    final docRef = payment.paymentId.isNotEmpty
        ? _paymentsRef.doc(payment.paymentId)
        : _paymentsRef.doc();
    final data = payment.toMap();
    data['paymentId'] = docRef.id;
    await docRef.set(data).timeout(_timeout);
    return Payment.fromMap(data, docId: docRef.id);
  }

  /// READ: Mengambil 1 Payment berdasarkan ID.
  Future<Payment?> getPaymentById(String paymentId) async {
    final doc = await _paymentsRef.doc(paymentId).get().timeout(_timeout);
    if (!doc.exists || doc.data() == null) return null;
    return Payment.fromMap(doc.data()!, docId: doc.id);
  }

  /// READ: Semua percobaan bayar milik satu Reservation (1 ke 0..*).
  Future<List<Payment>> getPaymentsByReservation(String reservationId) async {
    final snapshot = await _paymentsRef
        .where('reservationId', isEqualTo: reservationId)
        .get()
        .timeout(_timeout);
    final list = snapshot.docs
        .map((d) => Payment.fromMap(d.data(), docId: d.id))
        .toList();
    list.sort((a, b) => a.attemptNo.compareTo(b.attemptNo));
    return list;
  }

  /// UPDATE: Mengubah field Payment (misalnya status menjadi PAID).
  Future<void> updatePayment(
    String paymentId,
    Map<String, dynamic> data,
  ) async {
    await _paymentsRef.doc(paymentId).update(data).timeout(_timeout);
  }

  /// DELETE: Menghapus Payment.
  Future<void> deletePayment(String paymentId) async {
    await _paymentsRef.doc(paymentId).delete().timeout(_timeout);
  }
}
