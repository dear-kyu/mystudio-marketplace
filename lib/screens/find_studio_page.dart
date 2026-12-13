
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  RangeValues budget = const RangeValues(50000, 200000);
  DateTime selectedDate = DateTime(2026, 5, 23);
  TimeOfDay selectedTime = const TimeOfDay(hour: 11, minute: 0);

  final TextEditingController numberController = TextEditingController();

  final Color orange = const Color(0xFFFF6B4A);
  final Color border = const Color(0xFFE0DCD5);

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
    DateTime? hasil = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );

    if (hasil != null) {
      setState(() {
        selectedDate = hasil;
      });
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
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Area or city', style: TextStyle(fontSize: 10, color: Colors.black54)),
                          Text('Kemang, Jakarta', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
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
                ),
              ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F4EA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check, color: Colors.green, size: 20),
                    SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '12 studios match',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        Text(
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
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SearchResultPage(
                          location: 'Kemang',
                          date: formatDate(selectedDate),
                          time: '${formatTime(selectedTime)} - $durationHours hr',
                          people: '$people people',
                          cooling: coolingText(),
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Show 12 studios',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.chevron_right),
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
