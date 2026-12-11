import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Per-device preferences from the Settings screen.
class SettingsService extends ChangeNotifier {
  SettingsService(this._p) {
    _load();
  }

  final SharedPreferences _p;

  bool ar = false;
  bool haptic = true;
  bool notif = true;
  bool quiet = false;
  String quietFrom = '22:00';
  String quietTo = '07:00';

  /// Minutes before an unanswered alert is repeated (and later forwarded).
  int esc = 5;

  void _load() {
    ar = _p.getBool('s_ar') ?? false;
    haptic = _p.getBool('s_haptic') ?? true;
    notif = _p.getBool('s_notif') ?? true;
    quiet = _p.getBool('s_quiet') ?? false;
    quietFrom = _p.getString('s_qf') ?? '22:00';
    quietTo = _p.getString('s_qt') ?? '07:00';
    esc = _p.getInt('s_esc') ?? 5;
  }

  void reload() {
    _load();
    notifyListeners();
  }

  void _set(VoidCallback change) {
    change();
    _p.setBool('s_ar', ar);
    _p.setBool('s_haptic', haptic);
    _p.setBool('s_notif', notif);
    _p.setBool('s_quiet', quiet);
    _p.setString('s_qf', quietFrom);
    _p.setString('s_qt', quietTo);
    _p.setInt('s_esc', esc);
    notifyListeners();
  }

  void setArabic(bool v) => _set(() => ar = v);
  void setHaptic(bool v) => _set(() => haptic = v);
  void setNotif(bool v) => _set(() => notif = v);
  void setQuiet(bool v) => _set(() => quiet = v);
  void setQuietFrom(String v) => _set(() => quietFrom = v);
  void setQuietTo(String v) => _set(() => quietTo = v);
  void setEsc(int v) => _set(() => esc = v.clamp(1, 30));

  /// Short vibration on key actions (if enabled).
  void buzz() {
    if (haptic) HapticFeedback.lightImpact();
  }

  /// True while quiet hours are on and the current time is inside the window.
  bool get inQuietHours {
    if (!quiet) return false;
    final n = DateTime.now();
    final now = n.hour * 60 + n.minute;
    int mins(String hm) {
      final p = hm.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]);
    }

    final f = mins(quietFrom), t = mins(quietTo);
    if (f == t) return false;
    return f < t ? (now >= f && now < t) : (now >= f || now < t);
  }
}
