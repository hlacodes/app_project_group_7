import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/class_slot_model.dart';
import '../utils/app_constants.dart';
import 'firebase_service.dart';

/// Car-help chat and timetable reading.
///
/// Where the answers come from, in order:
/// 1. A free Google Gemini key passed when starting the app
///    (flutter run --dart-define=GEMINI_API_KEY=...): calls Gemini directly.
/// 2. Firebase connected and no key passed: the `ai` Cloud Function.
/// 3. Neither: the built-in offline guide (no error shown).
class AiAssistantService {
  AiAssistantService(this._fb);

  final FirebaseService _fb;

  /// True when a Gemini key was passed from the terminal.
  bool get _hasKey => AppConstants.aiApiKey.isNotEmpty;

  /// True when answers go through the `ai` Cloud Function (key stays on the server).
  bool get _viaFirebase => _fb.enabled && !_hasKey;

  /// True when some AI service is available.
  bool get connected => _hasKey || _viaFirebase;

  final List<Map<String, String>> _history = [];

  Future<String> ask(String text) async {
    _history.add({'role': 'user', 'content': text});
    String reply;
    if (!connected) {
      // Demo mode with no AI connected: answer from the offline guide only.
      reply = _localAnswer(text.toLowerCase());
    } else {
      try {
        reply = await _askAi();
      } catch (e) {
        // Fall back to the offline guide and say briefly why the AI could not answer.
        final why = e is TimeoutException
            ? 'the AI took too long to answer, please try again'
            : e.toString().replaceFirst('Bad state: ', '');
        reply = '${_localAnswer(text.toLowerCase())}\n\n(AI unavailable: $why)';
      }
    }
    _history.add({'role': 'assistant', 'content': reply});
    return reply;
  }

  // ------------------------------------------------------------------ Gemini

  /// Lighter free model used automatically when the main one is busy or unavailable.
  static const _fallbackModel = 'gemini-3.5-flash-lite';

  Uri _geminiUrl(String model) =>
      Uri.parse('${AppConstants.aiDirectUrl}/$model:generateContent');

  Map<String, String> get _geminiHeaders => {
        'Content-Type': 'application/json',
        'x-goog-api-key': AppConstants.aiApiKey,
      };

  /// Sends one request to Gemini and returns the text of its answer.
  /// If the main model is busy (503), overloaded (429/500) or not found (404),
  /// it tries once more with the lighter fallback model.
  Future<String> _gemini(Map<String, dynamic> body, Duration timeout) async {
    var r = await http
        .post(_geminiUrl(AppConstants.aiModel), headers: _geminiHeaders, body: jsonEncode(body))
        .timeout(timeout);
    if (const [404, 429, 500, 503].contains(r.statusCode) &&
        AppConstants.aiModel != _fallbackModel) {
      r = await http
          .post(_geminiUrl(_fallbackModel), headers: _geminiHeaders, body: jsonEncode(body))
          .timeout(timeout);
    }
    if (r.statusCode == 503) {
      throw StateError('the AI is very busy right now, please try again in a minute');
    }
    if (r.statusCode == 429) {
      throw StateError('the free AI limit was reached, wait a minute and try again');
    }
    if (r.statusCode != 200) throw StateError('HTTP ${r.statusCode}: ${_apiMessage(r.body)}');
    final d = jsonDecode(r.body) as Map<String, dynamic>;
    final candidates = (d['candidates'] as List?) ?? [];
    if (candidates.isEmpty) {
      final reason = (d['promptFeedback'] as Map?)?['blockReason'];
      throw StateError(reason == null ? 'empty reply' : 'blocked ($reason)');
    }
    final parts = (((candidates.first as Map)['content'] as Map?)?['parts'] as List?) ?? [];
    final text = parts
        .where((p) => (p as Map)['thought'] != true)
        .map((p) => ((p as Map)['text'] ?? '').toString())
        .join()
        .trim();
    if (text.isEmpty) throw StateError('empty reply');
    return text;
  }

  /// The error message the AI service sends back (e.g. invalid key).
  String _apiMessage(String body) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final e = j['error'];
      if (e is Map && e['message'] != null) return '${e['message']}';
    } catch (_) {}
    return body.length > 160 ? body.substring(0, 160) : body;
  }

  /// The last 12 messages, starting with a user message.
  List<Map<String, String>> _recentMessages() {
    var msgs = _history.length > 12
        ? _history.sublist(_history.length - 12)
        : List<Map<String, String>>.from(_history);
    while (msgs.isNotEmpty && msgs.first['role'] != 'user') {
      msgs = msgs.sublist(1);
    }
    return msgs;
  }

  Future<String> _askAi() async {
    if (_viaFirebase) {
      final res = await _fb.call('ai', {'mode': 'chat', 'messages': _recentMessages()});
      final t = '${res['text'] ?? ''}'.trim();
      if (t.isEmpty) throw StateError('empty reply');
      return t;
    }
    // Gemini calls the assistant's turns "model" instead of "assistant".
    final contents = [
      for (final m in _recentMessages())
        {
          'role': m['role'] == 'assistant' ? 'model' : 'user',
          'parts': [
            {'text': m['content'] ?? ''},
          ],
        },
    ];
    return _gemini({
      'system_instruction': {
        'parts': [
          {'text': AppConstants.aiSystemPrompt},
        ],
      },
      'contents': contents,
    }, const Duration(seconds: 60));
  }

  // ------------------------------------------------------------------ timetable

  static const _timetablePrompt =
      'Read the weekly class timetable in the image. Return ONLY a JSON array, no other text. '
      'One item per class session: {"d": day number (0=Sunday ... 6=Saturday), '
      '"s": start time as HH:MM in 24h, "e": end time as HH:MM in 24h}.';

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
    if (!_hasKey) throw StateError('AI not connected');
    final text = await _gemini({
      'system_instruction': {
        'parts': [
          {'text': _timetablePrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {
              'inline_data': {'mime_type': 'image/jpeg', 'data': jpegBase64},
            },
            {'text': 'Extract my class times.'},
          ],
        },
      ],
      'generationConfig': {'responseMimeType': 'application/json'},
    }, const Duration(seconds: 60));
    return _parseTimetable(text);
  }

  /// Turns the AI's answer into class slots. Accepts small format differences:
  /// day as a number or a name ("Sunday"), times like "9:00" or "09.00",
  /// and a list wrapped in an object ({"classes": [...]}).
  List<ClassSlot> _parseTimetable(String raw) {
    final text = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    dynamic data;
    try {
      data = jsonDecode(text);
    } catch (_) {
      // Take the first [...] block if there is extra text around it.
      final a = text.indexOf('['), b = text.lastIndexOf(']');
      if (a == -1 || b <= a) throw StateError('no classes found');
      data = jsonDecode(text.substring(a, b + 1));
    }
    if (data is Map) data = data.values.firstWhere((v) => v is List, orElse: () => null);
    if (data is! List) throw StateError('no classes found');

    const dayNames = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
    int? dayOf(Object? v) {
      if (v is num) return v.toInt();
      final s = '${v ?? ''}'.trim().toLowerCase();
      final n = int.tryParse(s);
      if (n != null) return n;
      for (var i = 0; i < dayNames.length; i++) {
        if (s.startsWith(dayNames[i])) return i;
      }
      return null;
    }

    String? timeOf(Object? v) {
      final m = RegExp(r'(\d{1,2})[:.](\d{2})').firstMatch('${v ?? ''}');
      if (m == null) return null;
      final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
      if (h > 23 || min > 59) return null;
      return '${h.toString().padLeft(2, '0')}:${m.group(2)}';
    }

    final out = <ClassSlot>[];
    for (final e in data) {
      if (e is! Map) continue;
      final day = dayOf(e['d'] ?? e['day']);
      final s = timeOf(e['s'] ?? e['start']);
      final en = timeOf(e['e'] ?? e['end']);
      if (day != null && day >= 0 && day <= 6 && s != null && en != null && s.compareTo(en) < 0) {
        out.add(ClassSlot(day: day, start: s, end: en));
      }
    }
    if (out.isEmpty) throw StateError('no classes found');
    return out;
  }

  // ------------------------------------------------------------------ offline guide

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