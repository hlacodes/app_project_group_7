/// A pricing plan (editable by the admin).
class PlanModel {
  PlanModel({
    required this.name,
    required this.price,
    this.per = '',
    List<String>? features,
    this.popular = false,
  })  : features = features ?? [],
        uid = _next++;

  static int _next = 0;

  /// Stable id used as a widget key in the editor.
  final int uid;
  String name;
  String price;
  String per;
  List<String> features;
  bool popular;

  Map<String, dynamic> toJson() =>
      {'n': name, 'p': price, 'per': per, 'f': features, 'hl': popular};

  factory PlanModel.fromJson(Map<String, dynamic> j) => PlanModel(
        name: (j['n'] as String?) ?? '',
        price: (j['p'] as String?) ?? '',
        per: (j['per'] as String?) ?? '',
        features: ((j['f'] as List?) ?? []).map((e) => e.toString()).toList(),
        popular: (j['hl'] as bool?) ?? false,
      );
}
