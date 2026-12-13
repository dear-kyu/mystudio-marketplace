// ignore_for_file: constant_identifier_names
enum StudioStatus { ACTIVE, INACTIVE }

class StudioFilter {
  final String? cooling;
  final String? city;
  final String? category;
  final int? minCapacity;
  final DateTime? date;
  final String? startTime;
  final int? duration;
  final int? minBudget;
  final int? maxBudget;

  const StudioFilter({
    this.cooling,
    this.city,
    this.category,
    this.minCapacity,
    this.date,
    this.startTime,
    this.duration,
    this.minBudget,
    this.maxBudget,
  });
}

class Studio {
  final int id;
  final String studioId;
  final String locationId;
  final String name;
  final String location;
  final String people;
  final int capacity;
  final String price;
  final int basePricePer2Hours;
  final String duration;
  final String category;
  final String cooling;
  final String availableTime;
  final String matchPercentage;
  final String hostName;
  final String hostInitials;
  final String description;
  final List<String> facilities;
  final String imageUrl;
  final String openTime;
  final String closeTime;
  final StudioStatus status;

  const Studio({
    required this.id,
    this.studioId = '',
    this.locationId = 'loc_1',
    required this.name,
    required this.location,
    required this.people,
    this.capacity = 8,
    required this.price,
    this.basePricePer2Hours = 90000,
    required this.duration,
    required this.category,
    this.cooling = 'AC',
    this.availableTime = 'Available at 11:00',
    this.matchPercentage = '98% MATCH',
    this.hostName = 'Nadia Studio',
    this.hostInitials = 'NS',
    this.description =
        'A sunlit creative studio with high ceilings, movable backdrops, and everything you need for your next shoot.',
    this.facilities = const [
      'Wi-Fi',
      '3 Backdrops',
      'Lighting',
      'Changing room',
    ],
    required this.imageUrl,
    this.openTime = '09:00',
    this.closeTime = '15:00',
    this.status = StudioStatus.ACTIVE,
  });

  // Sesuai method calculatePrice(duration: int): decimal di Class Diagram
  int calculatePrice(int durationHours) {
    final hourlyRate = basePricePer2Hours ~/ 2;
    return hourlyRate * durationHours;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studioId': studioId.isNotEmpty ? studioId : 'studio_$id',
      'locationId': locationId,
      'studioName': name,
      'location': location,
      'people': people,
      'capacity': capacity,
      'price': price,
      'basePricePer2Hours': basePricePer2Hours,
      'duration': duration,
      'category': category,
      'cooling': cooling,
      'availableTime': availableTime,
      'matchPercentage': matchPercentage,
      'hostName': hostName,
      'hostInitials': hostInitials,
      'description': description,
      'facilities': facilities,
      'imageUrl': imageUrl,
      'openTime': openTime,
      'closeTime': closeTime,
      'status': status.name,
    };
  }

  factory Studio.fromMap(Map<String, dynamic> map, {String? docId}) {
    final numericId = (map['id'] as num?)?.toInt() ?? 1;
    return Studio(
      id: numericId,
      studioId: docId ?? (map['studioId'] as String? ?? 'studio_$numericId'),
      locationId: map['locationId'] as String? ?? 'loc_1',
      name: map['studioName'] as String? ?? map['name'] as String? ?? 'Studio',
      location: map['location'] as String? ?? 'Jakarta',
      people: map['people'] as String? ?? '${map['capacity'] ?? 8} people',
      capacity: (map['capacity'] as num?)?.toInt() ?? 8,
      price: map['price'] as String? ?? 'Rp90k',
      basePricePer2Hours:
          (map['basePricePer2Hours'] as num?)?.toInt() ?? 90000,
      duration: map['duration'] as String? ?? ' / 2 hr',
      category: map['category'] as String? ?? 'Natural light',
      cooling: map['cooling'] as String? ?? 'AC',
      availableTime: map['availableTime'] as String? ?? 'Available at 11:00',
      matchPercentage: map['matchPercentage'] as String? ?? '98% MATCH',
      hostName: map['hostName'] as String? ?? 'Nadia Studio',
      hostInitials: map['hostInitials'] as String? ?? 'NS',
      description: map['description'] as String? ?? '',
      facilities: List<String>.from(map['facilities'] ?? const []),
      imageUrl: map['imageUrl'] as String? ?? '',
      openTime: map['openTime'] as String? ?? '09:00',
      closeTime: map['closeTime'] as String? ?? '15:00',
      status: (map['status'] == 'INACTIVE')
          ? StudioStatus.INACTIVE
          : StudioStatus.ACTIVE,
    );
  }
}

// Data Dummy Studio MyStudio (juga dipakai sebagai seed awal Firestore)
final List<Studio> dummyStudios = [
  const Studio(
    id: 1,
    studioId: 'studio_1',
    locationId: 'loc_kemang',
    name: 'Atelier Kecil',
    location: 'Kemang, Jakarta',
    people: '8 people',
    capacity: 8,
    price: 'Rp90k',
    basePricePer2Hours: 90000,
    duration: ' / 2 hr',
    category: 'Natural light',
    cooling: 'AC',
    availableTime: 'Available at 11:00',
    matchPercentage: '98% MATCH',
    hostName: 'Nadia Studio',
    hostInitials: 'NS',
    description:
        'A sunlit creative studio with high ceilings, movable backdrops, and everything you need for your next shoot.',
    facilities: ['Wi-Fi', '3 Backdrops', 'Lighting', 'Changing room'],
    imageUrl:
        'https://images.unsplash.com/photo-1586232702178-f044c5f4d4b7?auto=format&fit=crop&w=1000&q=85',
  ),
  const Studio(
    id: 2,
    studioId: 'studio_2',
    locationId: 'loc_cilandak',
    name: 'Sora Space',
    location: 'Cilandak, Jakarta',
    people: '12 people',
    capacity: 12,
    price: 'Rp120k',
    basePricePer2Hours: 120000,
    duration: ' / 2 hr',
    category: 'Color backdrop',
    cooling: 'AC',
    availableTime: 'Available at 11:00',
    matchPercentage: '91% MATCH',
    hostName: 'Sora Creative',
    hostInitials: 'SC',
    description:
        'Modern studio space equipped with colorful seamless backdrops and professional softbox lighting systems.',
    facilities: ['Wi-Fi', 'Cyclorama', 'Softbox', 'Changing room', 'AC'],
    imageUrl:
        'https://images.unsplash.com/photo-1647427854253-b92bb40c9330?auto=format&fit=crop&w=1000&q=85',
  ),
  const Studio(
    id: 3,
    studioId: 'studio_3',
    locationId: 'loc_menteng',
    name: 'Rumah Rona',
    location: 'Menteng, Jakarta',
    people: '10 people',
    capacity: 10,
    price: 'Rp150k',
    basePricePer2Hours: 150000,
    duration: ' / 2 hr',
    category: 'Full equipment',
    cooling: 'AC',
    availableTime: 'Available at 11:00',
    matchPercentage: '88% MATCH',
    hostName: 'Rona Art Space',
    hostInitials: 'RA',
    description:
        'Spacious vintage aesthetic studio with natural ambient lighting, sound system, and comfortable lounge area.',
    facilities: ['Wi-Fi', 'Pro Lighting', 'Sound System', 'Lounge', 'AC'],
    imageUrl:
        'https://images.unsplash.com/photo-1527011046414-4781f1f94f8c?auto=format&fit=crop&w=1000&q=85',
  ),
];
