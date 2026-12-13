import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/payment.dart';
import '../models/reservation.dart';
import '../models/studio.dart';
import 'local_db_service.dart';

/// Service sederhana untuk operasi CRUD ke Firebase Cloud Firestore
/// dengan cache fallback lokal menggunakan LocalDbService (Sembast).
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final LocalDbService _localDb = LocalDbService.instance;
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

  /// READ: Mengambil daftar studio dari Firestore (online) lalu menyimpannya
  /// ke database lokal; jika gagal/offline, fallback ke cache lokal Sembast.
  Future<List<Studio>> getStudios({StudioFilter? filter}) async {
    List<Studio> studios;
    bool isOfflineFallback = false;

    try {
      await seedStudiosIfEmpty();

      final snapshot = await _studiosRef.get().timeout(_timeout);
      studios = snapshot.docs
          .map((doc) => Studio.fromMap(doc.data(), docId: doc.id))
          .where((s) => s.status == StudioStatus.ACTIVE)
          .toList();

      studios.sort((a, b) => a.id.compareTo(b.id));

      // Simpan salinan daftar studio ke database lokal (IndexedDB/Sembast)
      try {
        await _localDb.cacheStudios(studios);
      } catch (_) {}
    } catch (_) {
      final cached = await _localDb.getCachedStudios();
      if (cached.isEmpty) rethrow;
      studios = cached.where((s) => s.status == StudioStatus.ACTIVE).toList();
      isOfflineFallback = true;
    }

    if (filter == null) return studios;

    final filtered = _filterStudiosLocally(studios, filter);

    if (!isOfflineFallback &&
        filter.date != null &&
        filter.startTime != null &&
        filter.duration != null) {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final d = filter.date!;
      final dateStr = '${d.day} ${months[d.month - 1]}';
      final startMin = _toMinutes(filter.startTime!);
      final endMin = startMin + (filter.duration! * 60);
      final endH = (endMin ~/ 60).toString().padLeft(2, '0');
      final endM = (endMin % 60).toString().padLeft(2, '0');
      final endTime = '$endH:$endM';

      final availableStudios = <Studio>[];
      for (final studio in filtered) {
        try {
          final ok = await isSlotAvailable(
            studio.studioId,
            dateStr,
            filter.startTime!,
            endTime,
          );
          if (ok) availableStudios.add(studio);
        } catch (_) {
          availableStudios.add(studio);
        }
      }
      return availableStudios;
    }

    return filtered;
  }

  List<Studio> _filterStudiosLocally(
    List<Studio> studios,
    StudioFilter filter,
  ) {
    return studios.where((studio) {
      if (filter.city != null &&
          filter.city!.trim().isNotEmpty &&
          filter.city!.trim().toLowerCase() != 'any' &&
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
          filter.category!.toLowerCase() != 'any' &&
          studio.category.toLowerCase() != filter.category!.toLowerCase()) {
        return false;
      }

      if (filter.minCapacity != null && studio.capacity < filter.minCapacity!) {
        return false;
      }

      final effectivePrice = studio.calculatePrice(filter.duration ?? 2);

      if (filter.minBudget != null && effectivePrice < filter.minBudget!) {
        return false;
      }

      if (filter.maxBudget != null && effectivePrice > filter.maxBudget!) {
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

  /// Menyamakan format tanggal seperti "23 May" dengan "Fri, 23 May"
  static bool _isSameDate(String dateA, String dateB) {
    final a = dateA.contains(',') ? dateA.split(',').last.trim() : dateA.trim();
    final b = dateB.contains(',') ? dateB.split(',').last.trim() : dateB.trim();
    return a.toLowerCase() == b.toLowerCase();
  }

  /// READ: Mengambil daftar rentang waktu yang sudah dibooking (PENDING belum expired / CONFIRMED).
  Future<List<Map<String, String>>> getBookedRanges(
    String studioId,
    String date,
  ) async {
    final snapshot = await _reservationsRef
        .where('studioId', isEqualTo: studioId)
        .get()
        .timeout(_timeout);

    final now = DateTime.now();
    final ranges = <Map<String, String>>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final docDate = data['date'] as String? ?? '';
      if (!_isSameDate(docDate, date)) continue;

      final status = data['status'] as String? ?? 'PENDING';

      bool isActive = status == ReservationStatus.CONFIRMED.name;
      if (status == ReservationStatus.PENDING.name) {
        final expiresAt = DateTime.tryParse(data['expiresAt'] as String? ?? '');
        isActive = expiresAt == null || now.isBefore(expiresAt);
        if (!isActive) {
          // Sinkronkan status kadaluwarsa ke Firestore agar slot resmi terbuka lagi.
          try {
            await expireReservationAndPayments(doc.id);
          } catch (_) {}
        }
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

  /// CREATE: Menyimpan data Reservation baru ke Firestore secara atomik
  /// menggunakan transaksi + slot_locks agar tidak terjadi double booking.
  Future<Reservation> createReservation(Reservation reservation) async {
    final available = await isSlotAvailable(
      reservation.studioId,
      reservation.date,
      reservation.startTime,
      reservation.endTime,
    );
    if (!available) {
      throw StateError('Sorry, this time slot is no longer available.');
    }

    final docRef = reservation.reservationId.isNotEmpty
        ? _reservationsRef.doc(reservation.reservationId)
        : _reservationsRef.doc();

    final data = reservation.toMap();
    data['reservationId'] = docRef.id;

    final rawDate = reservation.date.contains(',')
        ? reservation.date.split(',').last
        : reservation.date;
    final normDate = rawDate
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final startHour = _toMinutes(reservation.startTime) ~/ 60;
    final endHour = (_toMinutes(reservation.endTime) + 59) ~/ 60;
    final lockRefs = [
      for (int h = startHour; h < endHour; h++)
        _db
            .collection('slot_locks')
            .doc('${reservation.studioId}_${normDate}_$h'),
    ];

    await _db.runTransaction((tx) async {
      final existingIds = <String>{};
      for (final lockRef in lockRefs) {
        final lockSnap = await tx.get(lockRef);
        final existingId = lockSnap.data()?['reservationId'] as String? ?? '';
        if (existingId.isNotEmpty && existingId != docRef.id) {
          existingIds.add(existingId);
        }
      }

      final now = DateTime.now();
      for (final existingId in existingIds) {
        final existingSnap = await tx.get(_reservationsRef.doc(existingId));
        if (!existingSnap.exists) continue;
        final existing = existingSnap.data()!;
        final status = existing['status'] as String? ?? 'PENDING';
        final expiresAt = DateTime.tryParse(
          existing['expiresAt'] as String? ?? '',
        );
        final isActive = status == ReservationStatus.CONFIRMED.name ||
            (status == ReservationStatus.PENDING.name &&
                (expiresAt == null || now.isBefore(expiresAt)));
        if (!isActive) continue;

        final existStart = existing['startTime'] as String? ?? '';
        final existEnd = existing['endTime'] as String? ?? '';
        if (existStart.isNotEmpty &&
            existEnd.isNotEmpty &&
            hasTimeOverlap(
              reservation.startTime,
              reservation.endTime,
              existStart,
              existEnd,
            )) {
          throw StateError('Sorry, this time slot is no longer available.');
        }
      }

      tx.set(docRef, data);
      for (final lockRef in lockRefs) {
        tx.set(lockRef, {
          'reservationId': docRef.id,
          'studioId': reservation.studioId,
          'date': reservation.date,
        });
      }
    }).timeout(_timeout);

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

  /// EXPIRE: Menandai 1 Reservation beserta Payment PENDING-nya menjadi EXPIRED
  /// secara atomik menggunakan transaksi Firestore dan hanya jika Reservation
  /// masih berstatus PENDING dan sudah melewati expiresAt.
  Future<void> expireReservationAndPayments(String reservationId) async {
    if (reservationId.isEmpty) return;

    final resRef = _reservationsRef.doc(reservationId);
    final paymentSnap = await _paymentsRef
        .where('reservationId', isEqualTo: reservationId)
        .get()
        .timeout(_timeout);

    await _db.runTransaction((tx) async {
      final resSnap = await tx.get(resRef);
      if (!resSnap.exists) return;

      final resData = resSnap.data();
      final currentStatus = resData?['status'] as String? ?? '';
      if (currentStatus != ReservationStatus.PENDING.name) return;

      final expiresAt = DateTime.tryParse(
        resData?['expiresAt'] as String? ?? '',
      );
      if (expiresAt != null && DateTime.now().isBefore(expiresAt)) return;

      final pendingPayRefs = <DocumentReference<Map<String, dynamic>>>[];
      for (final payDoc in paymentSnap.docs) {
        final paySnap = await tx.get(payDoc.reference);
        if (!paySnap.exists) continue;
        final payStatus = paySnap.data()?['status'] as String? ?? '';
        if (payStatus == PaymentStatus.PENDING.name) {
          pendingPayRefs.add(payDoc.reference);
        }
      }

      tx.update(resRef, {'status': ReservationStatus.EXPIRED.name});
      for (final payRef in pendingPayRefs) {
        tx.update(payRef, {'status': PaymentStatus.EXPIRED.name});
      }
    }).timeout(_timeout);
  }

  /// EXPIRE: Memeriksa semua Reservation PENDING yang sudah melewati expiresAt
  /// (misalnya saat aplikasi ditutup lalu dibuka kembali), lalu mengubah status
  /// Reservation dan Payment terkait menjadi EXPIRED.
  Future<void> expireOverduePendingBookings({String? customerId}) async {
    Query<Map<String, dynamic>> query = _reservationsRef.where(
      'status',
      isEqualTo: ReservationStatus.PENDING.name,
    );
    if (customerId != null && customerId.isNotEmpty) {
      query = query.where('customerId', isEqualTo: customerId);
    }

    final snapshot = await query.get().timeout(_timeout);
    final now = DateTime.now();

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final expiresAt = DateTime.tryParse(data['expiresAt'] as String? ?? '');
      if (expiresAt != null && expiresAt.isBefore(now)) {
        await expireReservationAndPayments(doc.id);
      }
    }
  }

  // ---------------------------------------------------------------------
  // CRUD Favorites (koleksi 'favorites')
  // ---------------------------------------------------------------------

  /// READ: Ambil daftar studioId yang di-favorite oleh user tertentu.
  Future<Set<String>> getFavoriteStudioIds(String userId) async {
    final snapshot = await _db
        .collection('favorites')
        .where('userId', isEqualTo: userId)
        .get()
        .timeout(_timeout);
    return snapshot.docs
        .map((doc) => doc.data()['studioId'] as String? ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  /// CREATE / DELETE: Tambah atau hapus studio dari daftar favorite di Firestore.
  Future<void> toggleFavorite(
    String userId,
    String studioId,
    bool isCurrentlyFavorite,
  ) async {
    final docRef = _db.collection('favorites').doc('${userId}_$studioId');
    if (isCurrentlyFavorite) {
      await docRef.delete().timeout(_timeout);
    } else {
      await docRef
          .set({'userId': userId, 'studioId': studioId})
          .timeout(_timeout);
    }
  }
}
