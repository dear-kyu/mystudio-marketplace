import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/studio.dart';
import '../services/firestore_service.dart';
import 'detail_page.dart';

class SearchResultPage extends StatefulWidget {
  final String location;
  final String date;
  final String time;
  final String people;
  final String cooling;
  final String? category;
  final DateTime? selectedDate;
  final String? startTime;
  final int? durationHours;
  final int? minBudget;
  final int? maxBudget;

  const SearchResultPage({
    super.key,
    this.location = '',
    this.date = '',
    this.time = '',
    this.people = '4 people',
    this.cooling = 'Air conditioning',
    this.category,
    this.selectedDate,
    this.startTime,
    this.durationHours,
    this.minBudget,
    this.maxBudget,
  });

  @override
  State<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends State<SearchResultPage> {
  final Set<String> _favoriteStudioIds = {};

  String _selectedSort = 'Best match';
  final List<String> _sortOptions = [
    'Best match',
    'Price: Low to High',
    'Price: High to Low',
  ];

  final ScrollController _scrollController = ScrollController();
  bool _showBackToTopButton = false;

  final FirestoreService _firestoreService = FirestoreService();
  List<Studio> _studios = [];
  bool _isLoading = true;

  String get _currentUserId =>
      FirebaseAuth.instance.currentUser?.uid ?? 'guest_customer';

  Future<void> _loadFavorites() async {
    try {
      final ids = await _firestoreService.getFavoriteStudioIds(_currentUserId);
      if (!mounted) return;
      setState(() {
        _favoriteStudioIds
          ..clear()
          ..addAll(ids);
      });
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _loadStudios();
    _scrollController.addListener(() {
      if (_scrollController.offset >= 200) {
        if (!_showBackToTopButton) {
          setState(() {
            _showBackToTopButton = true;
          });
        }
      } else {
        if (_showBackToTopButton) {
          setState(() {
            _showBackToTopButton = false;
          });
        }
      }
    });
  }

  // Ambil data studio dari Firestore sesuai filter pencarian user
  Future<void> _loadStudios() async {
    try {
      final parsedPeople = int.tryParse(
        widget.people.replaceAll(RegExp(r'[^0-9]'), ''),
      );
      final filter = StudioFilter(
        city: widget.location,
        cooling: widget.cooling,
        category: widget.category,
        minCapacity: parsedPeople,
        date: widget.selectedDate,
        startTime: widget.startTime,
        duration: widget.durationHours,
        minBudget: widget.minBudget,
        maxBudget: widget.maxBudget,
      );
      final studios = await _firestoreService.getStudios(filter: filter);
      if (!mounted) return;
      setState(() {
        _studios = studios;
        _sortStudios();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _studios = [];
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to load studios. Please try again.')),
      );
    }
  }

  // Urutkan daftar studio sesuai pilihan dropdown (termurah, termahal, atau default)
  void _sortStudios() {
    if (_selectedSort == 'Price: Low to High') {
      _studios.sort(
        (a, b) => a.basePricePer2Hours.compareTo(b.basePricePer2Hours),
      );
    } else if (_selectedSort == 'Price: High to Low') {
      _studios.sort(
        (a, b) => b.basePricePer2Hours.compareTo(a.basePricePer2Hours),
      );
    } else {
      _studios.sort((a, b) => a.id.compareTo(b.id));
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _navigateToDetail(Studio studio) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailPage(
          studio: studio,
          selectedDate: widget.selectedDate,
          selectedStartTime: widget.startTime,
          selectedDurationHours: widget.durationHours,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth >= 600;

    return Scaffold(
      backgroundColor: const Color(0xFFFBF9F4),
      floatingActionButton: _showBackToTopButton
          ? SizedBox(
              width: 44,
              height: 44,
              child: FloatingActionButton(
                onPressed: _scrollToTop,
                backgroundColor: const Color(0xFF222B2E),
                elevation: 4,
                shape: const CircleBorder(),
                child: const Icon(
                  Icons.keyboard_arrow_up,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: ListView(
          controller: _scrollController,
          padding: EdgeInsets.symmetric(
            horizontal: isTablet ? 32 : 20,
            vertical: 14,
          ),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Tombol Back (Kembali)
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFE0DDD7),
                          width: 1,
                        ),
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.chevron_left,
                          color: Color(0xFF1E1E1E),
                          size: 22,
                        ),
                        onPressed: () => Navigator.pop(context),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        // Kategori: STUDIO MATCH
                        Text(
                          'STUDIO MATCH',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: Color(0xFF2E2A25),
                          ),
                        ),
                        SizedBox(height: 2),
                        // Judul: Hasil Pencarian Studio
                        Text(
                          'Hasil Pencarian Studio',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: Color(0xFF141414),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Kartu Gelap Ringkasan Filter Pencarian (Kontras Tinggi)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2528),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF323D42),
                      width: 1,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Filter Lokasi
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.location,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          // Filter Tanggal
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.date,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          // Filter Jam & Durasi
                          Row(
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                widget.time,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          // Filter Jumlah Orang
                          const Icon(
                            Icons.people_outline,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.people,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Filter Fasilitas AC
                          const Icon(
                            Icons.ac_unit,
                            size: 15,
                            color: Color(0xFF67D8E8),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.cooling,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          // Tombol Edit
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF354449),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              side: const BorderSide(
                                color: Color(0xFF56686F),
                                width: 1,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                                vertical: 7,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Label: MATCHING YOUR REQUEST
                const Text(
                  'MATCHING YOUR REQUEST',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: Color(0xFF2E2A25),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Teks Total Studio / Status Loading
                    Text(
                      _isLoading
                          ? 'Finding studios...'
                          : '${_studios.length} studios found',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: Color(0xFF141414),
                      ),
                    ),
                    // Dropdown Urutan
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedSort,
                        alignment: AlignmentDirectional.centerEnd,
                        borderRadius: BorderRadius.circular(14),
                        dropdownColor: Colors.white,
                        // Biar dropdown nggak jadi abu-abu pas habis dipilih
                        focusColor: Colors.transparent,
                        elevation: 3,
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          size: 15,
                          color: Color(0xFF333333),
                        ),
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF1E1E1E),
                          fontWeight: FontWeight.w700,
                        ),
                        selectedItemBuilder: (BuildContext context) {
                          return _sortOptions.map((String value) {
                            return Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                value,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF1E1E1E),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            );
                          }).toList();
                        },
                        items: _sortOptions.map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF1E1E1E),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() {
                              _selectedSort = newValue;
                              _sortStudios();
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Banner Info Hasil Cocok (Centang Hijau)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2F4EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: const [
                      Icon(Icons.check_circle_outline, color: Color(0xFF135A46), size: 18),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'These studios match your location, capacity, cooling, budget, date, time, and duration.',
                          style: TextStyle(
                            color: Color(0xFF135A46),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Daftar Studio Cards: 2 Kolom di Tablet, 1 Kolom di HP
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFF5E36),
                      ),
                    ),
                  )
                else if (isTablet) ...[
                  for (int i = 0; i < _studios.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildStudioCard(_studios[i], i)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: i + 1 < _studios.length
                                ? _buildStudioCard(_studios[i + 1], i + 1)
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                ] else ...[
                  for (int i = 0; i < _studios.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: _buildStudioCard(_studios[i], i),
                    ),
                ],

                const SizedBox(height: 10),

                // Teks Keterangan Footer di Bawah Halaman (tampil setelah data dimuat)
                if (!_isLoading) ...[
                  const Center(
                    child: Text(
                      'You’ve reached the end of the results.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF7A7873),
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
        );
      }

  // Fungsi Pembuat Kartu Studio (Studio Card)
  Widget _buildStudioCard(Studio studio, int index) {
    final studioKey = studio.studioId.isNotEmpty
        ? studio.studioId
        : 'studio_${studio.id}';
    final isFavorite = _favoriteStudioIds.contains(studioKey);

    return GestureDetector(
      onTap: () => _navigateToDetail(studio),
      child: Card(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFEFECE6), width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                // Foto / Gambar Studio
                SizedBox(
                  height: 195,
                  width: double.infinity,
                  child: Image.network(
                    studio.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFFEDE9E3),
                        child: Center(
                          child: Text(
                            studio.name,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Badge Persentase Cocok (98% MATCH)
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4F84B),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Text(
                      studio.matchPercentage,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Nama Studio (Judul)
                      Text(
                        studio.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      // Tombol Favorite / Love
                      IconButton(
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          size: 20,
                          color: isFavorite
                              ? const Color(0xFFE53935)
                              : const Color(0xFF222222),
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () async {
                          final nextFavorite = !isFavorite;
                          setState(() {
                            if (nextFavorite) {
                              _favoriteStudioIds.add(studioKey);
                            } else {
                              _favoriteStudioIds.remove(studioKey);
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
                                _favoriteStudioIds.remove(studioKey);
                              } else {
                                _favoriteStudioIds.add(studioKey);
                              }
                            });
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Failed to update favorite.'),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Lokasi Studio (Kemang, Jakarta)
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: Color(0xFF333333),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        studio.location,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF333333),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Tag Fasilitas (8 people, AC, 6 facilities)
                  Row(
                    children: [
                      _buildTag(studio.people),
                      const SizedBox(width: 6),
                      _buildTag(studio.cooling),
                      const SizedBox(width: 6),
                      _buildTag('${studio.facilities.length} facilities'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Titik Hijau & Status Ketersediaan
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF00A86B),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            studio.availableTime,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0D7A4D),
                            ),
                          ),
                        ],
                      ),
                      // Harga & Durasi Sewa
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            studio.price,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF141414),
                            ),
                          ),
                          Text(
                            studio.duration,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF333333),
                            ),
                          ),
                        ],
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

  Widget _buildTag(String tag) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9E2),
        borderRadius: BorderRadius.circular(6),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      child: Text(
        tag,
        style: const TextStyle(
          color: Color(0xFF141414),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
