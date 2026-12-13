import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/studio.dart';
import '../services/firestore_service.dart';
import 'booking_confirmed_page.dart';
import 'detail_page.dart';
import 'find_studio_page.dart';
import 'my_bookings_page.dart';
import 'search_result_page.dart';

class HomePage extends StatefulWidget {
  final int initialMenu;

  const HomePage({super.key, this.initialMenu = 0});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  // Menyimpan menu yang dipilih, daftar favorit, dan kontrol scroll
  late int selectedMenu;
  final FirestoreService _firestoreService = FirestoreService();
  final Set<String> favoriteStudios = {};
  final ScrollController scrollController = ScrollController();
  bool showScrollTop = false;

  String get _currentUserId =>
      FirebaseAuth.instance.currentUser?.uid ?? 'guest_customer';

  Future<void> _loadFavorites() async {
    try {
      final ids = await _firestoreService.getFavoriteStudioIds(_currentUserId);
      if (!mounted) return;
      setState(() {
        favoriteStudios
          ..clear()
          ..addAll(ids);
      });
    } catch (_) {}
  }

  // READ - Menyimpan hasil pembacaan data studio dari Firestore
  late final Future _studios = searchStudios();

  Future<void> _expireOverdueBookings() async {
    try {
      await _firestoreService.expireOverduePendingBookings();
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    selectedMenu = widget.initialMenu;
    _expireOverdueBookings();
    _loadFavorites();

    // Menampilkan tombol kembali ke atas saat halaman di-scroll
    scrollController.addListener(() {
      final harusMuncul = scrollController.offset > 150;
      if (showScrollTop != harusMuncul && mounted) {
        setState(() {
          showScrollTop = harusMuncul;
        });
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _expireOverdueBookings();
    }
  }

  // Menghapus kontrol scroll saat halaman ditutup
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    scrollController.dispose();
    super.dispose();
  }

  // READ - Mengambil data studio dari koleksi studios melalui FirestoreService
  Future<List<Studio>> searchStudios() {
    return _firestoreService.getStudios();
  }

  // Menampilkan halaman utama atau halaman My Bookings sesuai menu yang dipilih
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F3),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                // Menentukan isi halaman berdasarkan menu yang dipilih
                Expanded(
                  child: selectedMenu == 2
                      ? const MyBookingsContent()
                      : SingleChildScrollView(
                          controller: scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildHeader(),
                              _buildStudioMatchCard(),
                              const SizedBox(height: 20),
                              _buildSectionTitle(),
                              const SizedBox(height: 10),
                              _buildStudioList(),
                              const SizedBox(height: 15),
                            ],
                          ),
                        ),
                ),

                // Menampilkan navigasi bawah
                _buildBottomNav(),
              ],
            ),

            // Menampilkan tombol kembali ke atas saat diperlukan
            if (showScrollTop && selectedMenu == 0) _buildScrollTopButton(),
          ],
        ),
      ),
    );
  }

  // Menampilkan sapaan dan avatar pengguna
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Good morning', style: gaya(12, const Color(0xFF777777))),
                const SizedBox(height: 4),
                Text(
                  'Find your space.',
                  style: gaya(
                    24,
                    const Color(0xFF182522),
                    FontWeight.w600,
                    -0.8,
                  ),
                ),
              ],
            ),
          ),
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFD8F26A),
            child: Text(
              'KA',
              style: gaya(11, const Color(0xFF25332C), FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  // Menampilkan kartu Studio Match untuk membuka halaman pencarian studio
  Widget _buildStudioMatchCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const FindStudioPage()),
        ).then((_) => _loadFavorites()),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1F302F),
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Menampilkan dekorasi lingkaran pada kartu
              Positioned(
                top: -45,
                right: -45,
                child: Container(
                  width: 125,
                  height: 125,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF385040),
                  ),
                ),
              ),
              Positioned(
                top: -22,
                right: -22,
                child: Container(
                  width: 75,
                  height: 75,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFF2B3E32),
                  ),
                ),
              ),

              // Menampilkan teks dan kolom pencarian
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 30, 18, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STUDIO MATCH',
                      style: gaya(
                        9,
                        const Color(0xFFD8F26A),
                        FontWeight.bold,
                        1.2,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'What are you\ncreating today?',
                      style: gaya(
                        25,
                        Colors.white,
                        FontWeight.w600,
                        -0.4,
                        1.15,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search,
                            color: Color(0xFFFF775E),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Location, date, people...',
                            style: gaya(11, Colors.grey),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.grey,
                            size: 13,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Menampilkan judul daftar studio dan tombol See All
  Widget _buildSectionTitle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CURATED FOR YOU',
                style: gaya(8.5, const Color(0xFF777777), FontWeight.w600, 1),
              ),
              const SizedBox(height: 4),
              Text(
                'Studios nearby',
                style: gaya(19, const Color(0xFF182522), FontWeight.w600, -0.4),
              ),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SearchResultPage()),
            ).then((_) => _loadFavorites()),
            child: Text(
              'See all',
              style: gaya(12, const Color(0xFF777777), FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  // READ - Menampilkan daftar studio yang berhasil diambil dari Firestore
  Widget _buildStudioList() {
    return FutureBuilder(
      future: _studios,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(height: 140);
        }

        final List studios = (snapshot.data as List?) ?? [];

        // Menampilkan pesan jika data gagal dimuat atau tidak ditemukan
        if (studios.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(30),
            child: Center(
              child: Text(
                snapshot.hasError
                    ? 'Gagal memuat: ${snapshot.error}'
                    : 'Studio tidak ditemukan.',
                style: gaya(13),
              ),
            ),
          );
        }

        // Menampilkan setiap studio dalam bentuk kartu
        return Column(
          children: [
            for (final studio in studios)
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
                child: _buildStudioCard(studio as Studio),
              ),
          ],
        );
      },
    );
  }

  // Menampilkan informasi satu studio dalam bentuk kartu
  Widget _buildStudioCard(Studio studio) {
    final studioKey = studio.studioId.isNotEmpty
        ? studio.studioId
        : 'studio_${studio.id}';
    final isFavorite = favoriteStudios.contains(studioKey);

    return GestureDetector(
      // Membuka halaman detail studio yang dipilih
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => DetailPage(studio: studio)),
      ),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Menampilkan foto, kategori, dan tombol favorit studio
            Stack(
              children: [
                Image.network(
                  studio.imageUrl,
                  width: double.infinity,
                  height: 140,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 140,
                    width: double.infinity,
                    color: const Color(0xFFE7E5DF),
                    child: const Icon(
                      Icons.photo_camera_outlined,
                      size: 32,
                      color: Colors.grey,
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  left: 9,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      studio.category,
                      style: gaya(
                        8.5,
                        const Color(0xFF25332C),
                        FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  right: 9,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      // Simpan atau hapus status favorit langsung ke Firestore
                      onPressed: () async {
                        final nextFavorite = !isFavorite;
                        setState(() {
                          if (nextFavorite) {
                            favoriteStudios.add(studioKey);
                          } else {
                            favoriteStudios.remove(studioKey);
                          }
                        });
                        try {
                          await _firestoreService.toggleFavorite(
                            _currentUserId,
                            studioKey,
                            isFavorite,
                          );
                        } catch (_) {
                          if (!mounted) return;
                          setState(() {
                            if (nextFavorite) {
                              favoriteStudios.remove(studioKey);
                            } else {
                              favoriteStudios.add(studioKey);
                            }
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Failed to update favorite.'),
                            ),
                          );
                        }
                      },
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        size: 16,
                        color: isFavorite
                            ? const Color(0xFFE53935)
                            : const Color(0xFF25332C),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Menampilkan nama, lokasi, kapasitas, dan harga studio
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studio.name,
                    style: gaya(14, const Color(0xFF182522), FontWeight.w600),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 12,
                        color: Color(0xFF8A8A8A),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        studio.location,
                        style: gaya(9.5, const Color(0xFF8A8A8A)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(
                    height: 1,
                    thickness: 0.6,
                    color: Color(0xFFEAE9E5),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          studio.people,
                          style: gaya(9, const Color(0xFF8A8A8A)),
                        ),
                      ),
                      Text(
                        '${studio.price} ${studio.duration}',
                        style: gaya(
                          10,
                          const Color(0xFF182522),
                          FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Menampilkan navigasi bawah aplikasi
  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEDE8E1), width: 0.8)),
      ),
      padding: EdgeInsets.only(
        top: 9,
        bottom: MediaQuery.of(context).padding.bottom > 0
            ? (MediaQuery.of(context).padding.bottom * 0.7)
            : 8,
      ),
      child: Row(
        children: [
          _buildMenuItem('Home', 0),
          _buildMenuItem('Browse', 1),
          _buildMenuItem('My Bookings', 2),
          _buildMenuItem('Profile', 3),
        ],
      ),
    );
  }

  // Mengatur pilihan menu dan perpindahan halaman
  Widget _buildMenuItem(String label, int index) {
    final isSelected = selectedMenu == index;
    final color = isSelected
        ? const Color(0xFFFF5E36)
        : const Color(0xFF8A8F8B);

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() => selectedMenu = index);
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SearchResultPage()),
            );
          } else if (index == 3) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$label - MyStudio'),
                duration: const Duration(seconds: 1),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomPaint(
                size: const Size(22, 22),
                painter: _MenuIconPainter(index: index, color: color),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: gaya(
                  10,
                  color,
                  isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Membuat tombol untuk kembali ke bagian atas halaman
  Widget _buildScrollTopButton() {
    return Positioned(
      right: 26,
      bottom: 85,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: Color(0xFF182522),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: () => scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut,
          ),
          icon: const Icon(
            Icons.keyboard_arrow_up,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}

// Menggambar ikon untuk setiap menu navigasi bawah
class _MenuIconPainter extends CustomPainter {
  final int index;
  final Color color;

  _MenuIconPainter({required this.index, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final garis = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (index == 0) gambarRumah(canvas, size, garis);
    if (index == 1) gambarCari(canvas, size, garis);
    if (index == 2) gambarKalender(canvas, size, garis);
    if (index == 3) gambarProfil(canvas, size, garis);
  }

  // Menggambar ikon Home
  void gambarRumah(Canvas canvas, Size s, Paint garis) {
    final atapDanDinding = Path()
      ..moveTo(s.width * 0.5, s.height * 0.10)
      ..lineTo(s.width * 0.12, s.height * 0.44)
      ..lineTo(s.width * 0.20, s.height * 0.44)
      ..lineTo(s.width * 0.20, s.height * 0.92)
      ..lineTo(s.width * 0.80, s.height * 0.92)
      ..lineTo(s.width * 0.80, s.height * 0.44)
      ..lineTo(s.width * 0.88, s.height * 0.44)
      ..close();

    final pintu = Path()
      ..moveTo(s.width * 0.39, s.height * 0.92)
      ..lineTo(s.width * 0.39, s.height * 0.60)
      ..lineTo(s.width * 0.61, s.height * 0.60)
      ..lineTo(s.width * 0.61, s.height * 0.92);

    canvas.drawPath(atapDanDinding, garis);
    canvas.drawPath(pintu, garis);
  }

  // Menggambar ikon Browse atau pencarian
  void gambarCari(Canvas canvas, Size s, Paint garis) {
    canvas.drawCircle(
      Offset(s.width * 0.44, s.height * 0.44),
      s.width * 0.27,
      garis,
    );
    canvas.drawLine(
      Offset(s.width * 0.63, s.height * 0.63),
      Offset(s.width * 0.86, s.height * 0.86),
      garis,
    );
  }

  // Menggambar ikon My Bookings
  void gambarKalender(Canvas canvas, Size s, Paint garis) {
    final kotak = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        s.width * 0.15,
        s.height * 0.22,
        s.width * 0.70,
        s.height * 0.70,
      ),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(kotak, garis);
    canvas.drawLine(
      Offset(s.width * 0.34, s.height * 0.10),
      Offset(s.width * 0.34, s.height * 0.25),
      garis,
    );
    canvas.drawLine(
      Offset(s.width * 0.66, s.height * 0.10),
      Offset(s.width * 0.66, s.height * 0.25),
      garis,
    );
    canvas.drawLine(
      Offset(s.width * 0.15, s.height * 0.42),
      Offset(s.width * 0.85, s.height * 0.42),
      garis,
    );
  }

  // Menggambar ikon Profile
  void gambarProfil(Canvas canvas, Size s, Paint garis) {
    canvas.drawCircle(
      Offset(s.width * 0.5, s.height * 0.34),
      s.width * 0.18,
      garis,
    );
    final bahu = Path()
      ..moveTo(s.width * 0.18, s.height * 0.90)
      ..cubicTo(
        s.width * 0.20,
        s.height * 0.63,
        s.width * 0.80,
        s.height * 0.63,
        s.width * 0.82,
        s.height * 0.90,
      );
    canvas.drawPath(bahu, garis);
  }

  @override
  bool shouldRepaint(covariant _MenuIconPainter old) =>
      old.color != color || old.index != index;
}
