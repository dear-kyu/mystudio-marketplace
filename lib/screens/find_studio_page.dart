
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/studio.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import 'search_result_page.dart';

class FindStudioPage extends StatefulWidget {
  const FindStudioPage({super.key});

  @override
  State<FindStudioPage> createState() => _FindStudioPageState();
}

class _FindStudioPageState extends State<FindStudioPage> {
  int people = 4;
  int selectedCooling = 0;
  int durationHours = 2;
  String selectedLocation = 'Any';
  String selectedCategory = 'Any';

  RangeValues budget = const RangeValues(50000, 200000);
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = const TimeOfDay(hour: 11, minute: 0);

  final FirestoreService _firestoreService = FirestoreService();
  final LocalDbService _localDb = LocalDbService.instance;
  List<Map<String, dynamic>> _recentSearches = [];
  int? _matchingCount;
  int _countRequestId = 0;

  final TextEditingController numberController = TextEditingController();

  final Color orange = const Color(0xFFFF6B4A);
  final Color border = const Color(0xFFE0DCD5);

  @override
  void initState() {
    super.initState();
    _loadRecentSearches();
    _refreshMatchCount();
  }

  Future<void> _loadRecentSearches() async {
    try {
      final list = await _localDb.getSearchHistory();
      if (!mounted) return;
      setState(() {
        _recentSearches = list;
      });
    } catch (_) {}
  }

  void _applyRecentSearch(Map<String, dynamic> item) {
    final loc = item['location'] as String? ?? 'Any';
    final cat = item['category'] as String? ?? 'Any';
    final cooling = item['cooling'] as String? ?? 'Air conditioning';
    setState(() {
      selectedLocation =
          const ['Any', 'Kemang', 'Cilandak', 'Menteng'].contains(loc)
              ? loc
              : 'Any';
      selectedCategory =
          const ['Any', 'Natural light', 'Color backdrop', 'Full equipment']
                  .contains(cat)
              ? cat
              : 'Any';
      people = (item['people'] as num?)?.toInt() ?? 4;
      durationHours = (item['durationHours'] as num?)?.toInt() ?? 2;
      selectedCooling = cooling == 'Air conditioning'
          ? 0
          : (cooling == 'Fan' ? 1 : 2);
      final minB = ((item['minBudget'] as num?)?.toDouble() ?? 50000)
          .clamp(0.0, 500000.0);
      final maxB = ((item['maxBudget'] as num?)?.toDouble() ?? 200000)
          .clamp(minB, 500000.0);
      budget = RangeValues(minB, maxB);
    });
    _refreshMatchCount();
  }

  Future<void> _refreshMatchCount() async {
    final requestId = ++_countRequestId;
    try {
      final filter = StudioFilter(
        city: selectedLocation == 'Any' ? '' : selectedLocation,
        cooling: coolingText(),
        category: selectedCategory == 'Any' ? null : selectedCategory,
        minCapacity: people,
        date: selectedDate,
        startTime: formatTime(selectedTime),
        duration: durationHours,
        minBudget: budget.start.round(),
        maxBudget: budget.end.round(),
      );
      final studios = await _firestoreService.getStudios(filter: filter);
      if (!mounted || requestId != _countRequestId) return;
      setState(() {
        _matchingCount = studios.length;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    numberController.dispose();
    super.dispose();
  }

  String rupiah(double value) {
    String angka = value.round().toString();
    String hasil = '';

    for (int i = 0; i < angka.length; i++) {
      if (i > 0 && (angka.length - i) % 3 == 0) {
        hasil += '.';
      }
      hasil += angka[i];
    }

    return 'Rp$hasil';
  }

  String formatDate(DateTime date) {
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    return '${date.day} ${bulan[date.month - 1]}';
  }

  String formatTime(TimeOfDay time) {
    String jam = time.hour.toString().padLeft(2, '0');
    String menit = time.minute.toString().padLeft(2, '0');
    return '$jam:$menit';
  }

  String coolingText() {
    if (selectedCooling == 0) {
      return 'Air conditioning';
    } else if (selectedCooling == 1) {
      return 'Fan';
    } else {
      return 'Any';
    }
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? hasil = await showDatePicker(
      context: context,
      initialDate: selectedDate.isBefore(today) ? today : selectedDate,
      firstDate: today,
      lastDate: DateTime(2030),
    );

    if (hasil != null) {
      setState(() {
        selectedDate = hasil;
      });
      _refreshMatchCount();
    }
  }

  Future<void> pickTime() async {
    TimeOfDay? hasil = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );

    if (hasil != null) {
      setState(() {
        selectedTime = hasil;
      });
      _refreshMatchCount();
    }
  }

  void editNumber(bool isPeople) {
    if (isPeople) {
      numberController.text = people.toString();
    } else {
      numberController.text = durationHours.toString();
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isPeople ? 'Number of people' : 'Duration (hours)'),
          content: TextField(
            controller: numberController,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: const InputDecoration(
              labelText: 'Masukkan angka',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () {
                int angka = int.tryParse(numberController.text) ?? 0;

                if (angka >= 1) {
                  setState(() {
                    if (isPeople) {
                      people = angka;
                    } else {
                      durationHours = angka;
                    }
                  });
                  _refreshMatchCount();
                }

                Navigator.pop(dialogContext);
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Widget label(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          letterSpacing: 1,
          color: Colors.black54,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget card(Widget child) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: child,
    );
  }

  Widget numberButton(IconData icon, VoidCallback action) {
    return GestureDetector(
      onTap: action,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFF0EDE8),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18),
      ),
    );
  }

  Widget numberControl(int value, bool isPeople) {
    String text = value.toString();

    if (isPeople) {
      text = '$value people';
    } else if (value == 1) {
      text = '1 hour';
    } else {
      text = '$value hours';
    }

    return card(
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          numberButton(Icons.remove, () {
            setState(() {
              if (isPeople && people > 1) {
                people--;
              } else if (!isPeople && durationHours > 1) {
                durationHours--;
              }
            });
            _refreshMatchCount();
          }),
          GestureDetector(
            onTap: () => editNumber(isPeople),
            child: Row(
              children: [
                Text(
                  text,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.edit, size: 14),
              ],
            ),
          ),
          numberButton(Icons.add, () {
            setState(() {
              if (isPeople) {
                people++;
              } else {
                durationHours++;
              }
            });
            _refreshMatchCount();
          }),
        ],
      ),
    );
  }

  Widget coolingButton(String text, int value) {
    bool selected = selectedCooling == value;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedCooling = value;
          });
          _refreshMatchCount();
        },
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? Colors.black : border,
            ),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: selected ? Colors.white : Colors.black,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget budgetBox(String labelText, double value) {
    return Expanded(
      child: card(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              labelText,
              style: const TextStyle(
                fontSize: 10,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              rupiah(value),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F4EF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: border),
                      ),
                      child: const Icon(Icons.chevron_left),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'STUDIO MATCH',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1,
                          color: Colors.black54,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Find me a studio',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              if (_recentSearches.isNotEmpty) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'RECENT SEARCHES (LOCAL)',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        color: Colors.black54,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    GestureDetector(
                      onTap: () async {
                        await _localDb.clearSearchHistory();
                        _loadRecentSearches();
                      },
                      child: Text(
                        'Clear',
                        style: TextStyle(
                          fontSize: 11,
                          color: orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _recentSearches.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final item = _recentSearches[index];
                      final loc = (item['location'] as String? ?? 'Any');
                      final cat = (item['category'] as String? ?? 'Any');
                      final p = (item['people'] as num?)?.toInt() ?? 4;
                      final d = (item['durationHours'] as num?)?.toInt() ?? 2;
                      final locLabel = loc == 'Any' ? 'All' : loc;
                      final catLabel = cat == 'Any' ? 'All' : cat;
                      return ActionChip(
                        backgroundColor: Colors.white,
                        side: BorderSide(color: border),
                        label: Text(
                          '$locLabel · $catLabel · $p ppl · ${d}h',
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: () => _applyRecentSearch(item),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 12),

              const Text(
                'Tell us what you need and we\'ll show only studios that fit your session.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),

              label('LOCATION'),
              card(
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: orange.withAlpha(38),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.location_on_outlined, color: orange),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Area or city', style: TextStyle(fontSize: 10, color: Colors.black54)),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedLocation,
                              isDense: true,
                              isExpanded: true,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                fontSize: 14,
                              ),
                              items: const [
                                'Any',
                                'Kemang',
                                'Cilandak',
                                'Menteng',
                              ].map((loc) => DropdownMenuItem(
                                    value: loc,
                                    child: Text(loc == 'Any' ? 'All locations' : loc),
                                  )).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => selectedLocation = val);
                                  _refreshMatchCount();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              label('CATEGORY'),
              card(
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: orange.withAlpha(38),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.category_outlined, color: orange),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Studio type', style: TextStyle(fontSize: 10, color: Colors.black54)),
                          DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedCategory,
                              isDense: true,
                              isExpanded: true,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                fontSize: 14,
                              ),
                              items: const [
                                'Any',
                                'Natural light',
                                'Color backdrop',
                                'Full equipment',
                              ].map((cat) => DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat == 'Any' ? 'All categories' : cat),
                                  )).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => selectedCategory = val);
                                  _refreshMatchCount();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Row(
                children: [
                  Expanded(child: label('DATE')),
                  const SizedBox(width: 12),
                  Expanded(child: label('START TIME')),
                ],
              ),

              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: pickDate,
                      child: card(
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Session date', style: TextStyle(fontSize: 10, color: Colors.black54)),
                                Text(formatDate(selectedDate), style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const Icon(Icons.calendar_today_outlined, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: pickTime,
                      child: card(
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Preferred time', style: TextStyle(fontSize: 10, color: Colors.black54)),
                                Text(formatTime(selectedTime), style: const TextStyle(fontWeight: FontWeight.bold)),
                              ],
                            ),
                            const Icon(Icons.access_time, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              label('NUMBER OF PEOPLE'),
              numberControl(people, true),

              label('COOLING TYPE'),
              Row(
                children: [
                  coolingButton('Air conditioning', 0),
                  coolingButton('Fan', 1),
                  coolingButton('Any', 2),
                ],
              ),

              label('DURATION'),
              numberControl(durationHours, false),

              label('BUDGET'),
              Row(
                children: [
                  budgetBox('Minimum', budget.start),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('-'),
                  ),
                  budgetBox('Maximum', budget.end),
                ],
              ),

              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: orange,
                  inactiveTrackColor: border,
                  thumbColor: orange,
                  overlayColor: orange.withAlpha(38),
                ),
                child: RangeSlider(
                  values: budget,
                  min: 0,
                  max: 500000,
                  divisions: 50,
                  onChanged: (newValues) {
                    setState(() {
                      budget = newValues;
                    });
                  },
                  onChangeEnd: (_) => _refreshMatchCount(),
                ),
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F4EA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check, color: Colors.green, size: 20),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _matchingCount == null
                              ? 'Checking matching studios...'
                              : '$_matchingCount ${_matchingCount == 1 ? 'studio' : 'studios'} match',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        const Text(
                          'Available for your selected date and time',
                          style: TextStyle(fontSize: 10, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await _localDb.saveSearchHistory(
                        location: selectedLocation,
                        category: selectedCategory,
                        people: people,
                        cooling: coolingText(),
                        durationHours: durationHours,
                        minBudget: budget.start.round(),
                        maxBudget: budget.end.round(),
                      );
                    } catch (_) {}
                    if (!context.mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SearchResultPage(
                          location: selectedLocation == 'Any' ? '' : selectedLocation,
                          date: formatDate(selectedDate),
                          time: '${formatTime(selectedTime)} - $durationHours hr',
                          people: '$people people',
                          cooling: coolingText(),
                          category: selectedCategory == 'Any' ? null : selectedCategory,
                          selectedDate: selectedDate,
                          startTime: formatTime(selectedTime),
                          durationHours: durationHours,
                          minBudget: budget.start.round(),
                          maxBudget: budget.end.round(),
                        ),
                      ),
                    ).then((_) => _loadRecentSearches());
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _matchingCount == null
                            ? 'Show studios'
                            : 'Show $_matchingCount ${_matchingCount == 1 ? 'studio' : 'studios'}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
