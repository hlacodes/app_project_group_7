import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/alert_model.dart';
import '../models/car_report_model.dart';
import '../models/class_slot_model.dart';
import '../models/user_model.dart';
import '../utils/app_constants.dart';
import '../utils/validators.dart';
import 'firebase_service.dart';
import 'qr_scanner_service.dart';

/// The app's data layer.
///
/// Everything is stored on the device (SharedPreferences). When Firebase is
/// configured (`flutterfire configure`), cars, alerts, replies and reports are
/// also stored in Cloud Firestore, so a sticker scanned on any phone reaches
/// the owner, and the owner's phone updates live.
class DataService extends ChangeNotifier {
  DataService(this._prefs, this.fb);

  final SharedPreferences _prefs;
  final FirebaseService fb;

  bool get enabled => fb.enabled;

  List<UserModel> _users = [];
  List<CarModel> _cars = [];
  List<CarReportModel> _reports = [];
  List<AlertModel> _alerts = [];
  Map<String, ClassSchedule> _cls = {};
  Map<String, String> _bk = {};
  Map<String, String> _myPlan = {};
  List<String> _recent = [];
  ({double lat, double lon, int t})? _spot;

  String domain = AppConstants.universityDomain;
  bool verifiedOnly = false;

  List<UserModel> get users => List.unmodifiable(_users);
  List<CarReportModel> get reports => List.unmodifiable(_reports);

  static String hash(String s) =>
      sha256.convert(utf8.encode('sp$s')).toString();

  // ------------------------------------------------------------------ init

  Future<void> init() async {
    _load();
    if (_users.isEmpty) {
      _users = [
        UserModel(
          email: AppConstants.demoEmail,
          name: 'Demo Student',
          role: 'student',
          passwordHash: hash(AppConstants.demoPassword),
        ),
        // A second ready-made account, so a report can be shown arriving at
        // another owner without registering during a demo.
        UserModel(
          email: AppConstants.demoOwnerEmail,
          name: 'Sara Ahmed',
          role: 'student',
          passwordHash: hash(AppConstants.demoPassword),
        ),
      ];
      _save();
    }
    if (!(_prefs.getBool('seeded') ?? false)) {
      // Each demo account owns one car, so both have a QR sticker ready.
      _cars = const [
        CarModel(owner: AppConstants.demoEmail, name: 'ABC 123', code: 'DEMO-001'),
        CarModel(owner: AppConstants.demoOwnerEmail, name: 'XYZ 789', code: 'DEMO-002'),
      ];
      _reports = const [
        CarReportModel(id: 1, car: 'DEMO-001', kind: 'Blocking me', text: 'Parked behind me at gate 3.', loc: 'Gate 3', user: AppConstants.demoOwnerEmail),
        CarReportModel(id: 2, car: 'CAR-1234', kind: 'Lights on', text: 'Lights are still on.', user: 'omar@uni.edu', status: 'resolved'),
        CarReportModel(id: 3, car: 'DEMO-001', kind: 'Other', text: 'Buy cheap followers now!!!', user: 'spam@uni.edu'),
      ];
      // Report 1 is waiting in the demo student's inbox as an unread alert.
      // rep1 is true so it is not repeated again on the first login.
      _alerts = [
        AlertModel(
          id: 1,
          to: AppConstants.demoEmail,
          car: 'DEMO-001',
          kind: 'Blocking me',
          text: 'Parked behind me at gate 3.',
          loc: 'Gate 3',
          ts: DateTime.now().millisecondsSinceEpoch - 3 * 60 * 1000,
          ver: true,
          rep1: true,
          reporter: AppConstants.demoOwnerEmail,
        ),
      ];
      _prefs.setBool('seeded', true);
      _save();
    }
  }

  List<T> _readList<T>(String key, T Function(Map<String, dynamic>) f) {
    try {
      final raw = _prefs.getString(key);
      if (raw == null) return [];
      return (jsonDecode(raw) as List)
          .map((e) => f(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  void _load() {
    _users = _readList('users', UserModel.fromJson);
    _cars = _readList('cars', CarModel.fromJson);
    _reports = _readList('reports', CarReportModel.fromJson);
    _alerts = _readList('alerts', AlertModel.fromJson);
    domain = _prefs.getString('domain') ?? AppConstants.universityDomain;
    verifiedOnly = _prefs.getBool('verifiedOnly') ?? false;
    _cls = {};
    _bk = {};
    _myPlan = {};
    _recent = [];
    _spot = null;
    try {
      final c = _prefs.getString('cls');
      if (c != null) {
        (jsonDecode(c) as Map).forEach((k, v) =>
            _cls[k as String] = ClassSchedule.fromJson(Map<String, dynamic>.from(v as Map)));
      }
      final b = _prefs.getString('bk');
      if (b != null) (jsonDecode(b) as Map).forEach((k, v) => _bk[k as String] = v.toString());
      final m = _prefs.getString('myplan');
      if (m != null) (jsonDecode(m) as Map).forEach((k, v) => _myPlan[k as String] = v.toString());
      final r = _prefs.getString('recent');
      if (r != null) _recent = (jsonDecode(r) as List).map((e) => e.toString()).toList();
      final sp = _prefs.getString('spot');
      if (sp != null) {
        final j = jsonDecode(sp) as Map;
        _spot = (lat: (j['lat'] as num).toDouble(), lon: (j['lon'] as num).toDouble(), t: j['t'] as int);
      }
    } catch (_) {}
  }

  void _save() {
    _prefs.setString('users', jsonEncode(_users.map((e) => e.toJson()).toList()));
    _prefs.setString('cars', jsonEncode(_cars.map((e) => e.toJson()).toList()));
    _prefs.setString('reports', jsonEncode(_reports.map((e) => e.toJson()).toList()));
    _prefs.setString('alerts', jsonEncode(_alerts.map((e) => e.toJson()).toList()));
    _prefs.setString('domain', domain);
    _prefs.setBool('verifiedOnly', verifiedOnly);
    _prefs.setString('cls', jsonEncode(_cls.map((k, v) => MapEntry(k, v.toJson()))));
    _prefs.setString('bk', jsonEncode(_bk));
    _prefs.setString('myplan', jsonEncode(_myPlan));
    _prefs.setString('recent', jsonEncode(_recent));
    final sp = _spot;
    if (sp == null) {
      _prefs.remove('spot');
    } else {
      _prefs.setString('spot', jsonEncode({'lat': sp.lat, 'lon': sp.lon, 't': sp.t}));
    }
  }

  void _commit() {
    _save();
    notifyListeners();
  }

  /// Runs a Firestore call in the background; failures are only logged.
  void _remote(Future<void> Function(FirebaseFirestore s) job) {
    if (!fb.enabled) return;
    job(fb.store).catchError((Object e) => debugPrint('Firestore: $e'));
  }

  Future<void> _mirror(String collection, String id, Map<String, dynamic> row) async {
    if (!fb.enabled) return;
    try {
      await fb.store.collection(collection).doc(id).set(row);
    } catch (e) {
      debugPrint('Firestore mirror to $collection failed: $e');
    }
  }

  // ----------------------------------------------------------------- users

  UserModel? userByEmail(String email) {
    for (final u in _users) {
      if (u.email == email) return u;
    }
    return null;
  }

  void addUser(UserModel u) {
    _users = [..._users, u];
    _commit();
  }

  void setVerified(String email, bool value) {
    _users = [for (final u in _users) u.email == email ? u.copyWith(verified: value) : u];
    _commit();
  }

  void setDomain(String value) {
    domain = value.trim().toLowerCase().isEmpty ? AppConstants.universityDomain : value.trim().toLowerCase();
    _commit();
  }

  void setVerifiedOnly(bool value) {
    verifiedOnly = value;
    _commit();
  }

  /// Removes the account and everything tied to it.
  void deleteUser(String email) {
    _users = _users.where((u) => u.email != email).toList();
    _cars = _cars.where((c) => c.owner != email).toList();
    _alerts = _alerts.where((a) => a.to != email).toList();
    _cls.remove(email);
    _bk.remove(email);
    _myPlan.remove(email);
    _commit();
  }

  // ------------------------------------------------------------------ cars

  List<CarModel> carsOf(String email) =>
      _cars.where((c) => c.owner == email).toList();

  CarModel? carByCode(String code) {
    for (final c in _cars) {
      if (c.code == code) return c;
    }
    return null;
  }

  /// Creates a car with a brand-new random code, so every car gets its own QR.
  /// With Firebase connected the car is saved online too (so any phone can reach the owner).
  Future<({CarModel? car, String? error})> createCar(String owner, String name,
      {bool replacing = false}) async {
    final plate = name.trim();
    if (!replacing &&
        carsOf(owner).any((c) => c.name.toLowerCase() == plate.toLowerCase())) {
      return (car: null, error: 'That plate is already registered');
    }
    for (var i = 0; i < 5; i++) {
      final code = QrScannerService.newCarCode();
      if (carByCode(code) != null) continue;
      if (fb.enabled) {
        try {
          await fb.store.collection('cars').doc(code).set({
            'owner_email': owner,
            'name': plate,
            'created': FieldValue.serverTimestamp(),
          });
        } on FirebaseException catch (e) {
          // Another car already uses this code: the rules refuse the overwrite. Try a new one.
          if (e.code == 'permission-denied') continue;
          return (car: null, error: 'Could not save the car online');
        } catch (_) {
          return (car: null, error: 'Could not reach the server');
        }
      }
      final car = CarModel(owner: owner, name: plate, code: code);
      _cars = [..._cars, car];
      _commit();
      return (car: car, error: null);
    }
    return (car: null, error: 'Could not create a unique code. Try again.');
  }

  Future<void> removeCar(String code) async {
    _cars = _cars.where((c) => c.code != code).toList();
    _commit();
    _remote((st) async {
      await st.collection('cars').doc(code).delete();
    });
  }

  /// Gives the car a new QR code. The old sticker stops working.
  Future<({CarModel? car, String? error})> regenerateCar(String code) async {
    final old = carByCode(code);
    if (old == null) return (car: null, error: 'This car no longer exists.');
    final r = await createCar(old.owner, old.name, replacing: true);
    if (r.car != null) await removeCar(code);
    return r;
  }

  // --------------------------------------------------------------- reports

  /// Validates and stores a report; if the car has a registered owner an
  /// alert is created for them.
  Future<({String? error, bool ownerNotified})> submitReport({
    required UserModel reporter,
    required String car,
    required String kind,
    required String text,
    required String loc,
    required String imageBase64,
  }) async {
    ({String? error, bool ownerNotified}) fail(String m) =>
        (error: m, ownerNotified: false);

    if (_reports.any((r) => r.user == reporter.email && r.status == 'blocked')) {
      return fail('Your account is blocked');
    }
    if (verifiedOnly && !reporter.isVerified(domain)) {
      return fail('Only verified students can report');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final recent = _reports
        .where((r) => r.user == reporter.email && now - r.id < 3600000)
        .length;
    if (recent >= AppConstants.maxReportsPerHour) {
      return fail('Too many reports. Try again later');
    }
    if (Validators.isSpam(text)) return fail('Blocked by the spam filter');

    final report = CarReportModel(
      id: now,
      car: car,
      kind: kind,
      text: text.isEmpty ? 'No description' : text,
      loc: loc,
      user: reporter.email,
      imageBase64: imageBase64,
    );

    var notified = false;
    if (fb.enabled) {
      // A Cloud Function looks up the owner, so the reporter never sees owner details.
      try {
        final res = await fb.call('submitAlert', {
          'id': now,
          'code': car,
          'kind': kind,
          'text': report.text,
          'loc': loc,
          'img': imageBase64,
          'ver': reporter.isVerified(domain),
        });
        notified = res['found'] == true;
      } catch (e) {
        debugPrint('submitAlert failed: $e');
        return fail('Could not send. Check your connection');
      }
      _mirror('reports', '${report.id}', {
        'id': report.id,
        'car': report.car,
        'kind': report.kind,
        'text': report.text,
        'loc': report.loc,
        'reporter_email': report.user,
        'status': report.status,
        'img': report.imageBase64,
      });
    } else {
      final owner = carByCode(car);
      if (owner != null) {
        _alerts = [
          AlertModel(
            id: now,
            to: owner.owner,
            reporter: reporter.email,
            car: car,
            kind: kind,
            text: report.text,
            loc: loc,
            imageBase64: imageBase64,
            ts: now,
            ver: reporter.isVerified(domain),
            eta: inClass(owner.owner),
          ),
          ..._alerts,
        ];
        notified = true;
      }
    }
    _reports = [report, ..._reports];
    _commit();
    return (error: null, ownerNotified: notified);
  }

  void resolveReport(int id) {
    _reports = [for (final r in _reports) r.id == id ? r.copyWith(status: 'resolved') : r];
    _commit();
  }

  /// Blocks the user: every report they made is marked blocked.
  void blockUser(String email) {
    _reports = [for (final r in _reports) r.user == email ? r.copyWith(status: 'blocked') : r];
    _commit();
  }

  List<CarReportModel> reportsBy(String email) =>
      _reports.where((r) => r.user == email).toList();

  int countStatus(String s) => _reports.where((r) => r.status == s).length;
  int get blockedUsers =>
      _reports.where((r) => r.status == 'blocked').map((r) => r.user).toSet().length;

  // ---------------------------------------------------------------- alerts

  List<AlertModel> alertsFor(String email) =>
      _alerts.where((a) => a.to == email).toList();

  AlertModel? alertById(int id) {
    for (final a in _alerts) {
      if (a.id == id) return a;
    }
    return null;
  }

  int unreadFor(String email) =>
      _alerts.where((a) => a.to == email && !a.read).length;

  void markAllRead(String email) {
    if (unreadFor(email) == 0) return;
    _alerts = [for (final a in _alerts) a.to == email ? a.copyWith(read: true) : a];
    _commit();
    _remote((st) async {
      final q = await st
          .collection('alerts')
          .where('to_email', isEqualTo: email)
          .where('read', isEqualTo: false)
          .get();
      for (final d in q.docs) {
        await d.reference.update({'read': true});
      }
    });
  }

  /// Reply from the owner. If the alert was forwarded to a backup contact and
  /// the backup replies, the original alert shows that reply too.
  void replyAlert(int id, String text) {
    final src = alertById(id);
    _alerts = [
      for (final a in _alerts)
        if (a.id == id)
          a.copyWith(reply: text, read: true)
        else if (src != null && src.fwd && src.fwdOf == a.id)
          a.copyWith(reply: 'Backup contact: $text')
        else
          a,
    ];
    _commit();
    _remote((st) async {
      await st.collection('alerts').doc('$id').update({'reply': text, 'read': true});
      final orig = src?.fwdOf;
      if (src != null && src.fwd && orig != null) {
        await st
            .collection('alerts')
            .doc('$orig')
            .update({'reply': 'Backup contact: $text'});
      }
    });
  }

  /// Repeats unanswered alerts after [escMinutes] and forwards them to the
  /// owner's backup contact after twice that. Returns alerts just repeated
  /// for [me] so the UI can buzz/toast.
  List<AlertModel> escalate(int escMinutes, String? me) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final list = [..._alerts];
    final added = <AlertModel>[];
    final repeated = <AlertModel>[];
    final updates = <(int, Map<String, dynamic>)>[];
    var changed = false;
    for (var i = 0; i < list.length; i++) {
      var a = list[i];
      if (a.ts == 0 || a.hasReply || a.fwd) continue;
      // Only the owner's own device escalates their alerts.
      if (me != null && a.to != me) continue;
      final m = (now - a.ts) / 60000;
      if (m >= escMinutes && !a.rep1) {
        a = a.copyWith(rep1: true, read: false);
        list[i] = a;
        changed = true;
        updates.add((a.id, {'rep1': true, 'read': false}));
        if (me != null && a.to == me) repeated.add(a);
      }
      if (m >= 2 * escMinutes && a.fwdTo == null) {
        final bk = _bk[a.to];
        if (bk != null && bk.isNotEmpty) {
          list[i] = a.copyWith(fwdTo: bk);
          updates.add((a.id, {'fwd_to': bk}));
          added.add(AlertModel(
            id: a.id + 1,
            to: bk,
            reporter: a.reporter,
            car: a.car,
            kind: a.kind,
            text: a.text,
            loc: a.loc,
            imageBase64: a.imageBase64,
            ts: now,
            ver: a.ver,
            fwd: true,
            fwdOf: a.id,
          ));
          changed = true;
        }
      }
    }
    if (changed) {
      _alerts = [...added, ...list];
      _commit();
      _remote((st) async {
        for (final u in updates) {
          await st.collection('alerts').doc('${u.$1}').update(u.$2);
        }
        for (final f in added) {
          await st.collection('alerts').doc('${f.id}').set(f.toRow());
        }
      });
    }
    return repeated;
  }

  // ------------------------------------------------------ live sync (Firestore)

  StreamSubscription<dynamic>? _subCars, _subTo, _subFrom;
  String? _syncEmail;
  List<AlertModel> _remoteTo = [];
  List<AlertModel> _remoteFrom = [];

  List<AlertModel> _parse(QuerySnapshot<Map<String, dynamic>> q) => [
        for (final d in q.docs) AlertModel.fromRow(d.data()),
      ];

  void _mergeRemote(String email) {
    final byId = <int, AlertModel>{
      for (final a in [..._remoteFrom, ..._remoteTo]) a.id: a,
    };
    final mine = byId.values.toList()..sort((a, b) => b.ts.compareTo(a.ts));
    final rest = _alerts
        .where((a) => !byId.containsKey(a.id) && a.to != email && a.reporter != email);
    _alerts = [...mine, ...rest];
    _commit();
  }

  /// Starts listening to my cars and alerts in Firestore (once per login) and,
  /// when the owner is in class, tags new alerts so reporters see it.
  /// Does nothing in local mode.
  Future<void> syncRemote(String email) async {
    if (!fb.enabled) return;
    if (_syncEmail != email) {
      stopSync();
      _syncEmail = email;
      final st = fb.store;
      void onErr(Object e) => debugPrint('Firestore sync: $e');
      _subCars = st
          .collection('cars')
          .where('owner_email', isEqualTo: email)
          .snapshots()
          .listen((q) {
        final mine = [
          for (final d in q.docs)
            CarModel(owner: email, name: (d.data()['name'] as String?) ?? '', code: d.id),
        ];
        _cars = [..._cars.where((x) => x.owner != email), ...mine];
        _commit();
      }, onError: onErr);
      _subTo = st
          .collection('alerts')
          .where('to_email', isEqualTo: email)
          .snapshots()
          .listen((q) {
        _remoteTo = _parse(q);
        _mergeRemote(email);
      }, onError: onErr);
      _subFrom = st
          .collection('alerts')
          .where('reporter_email', isEqualTo: email)
          .snapshots()
          .listen((q) {
        _remoteFrom = _parse(q);
        _mergeRemote(email);
      }, onError: onErr);
    }
    final eta = inClass(email);
    if (eta != null) {
      for (final a in _alerts) {
        if (a.to == email && a.eta == null && !a.hasReply) {
          _remote((st) async {
            await st.collection('alerts').doc('${a.id}').update({'eta': eta});
          });
        }
      }
    }
  }

  void stopSync() {
    _subCars?.cancel();
    _subTo?.cancel();
    _subFrom?.cancel();
    _subCars = _subTo = _subFrom = null;
    _syncEmail = null;
    _remoteTo = [];
    _remoteFrom = [];
  }

  // ---------------------------------------------------- class schedule etc.

  ClassSchedule classOf(String email) => _cls[email] ?? ClassSchedule();

  void _setCls(String email, ClassSchedule c) {
    _cls[email] = c;
    _commit();
  }

  void setClassMode(String email, bool on) {
    final c = classOf(email)..on = on;
    _setCls(email, c);
  }

  void addClass(String email, ClassSlot slot) {
    final c = classOf(email)..list.add(slot);
    _setCls(email, c);
  }

  void removeClass(String email, int index) {
    final c = classOf(email);
    if (index >= 0 && index < c.list.length) c.list.removeAt(index);
    _setCls(email, c);
  }

  void setClasses(String email, ClassSchedule c) => _setCls(email, c);

  /// End time of the class the user is in right now, or null.
  String? inClass(String email) {
    final c = _cls[email];
    if (c == null || !c.on) return null;
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final hm = '${two(n.hour)}:${two(n.minute)}';
    final day = n.weekday % 7; // Sunday = 0
    for (final s in c.list) {
      if (s.day == day && s.start.compareTo(hm) <= 0 && hm.compareTo(s.end) < 0) return s.end;
    }
    return null;
  }

  String backupOf(String email) => _bk[email] ?? '';

  void setBackup(String email, String value) {
    _bk[email] = value.trim().toLowerCase();
    _commit();
  }

  String? planOf(String email) => _myPlan[email];

  void choosePlan(String email, String plan) {
    _myPlan[email] = plan;
    _commit();
  }

  // ---------------------------------------------------- report helpers

  List<String> get recentCodes => List.unmodifiable(_recent);

  void addRecent(String code) {
    _recent = [code, ..._recent.where((c) => c != code)].take(4).toList();
    _commit();
  }

  ({double lat, double lon, int t})? get spot => _spot;

  void saveSpot(double lat, double lon) {
    _spot = (lat: lat, lon: lon, t: DateTime.now().millisecondsSinceEpoch);
    _commit();
  }

  /// Top 3 tagged locations by number of reports.
  List<MapEntry<String, int>> hotspots() {
    final m = <String, int>{};
    for (final r in _reports) {
      if (r.loc.isNotEmpty) m[r.loc] = (m[r.loc] ?? 0) + 1;
    }
    final e = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return e.take(3).toList();
  }

  String reportsCsv() {
    String q(Object? s) => '"${(s ?? '').toString().replaceAll('"', '""')}"';
    final rows = _reports
        .map((r) => [r.id, r.car, r.kind, r.loc, r.user, r.status, r.text].map(q).join(','));
    return ['id,car,kind,loc,user,status,text', ...rows].join('\n');
  }

  // ------------------------------------------------------------------ misc

  Future<void> wipe() async {
    stopSync();
    await _prefs.clear();
    _users = [];
    _cars = [];
    _reports = [];
    _alerts = [];
    _cls = {};
    _bk = {};
    _myPlan = {};
    _recent = [];
    _spot = null;
    domain = AppConstants.universityDomain;
    verifiedOnly = false;
    await init();
    notifyListeners();
  }
}