import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../services/firestore_service.dart';
import 'payment.dart';

class BookingSummaryPage extends StatefulWidget {
  final String studioId;
  final String studioName;
  final String studioLocation;
  final String dateText;
  final String startTime;
  final String endTime;
  final int durationHours;
  final String guestsText;
  final int rentalPrice;
  final int serviceFee;
  final String studioImage;
  final String? reservationId;

  const BookingSummaryPage({
    super.key,
    this.studioId = 'studio_1',
    this.studioName = 'Atelier Kecil',
    this.studioLocation = 'Nadia Studio · Kemang',
    this.dateText = 'Fri, 23 May',
    this.startTime = '11:00',
    this.endTime = '13:00',
    this.durationHours = 2,
    this.guestsText = '4 people',
    this.rentalPrice = 90000,
    this.serviceFee = 5000,
    this.studioImage =
        'https://images.unsplash.com/photo-1586232702178-f044c5f4d4b7?auto=format&fit=crop&w=1000&q=85',
    this.reservationId,
  });

  @override
  State<BookingSummaryPage> createState() => _BookingSummaryPageState();
}

class _BookingSummaryPageState extends State<BookingSummaryPage> {
  final FirestoreService _firestoreService = FirestoreService();

  String? _reservationId;
  ReservationStatus _status = ReservationStatus.PENDING;
  bool _isSaving = false;

  late String _dateText;
  late String _startTime;
  late String _endTime;
  late int _durationHours;
  late String _guestsText;
  late int _rentalPrice;

  @override
  void initState() {
    super.initState();
    _reservationId = widget.reservationId;
    _dateText = widget.dateText;
    _startTime = widget.startTime;
    _endTime = widget.endTime;
    _durationHours = widget.durationHours;
    _guestsText = widget.guestsText;
    _rentalPrice = widget.rentalPrice;

    if (_reservationId != null && _reservationId!.isNotEmpty) {
      _loadReservationFromFirestore();
    }
  }

  String _calculateEndTime(String start, int hours) {
    final parts = start.split(':');
    final startH = int.tryParse(parts[0]) ?? 11;
    final startM = parts.length > 1 ? parts[1] : '00';
    final endH = startH + hours;
    return '${endH.toString().padLeft(2, '0')}:$startM';
  }

  // Ambil ulang data booking dari Firestore kalau halaman dibuka pakai reservationId
  Future<void> _loadReservationFromFirestore() async {
    if (_reservationId == null) return;
    final data = await _firestoreService.getReservationById(_reservationId!);
    if (data == null || !mounted) return;
    setState(() {
      _dateText = data.date;
      _startTime = data.startTime;
      _endTime = data.endTime;
      _durationHours = data.durationHours;
      _guestsText = data.guestsText;
      _rentalPrice = data.rentalPrice;
      _status = data.status;
    });
  }

  // Cek slot masih kosong atau nggak, terus simpan booking (status PENDING) ke Firestore
  Future<bool> _saveToFirestore() async {
    if (_reservationId != null) return true;

    setState(() => _isSaving = true);
    try {
      final available = await _firestoreService.isSlotAvailable(
        widget.studioId,
        _dateText,
        _startTime,
        _endTime,
      );
      if (!available) {
        if (!mounted) return false;
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sorry, this time slot is no longer available.'),
          ),
        );
        return false;
      }

      final totalPayment = _rentalPrice + widget.serviceFee;
      final now = DateTime.now();
      final currentUid =
          FirebaseAuth.instance.currentUser?.uid ?? 'guest_customer';
      final newReservation = Reservation(
        reservationId: '',
        customerId: currentUid,
        studioId: widget.studioId,
        date: _dateText,
        startTime: _startTime,
        endTime: _endTime,
        rentalPrice: _rentalPrice,
        serviceFee: widget.serviceFee,
        totalPrice: totalPayment,
        status: _status,
        createdAt: now,
        expiresAt: now.add(const Duration(minutes: 15)),
        studioName: widget.studioName,
        studioLocation: widget.studioLocation,
        studioImage: widget.studioImage,
        durationHours: _durationHours,
        guestsText: _guestsText,
      );
      final saved = await _firestoreService.createReservation(newReservation);
      if (!mounted) return false;
      setState(() {
        _reservationId = saved.reservationId;
        _isSaving = false;
      });
      return true;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to process booking. Please try again.'),
        ),
      );
      return false;
    }
  }

  // Popup buat ubah durasi atau jumlah tamu sebelum slot di-hold
  Future<void> _showEditDialog() async {
    int tempDuration = _durationHours;
    final guestsController = TextEditingController(text: _guestsText);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Booking'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Duration (hours)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButton<int>(
                value: tempDuration,
                isExpanded: true,
                items: [1, 2, 3, 4]
                    .map(
                      (h) => DropdownMenuItem(
                        value: h,
                        child: Text('$h ${h == 1 ? 'hour' : 'hours'}'),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => tempDuration = val);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: guestsController,
                decoration: const InputDecoration(
                  labelText: 'Guests',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            if (_reservationId != null)
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx, false);
                  _cancelBooking();
                },
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                ),
                child: const Text('Cancel Booking'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final hourlyRate = widget.rentalPrice ~/
          (widget.durationHours > 0 ? widget.durationHours : 2);
      setState(() {
        _durationHours = tempDuration;
        _endTime = _calculateEndTime(_startTime, _durationHours);
        _rentalPrice = hourlyRate * _durationHours;
        if (guestsController.text.trim().isNotEmpty) {
          _guestsText = guestsController.text.trim();
        }
      });
      if (_reservationId != null) {
        await _saveToFirestore();
      }
    }
    guestsController.dispose();
  }

  // Ubah status booking jadi CANCELLED di Firestore kalau user batalin
  Future<void> _cancelBooking() async {
    if (_reservationId == null) return;
    setState(() => _isSaving = true);
    try {
      await _firestoreService.updateReservation(_reservationId!, {
        'status': ReservationStatus.CANCELLED.name,
        'cancelledAt': DateTime.now().toIso8601String(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking cancelled.')),
      );
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to cancel booking. Please try again.'),
        ),
      );
    }
  }

  static const Color orange = Color(0xFFFF5E36);
  static const Color darkText = Color(0xFF16221F);
  static const Color greyText = Color(0xFF383D3B);
  static const Color tealGreen = Color(0xFF0B6B43);
  static const Color dividerColor = Color(0xFFF1EFEA);

  String _formatRupiah(int value) {
    String angka = value.toString();
    String hasil = '';
    for (int i = 0; i < angka.length; i++) {
      if (i > 0 && (angka.length - i) % 3 == 0) {
        hasil += '.';
      }
      hasil += angka[i];
    }
    return 'Rp$hasil';
  }

  @override
  Widget build(BuildContext context) {
    final totalPayment = _rentalPrice + widget.serviceFee;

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
            child: const Icon(
              Icons.chevron_left,
              color: darkText,
              size: 24,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'REVIEW BOOKING',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.3,
                color: greyText,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Booking summary',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: darkText,
                letterSpacing: -0.6,
              ),
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              header,
              const SizedBox(height: 22),
              _buildStudioCard(),
              const SizedBox(height: 14),
              _buildDetailsCard(),
              const SizedBox(height: 14),
              _buildAutoCheckCard(),
              const SizedBox(height: 14),
              _buildPaymentCard(totalPayment),
              const SizedBox(height: 14),
              _buildNoticeCard(),
              const SizedBox(height: 18),
              _buildHoldAndPayButton(context),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // Card 1: Studio Info
  Widget _buildStudioCard() {
    return _buildWhiteCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              widget.studioImage,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 72,
                height: 72,
                color: const Color(0xFFE8E6DF),
                child: const Icon(Icons.photo, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: tealGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'AVAILABLE',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: tealGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  widget.studioName,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.studioLocation,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: greyText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Card 2: Date, Time & Duration, Guests
  Widget _buildDetailsCard() {
    return _buildWhiteCard(
      child: Column(
        children: [
          _buildDetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'DATE',
            value: _dateText,
          ),
          const Divider(
            height: 1,
            thickness: 0.7,
            color: dividerColor,
            indent: 58,
          ),
          _buildDetailRow(
            icon: Icons.access_time_outlined,
            label: 'TIME & DURATION',
            value:
                '$_startTime–$_endTime · $_durationHours ${_durationHours == 1 ? 'hour' : 'hours'}',
            trailing: _reservationId == null
                ? TextButton(
                    onPressed: _isSaving ? null : _showEditDialog,
                    style: TextButton.styleFrom(
                      foregroundColor: orange,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
          ),
          const Divider(
            height: 1,
            thickness: 0.7,
            color: dividerColor,
            indent: 58,
          ),
          _buildDetailRow(
            icon: Icons.people_outline,
            label: 'GUESTS',
            value: _guestsText,
          ),
        ],
      ),
    );
  }

  // Card 3: Automatic Availability Check
  Widget _buildAutoCheckCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F5EE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'AUTOMATIC AVAILABILITY CHECK',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: Color(0xFF0F4738),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CheckItem(text: 'Within operating hours'),
                    SizedBox(height: 9),
                    _CheckItem(text: 'No temporary payment hold'),
                  ],
                ),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CheckItem(text: 'No blocked schedule'),
                    SizedBox(height: 9),
                    _CheckItem(text: 'No confirmed reservation'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Card 4: Payment Breakdown
  Widget _buildPaymentCard(int totalPayment) {
    return _buildWhiteCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _buildPriceRow(
            label:
                'Studio rental · $_durationHours ${_durationHours == 1 ? 'hour' : 'hours'}',
            amount: _rentalPrice,
          ),
          const SizedBox(height: 10),
          _buildPriceRow(label: 'Service fee', amount: widget.serviceFee),
          const SizedBox(height: 13),
          const Divider(
            height: 1,
            thickness: 0.7,
            color: Color(0xFFEBE8E1),
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total payment',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: darkText,
                ),
              ),
              Text(
                _formatRupiah(totalPayment),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Notice Card: Hold slot notice
  Widget _buildNoticeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2D6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFDF99), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Icon(Icons.access_time, size: 16, color: Color(0xFF6B4800)),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Your slot will be temporarily held when you continue. It returns to availability if payment expires.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: Color(0xFF473000),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Hold slot & pay Button
  Widget _buildHoldAndPayButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isSaving
            ? null
            : () async {
                final ok = await _saveToFirestore();
                if (!ok || !context.mounted) return;
                final saved = await _firestoreService.getReservationById(
                  _reservationId!,
                );
                if (saved == null || !context.mounted) return;
                // Reservation lama sudah habis waktu / dibatalkan: harus booking ulang
                if (saved.status != ReservationStatus.PENDING ||
                    saved.isExpired()) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'This hold has expired or was cancelled. Please book again.',
                      ),
                    ),
                  );
                  return;
                }
                final cancelled = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PaymentPage(reservation: saved),
                  ),
                );
                // Dibatalkan dari halaman Payment: keluar dari Booking Summary
                if (cancelled == true && context.mounted) {
                  Navigator.pop(context);
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: orange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: _isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Text(
                    'Hold slot & pay',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
      ),
    );
  }

  // Helper Pembuat Kartu Putih Bersih
  Widget _buildWhiteCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  // Helper Baris Detail (Tanggal, Jam, Tamu)
  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    required String value,
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F1EC),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: const Color(0xFF262A28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: greyText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  // Helper Baris Rincian Harga
  Widget _buildPriceRow({required String label, required int amount}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF16221F),
          ),
        ),
        Text(
          _formatRupiah(amount),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: darkText,
          ),
        ),
      ],
    );
  }
}

class _CheckItem extends StatelessWidget {
  final String text;

  const _CheckItem({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check, size: 14, color: Color(0xFF096841)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF0F3E32),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
