import 'package:flutter/material.dart';

import '../models/studio.dart';
import '../services/firestore_service.dart';
import 'booking_summary_page.dart';

class AvailabilityPage extends StatefulWidget {
  final Studio? studio;
  final String? initialDateText;
  final String? initialTime;
  final int? initialDuration;
  final List<int>? availableDurations;

  const AvailabilityPage({
    super.key,
    this.studio,
    this.initialDateText,
    this.initialTime = '11:00',
    this.initialDuration = 2,
    this.availableDurations,
  });

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {
  late final Studio _studio;

  // Selected State
  late String _selectedDateText;
  late String _selectedTime;
  late int _selectedDuration;

  // Time Slots (di-generate otomatis dari openTime..closeTime Studio)
  late final List<Map<String, dynamic>> _timeSlots;

  // Duration Options (in hours)
  late final List<int> _durations;

  final FirestoreService _firestoreService = FirestoreService();
  List<Map<String, String>> _bookedRanges = [];
  bool _isLoadingSlots = true;
  bool _hasLoadError = false;

  static const Color primaryOrange = Color(0xFFFF5E36);
  static const Color darkInk = Color(0xFF16221F);
  static const Color mutedGrey = Color(0xFF383D3B);
  static const Color cardBorder = Color(0xFFEBE8E1);
  static const Color bgSurface = Color(0xFFF7F5F0);
  static const Color greenBrand = Color(0xFF0D7A4D);
  static const Color darkButtonBg = Color(0xFF222426);

  @override
  void initState() {
    super.initState();
    _studio = widget.studio ?? dummyStudios[0];
    _timeSlots = _generateTimeSlots(_studio.openTime, _studio.closeTime);
    _selectedDateText = widget.initialDateText ?? _formatDate(DateTime.now());
    _selectedTime = widget.initialTime ?? '11:00';
    _selectedDuration = widget.initialDuration ?? 2;

    final defaultDurations = widget.availableDurations ?? [1, 2, 3];
    if (widget.initialDuration != null &&
        !defaultDurations.contains(widget.initialDuration!)) {
      _durations = [...defaultDurations, widget.initialDuration!]..sort();
    } else {
      _durations = List.from(defaultDurations);
    }

    _loadBookedSlots();
  }

  String get _studioId =>
      _studio.studioId.isNotEmpty ? _studio.studioId : 'studio_${_studio.id}';

  // Ubah DateTime jadi teks pendek kayak "Sun, 13 Dec"
  String _formatDate(DateTime date) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
  }

  // Munculin kalender kalau kartu tanggal di-tap, terus refresh slot jamnya
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDateText = _formatDate(picked);
      _isLoadingSlots = true;
    });
    _loadBookedSlots();
  }

  // Bikin daftar jam otomatis dari jam buka sampai sebelum jam tutup studio
  List<Map<String, dynamic>> _generateTimeSlots(
    String openTime,
    String closeTime,
  ) {
    final openHour = int.tryParse(openTime.split(':')[0]) ?? 9;
    final closeHour = int.tryParse(closeTime.split(':')[0]) ?? 15;
    final slots = <Map<String, dynamic>>[];
    for (int h = openHour; h < closeHour; h++) {
      slots.add({
        'time': '${h.toString().padLeft(2, '0')}:00',
        'available': true,
      });
    }
    return slots;
  }

  // Cek apakah durasi yang dipilih nabrak jam tutup atau jadwal orang lain
  bool _isDurationAvailable(String startTime, int hours) {
    final endTime = _calculateEndTime(startTime, hours);
    final endHour = int.tryParse(endTime.split(':')[0]) ?? 0;
    final closeHour = int.tryParse(_studio.closeTime.split(':')[0]) ?? 15;
    if (endHour > closeHour) return false;

    return !_bookedRanges.any(
      (r) => FirestoreService.hasTimeOverlap(
        startTime,
        endTime,
        r['startTime']!,
        r['endTime']!,
      ),
    );
  }

  // Ambil jam yang udah dibooking dari Firestore buat tanggal yang dipilih
  Future<void> _loadBookedSlots() async {
    try {
      final ranges = await _firestoreService.getBookedRanges(
        _studioId,
        _selectedDateText,
      );
      if (!mounted) return;
      setState(() {
        _bookedRanges = ranges;
        _hasLoadError = false;
        for (final slot in _timeSlots) {
          final time = slot['time'] as String;
          // Tersedia jika minimal ada 1 durasi yang tidak bentrok & tidak lewat closeTime
          slot['available'] = _durations.any(
            (d) => _isDurationAvailable(time, d),
          );
        }
        final currentStillAvailable = _timeSlots.any(
          (s) => s['time'] == _selectedTime && s['available'] == true,
        );
        if (!currentStillAvailable) {
          final firstAvailable = _timeSlots.firstWhere(
            (s) => s['available'] == true,
            orElse: () => _timeSlots.first,
          );
          _selectedTime = firstAvailable['time'] as String;
        }
        if (!_isDurationAvailable(_selectedTime, _selectedDuration)) {
          _selectedDuration = _durations.firstWhere(
            (d) => _isDurationAvailable(_selectedTime, d),
            orElse: () => _durations.first,
          );
        }
        _isLoadingSlots = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasLoadError = true;
        _isLoadingSlots = false;
      });
    }
  }

  // Calculate End Time (e.g., 11:00 + 2 hrs = 13:00)
  String _calculateEndTime(String start, int hours) {
    try {
      final parts = start.split(':');
      final startH = int.parse(parts[0]);
      final startM = parts[1];
      final endH = startH + hours;
      return '${endH.toString().padLeft(2, '0')}:$startM';
    } catch (_) {
      return '';
    }
  }

  // Pricing Calculation based on Studio & Duration
  int _calculateRentalPrice(int hours) {
    return _studio.calculatePrice(hours);
  }

  String _formatRupiah(int value) {
    String str = value.toString();
    String result = '';
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        result += '.';
      }
      result += str[i];
    }
    return 'Rp$result';
  }

  @override
  Widget build(BuildContext context) {
    final endTime = _calculateEndTime(_selectedTime, _selectedDuration);
    final rentalPrice = _calculateRentalPrice(_selectedDuration);
    const serviceFee = 5000;
    final totalPrice = rentalPrice + serviceFee;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFE5E2DA)),
            ),
            child: const Icon(Icons.chevron_left, color: darkInk, size: 24),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'AVAILABILITY / JADWAL',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: mutedGrey,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Choose your slot',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: darkInk,
                letterSpacing: -0.6,
              ),
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: bgSurface,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header,
                    const SizedBox(height: 20),
                    _buildStudioMiniCard(),
                    const SizedBox(height: 20),
                    _buildDateSection(),
                    const SizedBox(height: 20),
                    _buildTimeSection(),
                    const SizedBox(height: 20),
                    _buildDurationSection(),
                    const SizedBox(height: 18),
                    _buildAvailabilityAlert(),
                    const SizedBox(height: 18),
                    _buildPricingCard(
                      endTime,
                      rentalPrice,
                      serviceFee,
                      totalPrice,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: _buildContinueButton(endTime, rentalPrice, serviceFee),
            ),
          ],
        ),
      ),
    );
  }

  // Section Date
  Widget _buildDateSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'DATE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Color(0xFF262928),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickDate,
          borderRadius: BorderRadius.circular(16),
          child: _buildWhiteCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedDateText,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: darkInk,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Tap to change date',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: greenBrand,
                      ),
                    ),
                  ],
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 20,
                  color: darkInk,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Section Start Time
  Widget _buildTimeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'START TIME',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: Color(0xFF262928),
              ),
            ),
            if (_isLoadingSlots) ...[
              const SizedBox(width: 8),
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: primaryOrange,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        if (_timeSlots.length <= 6)
          Column(
            children: [
              for (
                int rowStart = 0;
                rowStart < _timeSlots.length;
                rowStart += 3
              ) ...[
                if (rowStart > 0) const SizedBox(height: 10),
                Row(
                  children: [
                    for (int i = rowStart; i < rowStart + 3; i++) ...[
                      if (i > rowStart) const SizedBox(width: 10),
                      Expanded(
                        child: i < _timeSlots.length
                            ? _buildTimeSlotButton(_timeSlots[i])
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int col = 0; col < _timeSlots.length; col += 2) ...[
                  if (col > 0) const SizedBox(width: 10),
                  SizedBox(
                    width: 104,
                    child: Column(
                      children: [
                        _buildTimeSlotButton(_timeSlots[col]),
                        if (col + 1 < _timeSlots.length) ...[
                          const SizedBox(height: 10),
                          _buildTimeSlotButton(_timeSlots[col + 1]),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  // Section Duration
  Widget _buildDurationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'DURATION',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: Color(0xFF262928),
          ),
        ),
        const SizedBox(height: 8),
        _durations.length <= 3
            ? Row(
                children: [
                  for (int i = 0; i < _durations.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(child: _buildDurationButton(_durations[i])),
                  ],
                ],
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    for (int i = 0; i < _durations.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      SizedBox(
                        width: 95,
                        child: _buildDurationButton(_durations[i]),
                      ),
                    ],
                  ],
                ),
              ),
      ],
    );
  }

  // Studio Mini Card
  Widget _buildStudioMiniCard() {
    return _buildWhiteCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              _studio.imageUrl,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 60,
                height: 60,
                color: const Color(0xFFE5E2DA),
                child: const Icon(Icons.image_outlined, color: mutedGrey),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _studio.name,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: darkInk,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: mutedGrey,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _studio.location,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: mutedGrey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Availability Alert Banner (berubah sesuai kondisi loading / error / slot penuh)
  Widget _buildAvailabilityAlert() {
    final isError = _hasLoadError;
    final isUnavailable =
        !_hasLoadError && !_isLoadingSlots && !_hasValidSelection;
    final isAlert = isError || isUnavailable;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: isAlert ? const Color(0xFFFDECEC) : const Color(0xFFEAF5EE),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isAlert ? Colors.red.shade700 : const Color(0xFF1B7D50),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isAlert ? Icons.close : Icons.check,
              color: Colors.white,
              size: 19,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isError
                      ? 'Unable to check schedule'
                      : (isUnavailable
                            ? 'No available slot'
                            : 'This slot is available'),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isAlert
                        ? Colors.red.shade900
                        : const Color(0xFF0F4A2F),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isError
                      ? 'Check your connection and try again'
                      : (isUnavailable
                            ? 'Please choose another time or date'
                            : 'Operating hours & schedules checked'),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: isAlert
                        ? Colors.red.shade800
                        : const Color(0xFF175238),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Summary & Pricing Card
  Widget _buildPricingCard(
    String endTime,
    int rentalPrice,
    int serviceFee,
    int totalPrice,
  ) {
    return _buildWhiteCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$_selectedDateText · $_selectedTime–$endTime',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF16221F),
                ),
              ),
              Text(
                _formatRupiah(rentalPrice),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: darkInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Service fee',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF16221F),
                ),
              ),
              Text(
                _formatRupiah(serviceFee),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: darkInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(color: Color(0xFFF1EFEA), height: 1, thickness: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: darkInk,
                ),
              ),
              Text(
                _formatRupiah(totalPrice),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: darkInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  bool get _hasValidSelection =>
      !_isLoadingSlots &&
      !_hasLoadError &&
      _timeSlots.any((s) => s['available'] == true) &&
      _isDurationAvailable(_selectedTime, _selectedDuration);

  // Bottom Continue Button
  Widget _buildContinueButton(String endTime, int rentalPrice, int serviceFee) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        // Pakai await biar pas user tekan Back dari summary, slot langsung ke-refresh
        onPressed: !_hasValidSelection
            ? null
            : () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BookingSummaryPage(
                      studioId: _studioId,
                      studioName: _studio.name,
                      studioLocation:
                          '${_studio.hostName} · ${_studio.location}',
                      studioImage: _studio.imageUrl,
                      dateText: _selectedDateText,
                      startTime: _selectedTime,
                      endTime: endTime,
                      durationHours: _selectedDuration,
                      guestsText: _studio.people,
                      rentalPrice: rentalPrice,
                      serviceFee: serviceFee,
                    ),
                  ),
                );
                if (mounted) {
                  _loadBookedSlots();
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Text(
              'Continue',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            SizedBox(width: 4),
            Icon(Icons.chevron_right, size: 20, color: Colors.white),
          ],
        ),
      ),
    );
  }

  // Reusable White Card with subtle border
  Widget _buildWhiteCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cardBorder, width: 1),
      ),
      child: child,
    );
  }

  // Time Slot Button
  Widget _buildTimeSlotButton(Map<String, dynamic> slot) {
    final time = slot['time'] as String;
    final isAvailable = slot['available'] as bool;
    final isSelected = isAvailable && _selectedTime == time;

    Color bgColor;
    Color textColor;
    Border? border;
    TextDecoration? decoration;

    if (!isAvailable) {
      bgColor = const Color(0xFFEBE8E2);
      textColor = const Color(0xFFA5A39D);
      border = null;
      decoration = TextDecoration.lineThrough;
    } else if (isSelected) {
      bgColor = darkButtonBg;
      textColor = Colors.white;
      border = null;
      decoration = null;
    } else {
      bgColor = Colors.white;
      textColor = darkInk;
      border = Border.all(color: cardBorder, width: 1);
      decoration = null;
    }

    return InkWell(
      onTap: isAvailable
          ? () {
              setState(() {
                _selectedTime = time;
                if (!_isDurationAvailable(_selectedTime, _selectedDuration)) {
                  _selectedDuration = _durations.firstWhere(
                    (d) => _isDurationAvailable(_selectedTime, d),
                    orElse: () => _durations.first,
                  );
                }
              });
            }
          : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: border,
        ),
        child: Text(
          time,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: textColor,
            decoration: decoration,
          ),
        ),
      ),
    );
  }

  // Duration Button
  Widget _buildDurationButton(int hours) {
    final isAvailable = _isDurationAvailable(_selectedTime, hours);
    final isSelected = isAvailable && _selectedDuration == hours;
    final text = '$hours ${hours == 1 ? 'hour' : 'hours'}';

    Color bgColor;
    Color textColor;
    Border? border;
    TextDecoration? decoration;

    if (!isAvailable) {
      bgColor = const Color(0xFFEBE8E2);
      textColor = const Color(0xFFA5A39D);
      border = null;
      decoration = TextDecoration.lineThrough;
    } else if (isSelected) {
      bgColor = darkButtonBg;
      textColor = Colors.white;
      border = null;
      decoration = null;
    } else {
      bgColor = Colors.white;
      textColor = darkInk;
      border = Border.all(color: cardBorder, width: 1);
      decoration = null;
    }

    return InkWell(
      onTap: isAvailable
          ? () {
              setState(() {
                _selectedDuration = hours;
              });
            }
          : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: border,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textColor,
            decoration: decoration,
          ),
        ),
      ),
    );
  }
}
