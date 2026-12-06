import '../models/nearby_place_model.dart';

class AppConstants {
  AppConstants._();

  static const appName = 'SafePark';
  static const tagline = 'Reach the car owner. No phone calls.';
  static const bannerTitle = 'Blocked in? Lights left on?';

  // ---- Demo accounts (local demo mode) ----
  static const demoEmail = 'demo@uni.edu';
  static const demoPassword = 'demo123';
  static const adminEmail = 'admin@uni.edu';
  static const adminPassword = 'admin123';
  static const universityDomain = 'uni.edu';

  // ---- Support & verification sender ----
  static const supportEmail = 'SafePark.support@gmail.com';

  // ---- Supabase: set here OR pass via --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=... ----
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  // ---- Google sign-in ----
  // Web/server client ID from Google Cloud (or pass --dart-define=GOOGLE_SERVER_CLIENT_ID=...).
  // Leave empty to use the demo Google account.
  static const googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID', defaultValue: '');

  // ---- AI assistant ----
  // Do NOT ship a real API key inside a mobile app. Leave aiApiKey empty and
  // deploy a Supabase Edge Function at /functions/v1/ai that holds the key.
  static const aiApiKey = '';
  static const aiModel = 'claude-sonnet-5-5';
  static const aiDirectUrl = 'https://api.anthropic.com/v1/messages';

  /// Address encoded in the QR stickers (https://.../#car-CODE).
  static const appLinkBase = 'https://safepark.example.com/';
  /// Link stored in each car's QR sticker. Opens the app on that car (see README for link setup).
  static String carUrl(String code) => '${appLinkBase}c/$code';
  static const appScheme = 'safepark';

  // ---- Reports ----
  static const problemKinds = [
    'Blocking me',
    'Lights on',
    'Window open',
    'Flat tire',
    'Being towed',
    'Hit your car',
    'Other',
  ];
  static const maxDescription = 300;
  static const maxReportsPerHour = 5;
  static const demoCarCode = 'DEMO-001';

  // ---- Emergency ----
  static const emergencyNumbers = [
    ('Police', '122'),
    ('Ambulance', '123'),
  ];
  static const emergencyGuide = [
    '1. Move to a safe place and switch on your hazard lights.',
    '2. Call emergency services if anyone is hurt.',
    '3. Take photos and exchange details with the other driver.',
    '4. Never leave the scene of an accident.',
    '5. Smoke or fuel smell: get far away from the car first.',
  ];

  static const emergencyGuideAr = [
    '١. انتقل إلى مكان آمن وشغّل أضواء التحذير.',
    '٢. اتصل بالطوارئ إذا أصيب أحد.',
    '٣. صوّر الحادث وتبادل البيانات مع السائق الآخر.',
    '٤. لا تغادر مكان الحادث أبداً.',
    '٥. عند الدخان أو رائحة الوقود ابتعد عن السيارة أولاً.',
  ];

  // ---- Nearby ----
  static const defaultPlaces = ['Gas station', 'Car mechanic', 'Parking', 'Tow truck'];
  static const nearbyCategories = [
    NearbyPlaceModel(name: 'Parking Garage', query: 'parking'),
    NearbyPlaceModel(name: 'Gas Station', query: 'gas station'),
    NearbyPlaceModel(name: 'Car Mechanic', query: 'car mechanic'),
    NearbyPlaceModel(name: 'Towing Service', query: 'tow truck'),
    NearbyPlaceModel(name: 'EV Charging', query: 'ev charging station'),
    NearbyPlaceModel(name: 'Car Wash', query: 'car wash'),
  ];

  static const aiSystemPrompt =
      'You are the SafePark AI agent, an expert car mechanic and roadside-help '
      'assistant inside a parking app for university drivers. Answer ANY '
      'question about car problems: starting issues, battery, engine, '
      'overheating, brakes, tires, steering, suspension, transmission, fuel, '
      'electrical, AC and heating, noises, smells, smoke, warning lights, '
      'fluids, maintenance, accidents, breakdowns, and buying or inspecting a '
      'car. Give clear, practical answers in plain language: likely causes '
      'from most to least common, what the person can check or do safely right '
      'now, and when to see a mechanic. Put safety first: if something is '
      'dangerous (smoke, fire, fuel smell, brake failure, overheating, '
      'steering loss), tell them to stop safely and call emergency services or '
      'a tow truck. Keep answers short (under 150 words) and use short lines or '
      'simple numbered steps. If the question depends on missing details (car '
      'model, year, when it happens), give your best answer and ask one short '
      'follow-up. You can also explain the app: Report tab (scan a QR sticker '
      'or enter a car code to alert an owner), Alerts, Emergency numbers, and '
      'Nearby places on Google Maps. If asked about something unrelated to cars '
      'or the app, politely steer back to car help.';
}
