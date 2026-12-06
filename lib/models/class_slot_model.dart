/// One weekly class session. [day] is 0 = Sunday ... 6 = Saturday.
class ClassSlot {
  const ClassSlot({required this.day, required this.start, required this.end});

  final int day;

  /// "HH:mm", 24h
  final String start;
  final String end;

  Map<String, dynamic> toJson() => {'d': day, 's': start, 'e': end};

  factory ClassSlot.fromJson(Map<String, dynamic> j) => ClassSlot(
        day: j['d'] as int,
        start: j['s'] as String,
        end: j['e'] as String,
      );
}

/// A user's "class mode" settings.
class ClassSchedule {
  ClassSchedule({this.on = false, List<ClassSlot>? list}) : list = list ?? [];

  bool on;
  List<ClassSlot> list;

  Map<String, dynamic> toJson() =>
      {'on': on, 'list': list.map((e) => e.toJson()).toList()};

  factory ClassSchedule.fromJson(Map<String, dynamic> j) => ClassSchedule(
        on: (j['on'] as bool?) ?? false,
        list: ((j['list'] as List?) ?? [])
            .map((e) => ClassSlot.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}
