import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Thin wrapper around Firebase. [enabled] is false until `flutterfire configure`
/// has been run, and the app then works fully on-device.
class FirebaseService {
  bool _enabled = false;
  bool get enabled => _enabled;

  FirebaseFirestore get store => FirebaseFirestore.instance;
  FirebaseAuth get auth => FirebaseAuth.instance;

  Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _enabled = true;
    } catch (e) {
      debugPrint('Firebase not configured, using local demo mode: $e');
    }
  }

  /// Calls a Cloud Function and returns its result as a map.
  /// Throws [FirebaseFunctionsException] on failure.
  Future<Map<String, dynamic>> call(String name, Map<String, dynamic> data) async {
    final res = await FirebaseFunctions.instance.httpsCallable(name).call<dynamic>(data);
    final d = res.data;
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }
}
