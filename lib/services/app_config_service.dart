import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/plan_model.dart';
import '../utils/app_constants.dart';

class EmergencyEntry {
  EmergencyEntry(this.name, this.number) : uid = _next++;
  static int _next = 0;
  final int uid;
  String name;
  String number;
}

class PlaceEntry {
  PlaceEntry(this.name) : uid = _next++;
  static int _next = 0;
  final int uid;
  String name;
}

/// Everything the admin can change from "Edit the app":
/// name, tagline, banner, accent color, emergency numbers, nearby places, plans.
class AppConfigService extends ChangeNotifier {
  AppConfigService(this._p) {
    _load();
  }

  final SharedPreferences _p;

  String name = AppConstants.appName;
  String tag = AppConstants.tagline;
  String banner = AppConstants.bannerTitle;
  int accent = 0;
  List<EmergencyEntry> em = _defaultEm();
  List<PlaceEntry> places = _defaultPlaces();
  List<PlanModel> plans = defaultPlans();

  // Empty text falls back to the default (like the HTML version).
  String get appName => name.trim().isEmpty ? AppConstants.appName : name;
  String get tagline => tag.trim().isEmpty ? AppConstants.tagline : tag;
  String get bannerTitle => banner.trim().isEmpty ? AppConstants.bannerTitle : banner;

  static List<EmergencyEntry> _defaultEm() => [
        for (final e in AppConstants.emergencyNumbers) EmergencyEntry(e.$1, e.$2),
      ];
  static List<PlaceEntry> _defaultPlaces() =>
      [for (final n in AppConstants.defaultPlaces) PlaceEntry(n)];

  static List<PlanModel> defaultPlans() => [
        PlanModel(
          name: 'Free',
          price: 'Free',
          features: ['3 reports per day', 'QR sticker for 1 car', 'Emergency numbers'],
        ),
        PlanModel(
          name: 'Student',
          price: 'EGP 49',
          per: '/month',
          popular: true,
          features: [
            'Unlimited reports',
            'Up to 3 cars',
            'Class mode & auto-reply',
            'Verified student badge',
          ],
        ),
        PlanModel(
          name: 'Pro',
          price: 'EGP 99',
          per: '/month',
          features: [
            'Everything in Student',
            'Up to 10 cars',
            'Backup contact alerts',
            'Priority support',
          ],
        ),
      ];

  void _load() {
    try {
      final raw = _p.getString('cfg_ui');
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        name = (j['name'] as String?) ?? name;
        tag = (j['tag'] as String?) ?? tag;
        banner = (j['banner'] as String?) ?? banner;
        accent = (j['c'] as int?) ?? 0;
        if (j['em'] is List) {
          em = (j['em'] as List)
              .map((e) => EmergencyEntry((e['n'] ?? '').toString(), (e['v'] ?? '').toString()))
              .toList();
        }
        if (j['nb'] is List) {
          places = (j['nb'] as List).map((e) => PlaceEntry(e.toString())).toList();
        }
      }
      final pr = _p.getString('cfg_plans');
      if (pr != null) {
        plans = (jsonDecode(pr) as List)
            .map((e) => PlanModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {}
  }

  void reload() {
    name = AppConstants.appName;
    tag = AppConstants.tagline;
    banner = AppConstants.bannerTitle;
    accent = 0;
    em = _defaultEm();
    places = _defaultPlaces();
    plans = defaultPlans();
    _load();
    notifyListeners();
  }

  /// Call after changing any field in place.
  void touch() {
    _p.setString(
      'cfg_ui',
      jsonEncode({
        'name': name,
        'tag': tag,
        'banner': banner,
        'c': accent,
        'em': em.map((e) => {'n': e.name, 'v': e.number}).toList(),
        'nb': places.map((e) => e.name).toList(),
      }),
    );
    _p.setString('cfg_plans', jsonEncode(plans.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  /// "Reset to default": design only, plans are kept.
  void resetDesign() {
    name = AppConstants.appName;
    tag = AppConstants.tagline;
    banner = AppConstants.bannerTitle;
    accent = 0;
    em = _defaultEm();
    places = _defaultPlaces();
    touch();
  }

  void resetPlans() {
    plans = defaultPlans();
    touch();
  }
}
