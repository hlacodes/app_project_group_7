import 'dart:math';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../utils/app_constants.dart';
import '../utils/validators.dart';
import 'data_service.dart';
import 'firebase_service.dart';

/// Sign-in, sign-up and account deletion.
///
/// With Firebase configured: Firebase Auth for passwords and Google, and a
/// Cloud Function emails 6-digit codes from [AppConstants.supportEmail].
/// Without it: local demo accounts, and the code is shown on screen instead.
class AuthService extends ChangeNotifier {
  AuthService(this._db, this._fb, this._prefs);

  final DataService _db;
  final FirebaseService _fb;
  final SharedPreferences _prefs;

  UserModel? _me;
  String? _otp; // demo sign-up code
  String? _delOtp; // demo delete code
  String? _googleOtp; // demo Google code
  String _googleRole = 'student';
  String _googleName = '';

  UserModel? get me => _me;
  bool get isLoggedIn => _me != null;

  /// Email waiting for its Google verification code (shown on the verify screen).
  String get pendingEmail =>
      _fb.enabled ? (_fb.auth.currentUser?.email ?? '') : 'google.demo@gmail.com';

  String _fnError(Object e, String fallback) =>
      e is FirebaseFunctionsException && (e.message ?? '').isNotEmpty ? e.message! : fallback;

  String _demoCode() => (100000 + Random().nextInt(900000)).toString();

  /// The verified profile of a Firebase user, or null if they haven't verified yet.
  Future<UserModel?> _profileOf(User u) async {
    final email = (u.email ?? '').toLowerCase();
    if (email.isEmpty) return null;
    final snap = await _fb.store.collection('users').doc(u.uid).get();
    final d = snap.data();
    if (d == null || d['verified'] != true) return null;
    final existing = _db.userByEmail(email);
    if (existing != null) return existing;
    final user = UserModel(
      email: email,
      name: (d['name'] as String?) ?? u.displayName ?? email,
      role: (d['role'] as String?) ?? 'student',
      passwordHash: '',
    );
    _db.addUser(user);
    return user;
  }

  Future<void> _setMe(UserModel u) async {
    _me = u;
    await _prefs.setString('session', u.email);
    notifyListeners();
  }

  Future<void> restoreSession() async {
    if (_fb.enabled) {
      final u = _fb.auth.currentUser;
      if (u != null) {
        try {
          _me = await _profileOf(u);
          if (_me == null) await _fb.auth.signOut();
        } catch (_) {}
      }
    } else {
      final email = _prefs.getString('session');
      if (email != null) _me = _db.userByEmail(email);
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- login

  /// Returns an error message, or null on success.
  Future<String?> login(String email, String password) async {
    final e = email.trim().toLowerCase();
    if (_fb.enabled) {
      try {
        final cred = await _fb.auth.signInWithEmailAndPassword(email: e, password: password);
        final u = await _profileOf(cred.user!);
        if (u == null) {
          await _fb.auth.signOut();
          return 'This account is not verified yet.';
        }
        await _setMe(u);
        return null;
      } on FirebaseAuthException {
        return 'Wrong email or password';
      } catch (_) {
        return 'Could not reach the server';
      }
    }
    final u = _db.userByEmail(e);
    if (u == null || u.passwordHash != DataService.hash(password)) {
      return 'Wrong email or password';
    }
    await _setMe(u);
    return null;
  }

  // ------------------------------------------------------------- sign up

  /// Emails (or, in demo mode, shows) the 6-digit sign-up code.
  Future<({bool ok, String message})> sendOtp(String email) async {
    final e = email.trim().toLowerCase();
    if (!Validators.isEmail(e)) return (ok: false, message: 'Enter a valid email.');
    if (_fb.enabled) {
      try {
        await _fb.call('sendCode', {'email': e, 'purpose': 'signup'});
        return (ok: true, message: 'Code sent. Check your inbox and spam folder.');
      } catch (ex) {
        return (ok: false, message: _fnError(ex, 'Could not reach the server'));
      }
    }
    _otp = _demoCode();
    return (ok: true, message: 'Demo code: $_otp (a real backend emails this)');
  }

  /// Returns an error message, or null on success.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
    required String code,
    required String role,
  }) async {
    final e = email.trim().toLowerCase();
    if (_fb.enabled) {
      try {
        // The function checks the code, then creates the account.
        await _fb.call('registerWithCode', {
          'email': e,
          'password': password,
          'name': name.trim(),
          'role': role,
          'code': code.trim(),
        });
      } catch (ex) {
        return _fnError(ex, 'Wrong or expired code.');
      }
      return login(e, password);
    }
    if (_db.userByEmail(e) != null) return 'That email already has an account.';
    if (_otp == null || code.trim() != _otp) return 'Wrong or missing code. Tap Send code.';
    final u = UserModel(
      email: e,
      name: name.trim(),
      role: role,
      passwordHash: DataService.hash(password),
    );
    _db.addUser(u);
    _otp = null;
    await _setMe(u);
    return null;
  }

  // ------------------------------------------------------- Google sign-in

  /// Continue with Google. A new Google account must confirm a 6-digit code that
  /// is emailed from [AppConstants.supportEmail]; then [needsCode] is true and
  /// the app shows the verify screen.
  Future<({String? error, bool needsCode, String message})> googleSignIn(String role) async {
    _googleRole = role;
    if (!_fb.enabled) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final existing = _db.userByEmail('google.demo@gmail.com');
      if (existing != null) {
        await _setMe(existing);
        return (error: null, needsCode: false, message: '');
      }
      _googleName = 'Google Demo';
      _googleOtp = _demoCode();
      return (error: null, needsCode: true, message: 'Demo code: $_googleOtp (a real backend emails this)');
    }
    try {
      final g = GoogleSignIn(
        scopes: const ['email'],
        serverClientId:
            AppConstants.googleServerClientId.isEmpty ? null : AppConstants.googleServerClientId,
      );
      final acc = await g.signIn();
      if (acc == null) return (error: 'Google sign-in cancelled', needsCode: false, message: '');
      final a = await acc.authentication;
      final cred = GoogleAuthProvider.credential(idToken: a.idToken, accessToken: a.accessToken);
      final u = (await _fb.auth.signInWithCredential(cred)).user;
      if (u == null) return (error: 'Google sign-in failed', needsCode: false, message: '');
      final profile = await _profileOf(u);
      if (profile != null) {
        await _setMe(profile);
        return (error: null, needsCode: false, message: '');
      }
      _googleName = acc.displayName ?? u.displayName ?? u.email ?? '';
      await _fb.call('sendCode', {'purpose': 'google'});
      return (error: null, needsCode: true, message: '');
    } catch (ex) {
      return (error: _fnError(ex, 'Google sign-in failed'), needsCode: false, message: '');
    }
  }

  /// Sends a fresh Google verification code. Returns a message to show.
  Future<({bool ok, String message})> resendGoogleCode() async {
    if (!_fb.enabled) {
      _googleOtp = _demoCode();
      return (ok: true, message: 'Demo code: $_googleOtp (a real backend emails this)');
    }
    try {
      await _fb.call('sendCode', {'purpose': 'google'});
      return (ok: true, message: 'Code sent. Check your inbox and spam folder.');
    } catch (ex) {
      return (ok: false, message: _fnError(ex, 'Could not reach the server'));
    }
  }

  /// Checks the Google code. Returns an error message, or null on success.
  Future<String?> verifyGoogleCode(String code) async {
    if (!_fb.enabled) {
      if (_googleOtp == null || code.trim() != _googleOtp) return 'Wrong or expired code.';
      var u = _db.userByEmail('google.demo@gmail.com');
      if (u == null) {
        u = UserModel(
            email: 'google.demo@gmail.com', name: _googleName, role: _googleRole, passwordHash: 'google');
        _db.addUser(u);
      }
      _googleOtp = null;
      await _setMe(u);
      return null;
    }
    try {
      await _fb.call('verifyCode', {
        'purpose': 'google',
        'code': code.trim(),
        'role': _googleRole,
        'name': _googleName,
      });
      final fu = _fb.auth.currentUser;
      final u = fu == null ? null : await _profileOf(fu);
      if (u == null) return 'Wrong or expired code.';
      await _setMe(u);
      return null;
    } catch (ex) {
      return _fnError(ex, 'Wrong or expired code.');
    }
  }

  /// Leaves the verify screen without finishing.
  Future<void> cancelGoogle() async {
    _googleOtp = null;
    try {
      if (_fb.enabled) await _fb.auth.signOut();
      await GoogleSignIn().signOut();
    } catch (_) {}
  }

  // -------------------------------------------------------- log out / delete

  Future<void> logout() async {
    try {
      if (_fb.enabled) await _fb.auth.signOut();
      await GoogleSignIn().signOut();
    } catch (_) {}
    _db.stopSync();
    _me = null;
    await _prefs.remove('session');
    notifyListeners();
  }

  /// Step 1 of deleting the account: email a code (demo: shown on screen).
  Future<({bool ok, String message})> sendDeleteCode() async {
    final u = _me;
    if (u == null) return (ok: false, message: 'Please log in first');
    if (_fb.enabled) {
      try {
        await _fb.call('sendCode', {'purpose': 'delete'});
        return (ok: true, message: 'We sent a 6-digit code to ${u.email}');
      } catch (ex) {
        return (ok: false, message: _fnError(ex, 'Could not reach the server'));
      }
    }
    _delOtp = _demoCode();
    return (ok: true, message: 'Demo code: $_delOtp (a real backend emails this)');
  }

  /// Step 2: check the code.
  Future<bool> verifyDeleteCode(String code) async {
    if (_me == null) return false;
    if (_fb.enabled) {
      try {
        await _fb.call('verifyCode', {'purpose': 'delete', 'code': code.trim()});
        return true;
      } catch (_) {
        return false;
      }
    }
    final ok = _delOtp != null && code.trim() == _delOtp;
    if (ok) _delOtp = null;
    return ok;
  }

  /// Step 3: delete everything (after [verifyDeleteCode] returned true).
  Future<void> deleteAccount() async {
    final u = _me;
    if (u == null) return;
    if (_fb.enabled) {
      try {
        await _fb.call('deleteMyAccount', {});
      } catch (e) {
        debugPrint('deleteMyAccount failed: $e');
      }
    }
    _db.deleteUser(u.email);
    await logout();
  }

  bool adminLogin(String email, String password) =>
      email.trim().toLowerCase() == AppConstants.adminEmail &&
      password == AppConstants.adminPassword;
}
