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

/// A car registered by its owner (plate -> QR code).
class CarModel {
  const CarModel({required this.owner, required this.name, required this.code});

  final String owner;
  final String name;
  final String code;

  Map<String, dynamic> toJson() => {'owner': owner, 'name': name, 'code': code};

  factory CarModel.fromJson(Map<String, dynamic> j) => CarModel(
        owner: j['owner'] as String,
        name: j['name'] as String,
        code: j['code'] as String,
      );
}
