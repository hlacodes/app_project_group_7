class CarReportModel {
  const CarReportModel({
    required this.id,
    required this.car,
    required this.kind,
    required this.text,
    required this.user,
    this.loc = '',
    this.status = 'open',
    this.imageBase64,
  });

  final int id;
  final String car;
  final String kind;
  final String text;
  final String loc;

  /// Email of the reporter.
  final String user;

  /// open | resolved | blocked
  final String status;
  final String? imageBase64;

  CarReportModel copyWith({String? status}) => CarReportModel(
        id: id,
        car: car,
        kind: kind,
        text: text,
        user: user,
        loc: loc,
        status: status ?? this.status,
        imageBase64: imageBase64,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'car': car,
        'kind': kind,
        'text': text,
        'loc': loc,
        'user': user,
        'status': status,
        'img': imageBase64,
      };

  factory CarReportModel.fromJson(Map<String, dynamic> j) => CarReportModel(
        id: j['id'] as int,
        car: j['car'] as String,
        kind: j['kind'] as String,
        text: (j['text'] as String?) ?? '',
        loc: (j['loc'] as String?) ?? '',
        user: j['user'] as String,
        status: (j['status'] as String?) ?? 'open',
        imageBase64: j['img'] as String?,
      );
}

/// A car registered by its owner (plate -> QR code + saved parking spot).
class CarModel {
  const CarModel({
    required this.owner,
    required this.name,
    required this.code,
    this.parkedLat,
    this.parkedLon,
    this.parkedAt,
  });

  final String owner;
  final String name;
  final String code;
  final double? parkedLat;
  final double? parkedLon;
  final int? parkedAt;

  bool get hasSpot => parkedLat != null && parkedLon != null;

  CarModel copyWith({
    String? owner,
    String? name,
    String? code,
    double? parkedLat,
    double? parkedLon,
    int? parkedAt,
  }) =>
      CarModel(
        owner: owner ?? this.owner,
        name: name ?? this.name,
        code: code ?? this.code,
        parkedLat: parkedLat ?? this.parkedLat,
        parkedLon: parkedLon ?? this.parkedLon,
        parkedAt: parkedAt ?? this.parkedAt,
      );

  Map<String, dynamic> toJson() => {
        'owner': owner,
        'name': name,
        'code': code,
        if (parkedLat != null) 'parked_lat': parkedLat,
        if (parkedLon != null) 'parked_lon': parkedLon,
        if (parkedAt != null) 'parked_at': parkedAt,
      };

  factory CarModel.fromJson(Map<String, dynamic> j) => CarModel(
        owner: j['owner'] as String,
        name: j['name'] as String,
        code: j['code'] as String,
        parkedLat: (j['parked_lat'] as num?)?.toDouble(),
        parkedLon: (j['parked_lon'] as num?)?.toDouble(),
        parkedAt: (j['parked_at'] as num?)?.toInt(),
      );
}
