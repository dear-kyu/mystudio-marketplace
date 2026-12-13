import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firestore_service.dart';
import 'booking_confirmed_page.dart';

// Isi halaman My Bookings (ditampilkan di dalam HomePage)
class MyBookingsContent extends StatefulWidget {
  const MyBookingsContent({super.key});

  @override
  State<MyBookingsContent> createState() => _MyBookingsContentState();
}

class _MyBookingsContentState extends State<MyBookingsContent> {
  // 0 = Upcoming, 1 = Past, 2 = Cancelled
  int selectedTab = 0;

  final List tabs = ['Upcoming', 'Past', 'Cancelled'];

  // Menentukan status reservasi yang ditampilkan pada setiap tab
  static const status = [
    ['PENDING', 'CONFIRMED'],
    ['COMPLETED', 'EXPIRED'],
    ['CANCELLED'],
  ];

  // READ: mengambil daftar reservasi milik customer dari Firestore
  late final Stream _reservations = getReservations();

  @override
  void initState() {
    super.initState();
    _syncExpiredBookings();
  }

  Future<void> _syncExpiredBookings() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_customer';
      await FirestoreService().expireOverduePendingBookings(customerId: uid);
    } catch (_) {}
  }

  // UPDATE: sesuai method Customer.cancelReservation(reservationId) pada Class Diagram
  Future cancelReservation(String reservationId) async {
    await db.collection('reservations').doc(reservationId).update({
      'status': 'CANCELLED',
      'cancelledAt': DateTime.now().toIso8601String(),
    });
  }

  // Mengatur proses konfirmasi pembatalan reservasi pada tab Upcoming
  Future _konfirmasiCancel(Map b) async {
    final yakin = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel booking?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    await cancelReservation(b['reservationId']);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Judul halaman
          const Padding(
            padding: EdgeInsets.fromLTRB(22, 18, 22, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR SCHEDULE',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.2,
                    color: Color(0xFF777777),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'My bookings',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.8,
                    color: Color(0xFF182522),
                  ),
                ),
              ],
            ),
          ),

          // Tab Upcoming / Past / Cancelled
          Row(children: [_buildTab(0), _buildTab(1), _buildTab(2)]),

          const SizedBox(height: 16),

          // READ: menampilkan seluruh data reservasi dari Firestore sesuai tab yang dipilih
          StreamBuilder(
            stream: _reservations,
            builder: (context, snapshot) {
              if (!snapshot.hasData && !snapshot.hasError) {
                return const SizedBox.shrink();
              }
              final List semua = (snapshot.data as List?) ?? [];
              final data = semua
                  .where((b) => status[selectedTab].contains(b['status']))
                  .toList();

              if (data.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Text(
                      snapshot.hasError
                          ? 'Gagal memuat: ${snapshot.error}'
                          : 'No ${tabs[selectedTab].toLowerCase()} bookings.',
                      style: gaya(12, abu),
                    ),
                  ),
                );
              }

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  children: [
                    for (final (i, b) in data.indexed) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _buildBookingCard(b),
                    ],
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Mengatur perpindahan tab berdasarkan pilihan customer
  Widget _buildTab(int index) {
    final isSelected = selectedTab == index;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            selectedTab = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected
                    ? const Color(0xFFFF775E)
                    : const Color(0xFFE3E1DC),
                width: isSelected ? 2 : 1,
              ),
            ),
          ),
          child: Text(
            tabs[index],
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF182522),
            ),
          ),
        ),
      ),
    );
  }

  // Menampilkan detail reservasi dalam bentuk kartu
  Widget _buildBookingCard(Map b) {
    final tanggal = '${b['tanggal']}'.split(' '); // ['23', 'May']
    final isCancelled = b['status'] == 'CANCELLED';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pinggir),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status dan kode booking
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isCancelled
                      ? const Color(0xFFFDE8E8)
                      : const Color(0xFFE3F4EA),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  b['status'],
                  style: gaya(
                    7.5,
                    isCancelled
                        ? const Color(0xFFD32F2F)
                        : const Color(0xFF2E7D52),
                    FontWeight.bold,
                    0.5,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '#${b['reservationId']}',
                style: gaya(8, const Color(0xFF999999)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Foto dan nama studio
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              b['studioImage'],
              width: double.infinity,
              height: 120,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 120,
                width: double.infinity,
                color: const Color(0xFFE7E5DF),
                child: const Icon(Icons.photo_camera_outlined),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(b['studioName'], style: gaya(16, gelap, FontWeight.w600)),
          const SizedBox(height: 10),

          // Tanggal, jam, lokasi
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE9E3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      tanggal.first,
                      style: gaya(15, oranye, FontWeight.bold),
                    ),
                    Text(
                      tanggal.last.toUpperCase(),
                      style: gaya(7, oranye, FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${b['hari']}, ${b['jam']}',
                      style: gaya(11, gelap, FontWeight.w600),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${b['studioLocation']}'.split(' · ').last,
                      style: gaya(9, abu),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tombol Cancel di tab Upcoming dan navigasi ke Booking Guide
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (selectedTab == 0) ...[
                OutlinedButton(
                  onPressed: () => _konfirmasiCancel(b),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFFF5E36),
                    side: const BorderSide(color: Color(0xFFFF5E36)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  child: Text('Cancel', style: gaya(10, null, FontWeight.bold)),
                ),
                const SizedBox(width: 8),
              ],

              // Membuka halaman Booking Guide berdasarkan ID reservasi
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        BookingConfirmedPage(reservationId: b['reservationId']),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: gelap,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.chevron_right,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Open Booking Guide',
                        style: gaya(10, Colors.white, FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// Halaman MyBookings standalone jika dipanggil melalui Navigator.push
class MyBookingsPage extends StatelessWidget {
  const MyBookingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8F7F3),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE5E2DA)),
            ),
            child: const Icon(
              Icons.chevron_left,
              color: Color(0xFF16221F),
              size: 22,
            ),
          ),
        ),
      ),
      body: const SafeArea(top: false, child: MyBookingsContent()),
    );
  }
}
