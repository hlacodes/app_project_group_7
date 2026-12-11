import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/class_slot_model.dart';
import '../utils/app_constants.dart';
import 'firebase_service.dart';

/// Car-help chat. Uses Claude when configured, otherwise the offline guide.
class AiAssistantService {
  AiAssistantService(this._fb);

  final FirebaseService _fb;

  /// True when answers go through the `ai` Cloud Function (key stays on the server).
  bool get _viaFirebase => _fb.enabled && AppConstants.aiApiKey.isEmpty;

  final List<Map<String, String>> _history = [];

  Future<String> ask(String text) async {
    _history.add({'role': 'user', 'content': text});
    String reply;
    try {
      reply = await _askClaude();
    } catch (e) {
      // Show why the AI could not answer, so it is easy to fix.
      final why = e.toString().replaceFirst('Bad state: ', '');
      reply = '${_localAnswer(text.toLowerCase())}\n\n[AI error: $why]';
    }
    _history.add({'role': 'assistant', 'content': reply});
    return reply;
  }

  (String, Map<String, String>) _endpoint() {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (AppConstants.aiApiKey.isNotEmpty) {
      headers['x-api-key'] = AppConstants.aiApiKey;
      headers['anthropic-version'] = '2023-06-01';
      // Needed when testing in Chrome (browser) with a key passed from the terminal.
      if (kIsWeb) headers['anthropic-dangerous-direct-browser-access'] = 'true';
      return (AppConstants.aiDirectUrl, headers);
    }
    throw StateError(
        'No AI key found. Stop the app and start it again with: flutter run --dart-define=AI_API_KEY=sk-ant-... (hot reload does not pick the key up)');
  }

  /// Reads a photo of a weekly timetable and returns the class sessions.
  /// Throws if the AI service is not connected or the photo is unreadable.
  Future<List<ClassSlot>> readTimetable(String jpegBase64) async {
    if (_viaFirebase) {
      final res = await _fb.call('ai', {
        'mode': 'timetable',
        'messages': [
          {
            'role': 'user',
            'content': [
              {
                'type': 'image',
                'source': {'type': 'base64', 'media_type': 'image/jpeg', 'data': jpegBase64},
              },
              {'type': 'text', 'text': 'Extract my class times.'},
            ],
          },
        ],
      });
      return _parseTimetable('${res['text'] ?? ''}');
    }
    final (url, headers) = _endpoint();
    final r = await http
        .post(
          Uri.parse(url),
          headers: headers,
          body: jsonEncode({
            'model': AppConstants.aiModel,
            'max_tokens': 1000,
            'system':
                'Read the weekly class timetable in the image. Return ONLY a JSON array, no other text. '
                    'One item per class session: {"d": day number (0=Sunday ... 6=Saturday), '
                    '"s": start time as HH:MM in 24h, "e": end time as HH:MM in 24h}.',
            'messages': [
              {
                'role': 'user',
                'content': [
                  {
                    'type': 'image',
                    'source': {
                      'type': 'base64',
                      'media_type': 'image/jpeg',
                      'data': jpegBase64,
                    },
                  },
                  {'type': 'text', 'text': 'Extract my class times.'},
                ],
              },
            ],
          }),
        )
        .timeout(const Duration(seconds: 60));
    if (r.statusCode != 200) throw StateError('HTTP ${r.statusCode}: ${_apiMessage(r.body)}');
    final d = jsonDecode(r.body) as Map<String, dynamic>;
    final text = ((d['content'] as List?) ?? [])
        .map((i) => ((i as Map)['text'] ?? '').toString())
        .join()
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    return _parseTimetable(text);
  }

  List<ClassSlot> _parseTimetable(String raw) {
    final text = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    final time = RegExp(r'^\d\d:\d\d$');
    final out = <ClassSlot>[];
    for (final e in jsonDecode(text) as List) {
      final m = Map<String, dynamic>.from(e as Map);
      final day = m['d'];
      final s = '${m['s']}', en = '${m['e']}';
      if (day is int && day >= 0 && day <= 6 && time.hasMatch(s) && time.hasMatch(en) && s.compareTo(en) < 0) {
        out.add(ClassSlot(day: day, start: s, end: en));
      }
    }
    if (out.isEmpty) throw StateError('no classes found');
    return out;
  }

  /// The "message" the Anthropic API sends back with an error (e.g. invalid key, no credit).
  String _apiMessage(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final e = j['error'];
      if (e is Map && e['message'] != null) return '${e['message']}';
    } catch (_) {}
    return body.length > 160 ? body.substring(0, 160) : body;
  }

  List<Map<String, String>> _recentMessages() {
    var msgs = _history.length > 12
        ? _history.sublist(_history.length - 12)
        : List<Map<String, String>>.from(_history);
    while (msgs.isNotEmpty && msgs.first['role'] != 'user') {
      msgs = msgs.sublist(1);
    }
    return msgs;
  }

  Future<String> _askClaude() async {
    if (_viaFirebase) {
      final res = await _fb.call('ai', {'mode': 'chat', 'messages': _recentMessages()});
      final t = '${res['text'] ?? ''}'.trim();
      if (t.isEmpty) throw StateError('empty reply');
      return t;
    }
    final (url, headers) = _endpoint();

    var msgs = _history.length > 12
        ? _history.sublist(_history.length - 12)
        : List<Map<String, String>>.from(_history);
    while (msgs.isNotEmpty && msgs.first['role'] != 'user') {
      msgs = msgs.sublist(1);
    }

    final r = await http
        .post(
          Uri.parse(url),
          headers: headers,
          body: jsonEncode({
            'model': AppConstants.aiModel,
            'max_tokens': 1000,
            'system': AppConstants.aiSystemPrompt,
            'messages': msgs,
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) throw StateError('HTTP ${r.statusCode}: ${_apiMessage(r.body)}');
    final d = jsonDecode(r.body) as Map<String, dynamic>;
    final t = ((d['content'] as List?) ?? [])
        .map((i) => (i as Map)['type'] == 'text' ? i['text'] as String : '')
        .join('\n')
        .trim();
    if (t.isEmpty) throw StateError('empty reply');
    return t;
  }

  static const _guide = <(List<String>, String)>[
    (["smoke", "fire", "burning smell", "fuel smell", "gas smell", "petrol smell"],
        "Safety first: pull over, turn the engine off, get everyone out and stay away from the car. If you see flames or smell fuel, call emergency services (Emergency tab). Don't open the hood if smoke is coming out."),
    (["brake", "braking", "squeal", "spongy pedal"],
        "Brake problems:\n1. Squealing usually means worn pads.\n2. Grinding means pads are gone and the discs are being damaged. Stop driving and get it checked.\n3. A soft or sinking pedal can mean low fluid, air or a leak. Don't drive, call a tow truck.\n4. Pulling to one side points to a stuck caliper or uneven pads."),
    (["won't start", "wont start", "not starting", "doesn't start", "no start", "click", "dead battery", "battery", "jump"],
        "Car won't start:\n1. Rapid clicking or dim lights: weak or dead battery. Try a jump start and check for loose or corroded terminals.\n2. One loud click or nothing: possible bad starter or connection.\n3. Engine turns but won't catch: check fuel level, then suspect fuel pump, filter or spark plugs.\n4. If the battery is over 4 years old, replace it. Jump cables: red to red, black to bare metal on the dead car."),
    (["overheat", "temperature", "coolant", "radiator", "steam"],
        "Overheating:\n1. Pull over safely and switch the engine off.\n2. Wait 30 minutes before opening the hood. Never open the radiator cap while hot.\n3. Check the coolant level once cool, and look for leaks under the car.\n4. Common causes: low coolant, a leak, a bad thermostat or water pump, or a broken fan. Don't keep driving; call a tow truck if it repeats."),
    (["flat", "tire", "tyre", "puncture", "pressure", "blowout"],
        "Tires:\n1. Flat: slow down gradually, park safely, use the spare or call a tow truck.\n2. Check pressure monthly. The correct value is on the sticker inside the driver's door.\n3. Vibration at speed often means wheels need balancing. Pulling to one side means alignment or uneven pressure.\n4. Replace tires with worn tread or cracks."),
    (["check engine", "engine light", "warning light", "dashboard light", "oil light", "battery light", "abs light"],
        "Warning lights:\n- Red lights (oil pressure, battery, brake, temperature): stop safely now.\n- Steady yellow check-engine light: not an emergency, but get the code read soon (most shops do it free).\n- Flashing check-engine light: misfire, reduce speed and avoid driving.\nTell me which light and symbol and I'll narrow it down."),
    (["noise", "sound", "knock", "rattle", "squeak", "whine", "clunk", "humming", "grinding"],
        "Noises:\n- Squeal on start: loose or worn belt.\n- Clunk over bumps: suspension parts.\n- Whine when turning: low power-steering fluid or pump.\n- Humming that rises with speed: wheel bearing.\n- Knocking from the engine: low oil or serious wear, stop and check oil.\nTell me when it happens and where it comes from."),
    (["oil", "leak", "fluid", "puddle"],
        "Fluid leaks, by color:\n- Dark brown or black: engine oil.\n- Green, orange or pink (sweet smell): coolant.\n- Red or brown and oily: transmission or power steering.\n- Clear water: usually normal AC condensation.\nCheck the oil dipstick and coolant level. Don't drive if levels are very low."),
    (["stall", "shaking", "vibrat", "misfire", "rough idle", "jerk", "hesitat", "lose power"],
        "Stalling, shaking or jerking: usually spark plugs or coils, a dirty air or fuel filter, bad sensors, or vacuum leaks. Note when it happens (idle, accelerating, cold start) and get the check-engine codes read."),
    (["steering", "wheel pulls", "alignment", "hard to turn"],
        "Steering: a heavy wheel points to low power-steering fluid or a failing pump. Pulling to one side means alignment or tire pressure. A shaking wheel usually means tires need balancing or brake discs are warped."),
    (["transmission", "gear", "shift", "clutch", "slipping", "automatic", "manual"],
        "Transmission: slipping, delayed shifts or a burning smell can mean low or old fluid. On a manual, a high or slipping clutch means it's wearing out. Check the fluid and have it inspected soon."),
    (["a/c", "air conditioning", "heater", "heating", "not cold", "not blowing", "aircon"],
        "AC and heating: warm air from the AC usually means low refrigerant (a leak), a bad compressor or a blocked condenser. Weak airflow often means a dirty cabin filter or failing blower. No heat can mean low coolant or a bad thermostat."),
    (["fuel", "mileage", "mpg", "consumption"],
        "High fuel use: check tire pressure, replace a dirty air filter, remove extra weight and avoid hard acceleration. If it suddenly got worse, suspect oxygen sensors, spark plugs or a thermostat stuck open."),
    (["headlight", "bulb", "wiper", "window", "door", "lock", "key", "fuse"],
        "Electrical issues: check the fuse box first, since a blown fuse is the most common cause. Dim or flickering lights point to a weak battery or alternator. If a key fob stopped working, replace its battery."),
    (["accident", "crash", "collision"],
        "After an accident: stay safe, turn on hazards, call emergency services if anyone is hurt, take photos, swap details with the other driver and report it to your insurance. Don't admit fault at the scene."),
    (["maintenance", "service", "oil change", "how often", "inspect", "buy a car", "used car"],
        "Basic maintenance: oil and filter every 5,000 to 10,000 km (check your manual), rotate tires every 10,000 km, brake check yearly, coolant and brake fluid every 2 to 3 years, air filter yearly. When buying used, check service history, rust, leaks and tire wear, and take a test drive."),
  ];

  String _localAnswer(String q) {
    for (final (keys, answer) in _guide) {
      if (keys.any(q.contains)) {
        return '$answer\n\n(Offline guide: connect the AI service for answers tailored to your car.)';
      }
    }
    if (q.contains('qr') || q.contains('scan')) {
      return "Tap 'Scan a QR code' on the Report screen and allow camera access, or type the car code instead.";
    }
    return "Tell me what the car is doing: when it happens (starting, driving, braking), any noises, smells or warning lights, and the car's make and year. I'll help narrow down the cause.\n\n(Offline guide: connect the AI service for full answers.)";
  }
}
