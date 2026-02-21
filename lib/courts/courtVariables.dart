class Court {
  final String id;
  String name;
  String status;
  final double rate;
  final String? imageUrl;

  Court({
    required this.id,
    required this.name,
    required this.status,
    required this.rate,
    this.imageUrl,
  });

  factory Court.fromJson(Map<String, dynamic> json) {
    return Court(
      id: json['id'] as String,
      name: json['name'] ?? 'Unnamed Court',
      status: json['status'] ?? 'available',
      rate: (json['rate'] as num?)?.toDouble() ?? 0,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'status': status,
        'rate': rate,
        'imageUrl': imageUrl,
      };
}

class Area {
  final String id;
  String name;
  double latitude;
  double longitude;
  String openingTime;
  String closingTime;
  String? areaImageUrl;
  String status;
  final List<Court> courts;
  final List<String> address;

  Area(
      {required this.id,
      required this.name,
      required this.latitude,
      required this.longitude,
      required this.openingTime,
      required this.closingTime,
      required this.areaImageUrl,
      required this.status,
      required this.courts,
      required this.address});
factory Area.fromJson(Map<String, dynamic> json) {
  return Area(
    id: json['id'] as String,
    name: json['name'] as String,

    // ── Safe parsing: works for both String "14.567" and double 14.567 ──
    latitude: double.tryParse(json['latitude']?.toString() ?? '0') ?? 0.0,
    longitude: double.tryParse(json['longitude']?.toString() ?? '0') ?? 0.0,

    openingTime: json['openingTime'] ?? '00:00',
    closingTime: json['closingTime'] ?? '23:59',
    areaImageUrl: json['areaImageUrl'] as String?,
    status: json['status'] ?? 'inactive',
    address: json['address'] != null 
        ? List<String>.from(json['address']) 
        : [],
    courts: (json['courts'] as List<dynamic>? ?? [])
        .map((e) => Court.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
}

class TempCourt {
  final String name;
  final double rate;
  final String imageUrl;
  TempCourt({required this.name, required this.rate, required this.imageUrl});
}
