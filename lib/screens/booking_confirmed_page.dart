import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'home_page.dart';

// Warna dan gaya teks
const gelap = Color(0xFF182522);
const abu = Color(0xFF777777);
const oranye = Color(0xFFFF775E);
const krem = Color(0xFFF8F7F3);
const pinggir = Color(0xFFEAE9E5);

TextStyle gaya(
  double size, [
  Color? color,
  FontWeight? weight,
  double? spacing,
  double? height,
]) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: spacing,
  height: height,
);

// 2. Koneksi Firebase dan fungsi READ
FirebaseFirestore get db => FirebaseFirestore.instance;

// READ: Mengambil semua reservasi milik user yang lagi login dari Firestore
Stream getReservations() {
  final currentUid =
      FirebaseAuth.instance.currentUser?.uid ?? 'guest_customer';
  return db
      .collection('reservations')
      .where('customerId', isEqualTo: currentUid)
      .snapshots()
      .map((hasil) {
        final daftar = hasil.docs.map(rapikanDataReservasi).toList();
        daftar.sort(
          (a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'),
        );
        return daftar;
      });
}

// Mengolah data reservasi agar tanggal dan jam siap ditampilkan
Map rapikanDataReservasi(QueryDocumentSnapshot doc) {
  final r = doc.data() as Map;
  const namaHari = {
    'Mon': 'Monday',
    'Tue': 'Tuesday',
    'Wed': 'Wednesday',
    'Thu': 'Thursday',
    'Fri': 'Friday',
    'Sat': 'Saturday',
    'Sun': 'Sunday',
  };

  final pisahTanggal = '${r['date']}'.split(', '); // Contoh: 'Fri, 23 May'

  return {
    ...r,
    'reservationId': doc.id,
    'hari': namaHari[pisahTanggal.first] ?? pisahTanggal.first,
    'tanggal': pisahTanggal.last,
    'jam': '${r['startTime']}–${r['endTime']}',
    'durasi': '${r['durationHours']} hours',
  };
}

// 3. Halaman Booking Confirmed
class BookingConfirmedPage extends StatelessWidget {
  final String? reservationId; // null = otomatis ambil reservasi terbaru

  const BookingConfirmedPage({super.key, this.reservationId});

  // READ: Mengambil detail reservasi dan menggabungkannya dengan data studio
  Stream getReservation() => getReservations().asyncMap((semua) async {
    final List daftar = semua as List;
    final cocok = daftar.where(
      (r) => reservationId == null || r['reservationId'] == reservationId,
    );
    if (cocok.isEmpty) return null;

    final reservasi = cocok.first as Map;
    final studioDoc = await db
        .collection('studios')
        .doc(reservasi['studioId'])
        .get();
    final studioData = studioDoc.data() ?? {};

    return {...studioData, ...reservasi};
  });

  // Mengubah angka harga menjadi format dengan pemisah ribuan
  String formatHarga(dynamic angka) {
    final teks = '${angka ?? 0}';
    String hasil = '';
    int hitung = 0;

    for (int i = teks.length - 1; i >= 0; i--) {
      hasil = teks[i] + hasil;
      hitung++;
      if (hitung % 3 == 0 && i != 0) {
        hasil = ',$hasil';
      }
    }
    return hasil;
  }

  // Membuka link Google Maps atau WhatsApp melalui aplikasi eksternal
  Future _bukaLink(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  // Menampilkan data reservasi yang berhasil diambil dari Firestore
  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: getReservation(),
      builder: (context, snapshot) {
        final b = snapshot.data as Map?;

        if (b == null) {
          return Scaffold(
            backgroundColor: krem,
            appBar: AppBar(backgroundColor: krem),
            body: Center(
              child: Text(
                snapshot.hasError
                    ? 'Gagal memuat: ${snapshot.error}'
                    : snapshot.connectionState == ConnectionState.waiting
                    ? ''
                    : 'Booking tidak ditemukan.',
              ),
            ),
          );
        }

        // Menyusun halaman dari bagian Header hingga Body
        return Scaffold(
          backgroundColor: krem,
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_buildHeader(context, b), _buildBody(context, b)],
            ),
          ),
        );
      },
    );
  }

  // BAGIAN 1: Header, status booking, dan ringkasan studio
  Widget _buildHeader(BuildContext context, Map b) {
    const hijauMuda = Color(0xFFD8F26A);
    const abuHijau = Color(0xFF9FB0AB);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(color: Color(0xFF1F302F)),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          Positioned(
            top: -50,
            right: -60,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF34462E), width: 16),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 12,
              20,
              24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Color(0xFF3A4C4A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.chevron_left,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    const Icon(Icons.check, color: hijauMuda, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'BOOKING ${b['status']}',
                      style: gaya(11, hijauMuda, FontWeight.bold, 1),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Your studio day,\nmade simple.',
                  style: gaya(30, Colors.white, FontWeight.w600, -0.8, 1.15),
                ),
                const SizedBox(height: 8),
                Text(
                  'Everything you need for a smooth session is right here.',
                  style: gaya(12, const Color(0xFFB8C4C0)),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2B3E3C),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF3A4C4A)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          b['studioImage'] ?? b['imageUrl'] ?? '',
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 50,
                                height: 50,
                                color: const Color(0xFF3A4C4A),
                              ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'YOUR STUDIO',
                              style: gaya(9, abuHijau, null, 0.8),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${b['studioName']}',
                              style: gaya(15, Colors.white, FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Hosted by ${b['hostName'] ?? 'Studio Host'}',
                              style: gaya(10, abuHijau),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDF3E7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${b['status']}',
                          style: gaya(
                            9,
                            const Color(0xFF1B8A5A),
                            FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // BAGIAN 2: Lokasi, jadwal, harga, tips, aturan, dan tombol aksi
  Widget _buildBody(BuildContext context, Map b) {
    const hijau = Color(0xFF1B8A5A);

    final isKemang = b['locationId'] == 'loc_kemang';
    final jalan = isKemang ? 'Jl. Kemang Raya No. 12' : '${b['studioName']}';
    final daerah = isKemang
        ? 'Kemang, Mampang Prapatan, South Jakarta'
        : '${b['location'] ?? b['studioLocation'] ?? ''}';

    final hargaFormatted = formatHarga(b['totalPrice']);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Kotak Lokasi & View Map
          _buildBox(
            IntrinsicHeight(
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE9E3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                      color: oranye,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'LOCATION',
                          style: gaya(7, const Color(0xFF999999), null, 0.8),
                        ),
                        const SizedBox(height: 3),
                        Text(jalan, style: gaya(11, gelap, FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(daerah, style: gaya(8, abu)),
                      ],
                    ),
                  ),
                  _buildGaris(),
                  InkWell(
                    onTap: () => _bukaLink(
                      Uri.https('www.google.com', '/maps/search/', {
                        'api': '1',
                        'query': '$jalan, $daerah',
                      }),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'View',
                              style: gaya(8, oranye, FontWeight.w600),
                            ),
                            Text(
                              'map',
                              style: gaya(8, oranye, FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Kotak Date, Time, dan Paid
          _buildBox(
            IntrinsicHeight(
              child: Row(
                children: [
                  _buildInfo('DATE', '${b['tanggal']}', '${b['hari']}'),
                  _buildGaris(),
                  _buildInfo('TIME', '${b['jam']}', '${b['durasi']}'),
                  _buildGaris(),
                  _buildInfo(
                    'PAID',
                    'Rp$hargaFormatted',
                    b['status'] == 'PENDING'
                        ? 'Waiting for payment'
                        : 'Payment received',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // Bagian 01: Before You Go
          _buildSectionTitle('01', 'BEFORE YOU GO', 'Prepare for your session'),
          const SizedBox(height: 12),
          _buildBox(
            Column(
              children: [
                _buildTipRow(
                  Icons.access_time,
                  'Arrive 10 minutes early',
                  'Allow time for studio orientation before your session.',
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 44, top: 8, bottom: 8),
                  child: Divider(height: 1, thickness: 1, color: pinggir),
                ),
                _buildTipRow(
                  Icons.group_outlined,
                  'Maximum ${b['capacity'] ?? 8} guests',
                  'Share the guest count with the owner in advance.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Bagian 02: Access & Rules
          _buildSectionTitle('02', 'ACCESS & RULES', 'Know before arrival'),
          const SizedBox(height: 12),
          _buildBox(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Access', style: gaya(11, gelap, FontWeight.bold)),
                const SizedBox(height: 4),
                RichText(
                  text: TextSpan(
                    style: gaya(9, abu, null, null, 1.35),
                    children: [
                      const TextSpan(
                        text: 'Enter through the glass door beside Kopi Kecil. Tell reception your booking is ',
                      ),
                      TextSpan(
                        text: '#${b['reservationId']}.',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: gelap,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(height: 1, color: pinggir),
                const SizedBox(height: 10),
                Text('Studio rules', style: gaya(11, gelap, FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Indoor shoes only. Food and drinks stay in the lounge. Return movable equipment after use.',
                  style: gaya(9, abu, FontWeight.normal, null, 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Kotak Informasi Bantuan WhatsApp
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECF7F2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Have questions about your booking?',
                  style: gaya(11, hijau, FontWeight.bold),
                ),
                const SizedBox(height: 5),
                RichText(
                  text: TextSpan(
                    style: gaya(9.5, const Color(0xFF5E6B66), null, null, 1.35),
                    children: const [
                      TextSpan(
                        text: 'If you need any help or have questions before your session, feel free to contact the ',
                      ),
                      TextSpan(
                        text: 'Booking Assistant via WhatsApp.',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F302F),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Membuka WhatsApp dengan pesan dan kode booking otomatis
          // Tombol Chat WhatsApp
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _bukaLink(
                Uri.https('wa.me', '/6281234567890', {
                  'text':
                      'Hello, I want to ask about my booking #${b['reservationId']}',
                }),
              ),
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: Text(
                'Chat Booking Assistant via WhatsApp',
                style: gaya(11, null, FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: hijau,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Navigasi ke halaman My Bookings pada menu HomePage
          // Tombol Navigasi ke My Bookings
          InkWell(
            onTap: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => const HomePage(initialMenu: 2),
              ),
              (route) => false,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: pinggir),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'View My Bookings',
                    style: gaya(10, oranye, FontWeight.w600),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, size: 16, color: oranye),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget kecil pendukung tampilan
  Widget _buildBox(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: pinggir),
    ),
    child: child,
  );

  Widget _buildGaris() =>
      const VerticalDivider(width: 20, thickness: 1, color: pinggir);

  Widget _buildInfo(String label, String value, String note) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: gaya(7, const Color(0xFF999999), null, 0.8)),
        const SizedBox(height: 3),
        Text(value, style: gaya(11, gelap, FontWeight.w600)),
        const SizedBox(height: 2),
        Text(note, style: gaya(7, abu)),
      ],
    ),
  );

  Widget _buildSectionTitle(String number, String label, String title) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Color(0xFF1F302F),
          shape: BoxShape.circle,
        ),
        child: Text(
          number,
          style: gaya(8, const Color(0xFFD8F26A), FontWeight.bold),
        ),
      ),
      const SizedBox(width: 10),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: gaya(8, oranye, FontWeight.bold, 0.8)),
          const SizedBox(height: 3),
          Text(title, style: gaya(16, gelap, FontWeight.w600)),
        ],
      ),
    ],
  );

  Widget _buildTipRow(IconData icon, String title, String desc) => Row(
    children: [
      Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F1EC),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: gelap),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: gaya(11, gelap, FontWeight.w600)),
            const SizedBox(height: 3),
            Text(desc, style: gaya(9, abu, null, null, 1.3)),
          ],
        ),
      ),
    ],
  );
}
