class AlertModel {
  const AlertModel({
    required this.id,
    required this.to,
    required this.car,
    required this.kind,
    required this.text,
    required this.ts,
    this.loc = '',
    this.imageBase64,
    this.read = false,
    this.reply = '',
    this.ver = false,
    this.eta,
    this.rep1 = false,
    this.fwd = false,
    this.fwdTo,
    this.fwdOf,
    this.reporter = '',
  });

  /// Same id as the report that created it.
  final int id;

  /// Owner email.
  final String to;
  final String car;
  final String kind;
  final String text;
  final String loc;
  final String? imageBase64;
  final bool read;
  final String reply;

  /// Reporter is a verified student.
  final bool ver;
  final int ts;

  /// Owner is in class until this time ("HH:mm"), when class mode was on.
  final String? eta;

  /// The reminder was already repeated to the owner.
  final bool rep1;

  /// This alert is a copy forwarded to a backup contact.
  final bool fwd;

  /// Backup contact the alert was forwarded to (set on the original).
  final String? fwdTo;

  /// Id of the original alert (set on the forwarded copy).
  final int? fwdOf;

  /// Reporter's email (kept so the reporter can follow the status of their report).
  final String reporter;

  bool get hasReply => reply.isNotEmpty;

  AlertModel copyWith({bool? read, String? reply, bool? rep1, String? fwdTo, String? eta}) =>
      AlertModel(
        id: id,
        to: to,
        car: car,
        kind: kind,
        text: text,
        ts: ts,
        loc: loc,
        imageBase64: imageBase64,
        read: read ?? this.read,
        reply: reply ?? this.reply,
        ver: ver,
        eta: eta ?? this.eta,
        rep1: rep1 ?? this.rep1,
        fwd: fwd,
        fwdTo: fwdTo ?? this.fwdTo,
        fwdOf: fwdOf,
        reporter: reporter,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'to': to,
        'car': car,
        'kind': kind,
        'text': text,
        'loc': loc,
        'img': imageBase64,
        'read': read,
        'reply': reply,
        'ver': ver,
        'ts': ts,
        'eta': eta,
        'rep1': rep1,
        'fwd': fwd,
        'fwdTo': fwdTo,
        'fwdOf': fwdOf,
        'reporter': reporter,
      };

  factory AlertModel.fromJson(Map<String, dynamic> j) => AlertModel(
        id: j['id'] as int,
        to: j['to'] as String,
        car: j['car'] as String,
        kind: j['kind'] as String,
        text: (j['text'] as String?) ?? '',
        loc: (j['loc'] as String?) ?? '',
        imageBase64: j['img'] as String?,
        read: (j['read'] as bool?) ?? false,
        reply: (j['reply'] as String?) ?? '',
        ver: (j['ver'] as bool?) ?? false,
        ts: (j['ts'] as int?) ?? 0,
        eta: j['eta'] as String?,
        rep1: (j['rep1'] as bool?) ?? false,
        fwd: (j['fwd'] as bool?) ?? false,
        fwdTo: j['fwdTo'] as String?,
        fwdOf: j['fwdOf'] as int?,
        reporter: (j['reporter'] as String?) ?? '',
      );

  /// Field names used by the Firestore `alerts` collection.
  Map<String, dynamic> toRow() => {
        'id': id,
        'to_email': to,
        'reporter_email': reporter,
        'car': car,
        'kind': kind,
        'text': text,
        'loc': loc,
        'img': imageBase64,
        'read': read,
        'reply': reply,
        'ver': ver,
        'ts': ts,
        'eta': eta,
        'rep1': rep1,
        'fwd': fwd,
        'fwd_to': fwdTo,
        'fwd_of': fwdOf,
      };

  factory AlertModel.fromRow(Map<String, dynamic> j) => AlertModel(
        id: (j['id'] as num).toInt(),
        to: j['to_email'] as String,
        reporter: (j['reporter_email'] as String?) ?? '',
        car: j['car'] as String,
        kind: j['kind'] as String,
        text: (j['text'] as String?) ?? '',
        loc: (j['loc'] as String?) ?? '',
        imageBase64: j['img'] as String?,
        read: (j['read'] as bool?) ?? false,
        reply: (j['reply'] as String?) ?? '',
        ver: (j['ver'] as bool?) ?? false,
        ts: (j['ts'] as num?)?.toInt() ?? 0,
        eta: j['eta'] as String?,
        rep1: (j['rep1'] as bool?) ?? false,
        fwd: (j['fwd'] as bool?) ?? false,
        fwdTo: j['fwd_to'] as String?,
        fwdOf: (j['fwd_of'] as num?)?.toInt(),
      );
}
