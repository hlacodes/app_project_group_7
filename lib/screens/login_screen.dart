import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../services/app_config_service.dart';
import '../services/settings_service.dart';
import '../utils/app_theme.dart';
import '../widgets/google_button.dart';
import '../utils/validators.dart';
import 'register_screen.dart';
import 'verify_code_screen.dart';
import '../utils/app_strings.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.role});

  final String role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AuthService>().login(_email.text, _password.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    context.read<SettingsService>().buzz();
    // The app root switches to the home shell; drop the pushed login route.
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _google() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await context.read<AuthService>().googleSignIn(widget.role);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.error != null) {
      setState(() => _error = r.error);
      return;
    }
    if (r.needsCode) {
      // First time with this Google account: confirm the emailed code.
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => VerifyCodeScreen(firstMessage: r.message)),
      );
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.role == 'student';
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                  24, MediaQuery.of(context).padding.top + 40, 24, 50),
              color: context.accentDark,
              child: Column(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.directions_car, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 14),
                  Text(context.watch<AppConfigService>().appName,
                      style: TextStyle(
                          color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(context.watch<AppConfigService>().tagline,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('Welcome back'),
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(context.tr('Log in to alert or reply to drivers.'),
                          style: TextStyle(color: context.appMute)),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                        decoration: InputDecoration(
                          hintText: student ? 'University email' : 'Email',
                          prefixIcon: const Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _hide,
                        onFieldSubmitted: (_) => _login(),
                        validator: (v) => Validators.required(v, 'Enter your password.'),
                        decoration: InputDecoration(
                          hintText: context.tr('Password'),
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_hide ? Icons.visibility_off : Icons.visibility),
                            onPressed: () => setState(() => _hide = !_hide),
                          ),
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(context.tr(_error!),
                              style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                        ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _busy ? null : _login,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(context.tr('Log in')),
                      ),
                      GoogleButton(onPressed: _google, busy: _busy),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => RegisterScreen(role: widget.role)),
                          ),
                          child: Text(context.tr('New here? Create an account')),
                        ),
                      ),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(context.tr('← Back'), style: TextStyle(color: context.appMute)),
                        ),
                      ),
                      Center(
                        child: Text(
                          'Demo account: ${AppConstants.demoEmail} / ${AppConstants.demoPassword}',
                          style: TextStyle(color: context.appMute, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
