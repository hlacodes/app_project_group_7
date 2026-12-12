import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../services/settings_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';
import '../widgets/google_button.dart';
import 'verify_code_screen.dart';
import '../utils/validators.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.role});

  final String role;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  String? _message;
  bool _messageIsError = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  void _show(String m, {bool error = false}) => setState(() {
        _message = m;
        _messageIsError = error;
      });

  Future<void> _sendCode() async {
    final r = await context.read<AuthService>().sendOtp(_email.text);
    if (!mounted) return;
    _show(r.message, error: !r.ok);
  }

  Future<void> _register() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final err = await context.read<AuthService>().register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          code: _code.text,
          role: widget.role,
        );
    if (!mounted) return;
    if (err != null) {
      setState(() => _busy = false);
      _show(err, error: true);
      return;
    }
    context.read<SettingsService>().buzz();
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _google() async {
    final r = await context.read<AuthService>().googleSignIn(widget.role);
    if (!mounted) return;
    if (r.error != null) return _show(r.error!, error: true);
    if (r.needsCode) {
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
      appBar: AppBar(title: Text(context.tr('Create an account'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr(student
                    ? 'Use your university email. We send a 6-digit code to verify it.'
                    : 'Use your email. We send a 6-digit code to verify it.'),
                style: TextStyle(color: context.appMute, height: 1.4),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                maxLength: 30,
                textCapitalization: TextCapitalization.words,
                validator: Validators.name,
                decoration: InputDecoration(hintText: context.tr('Your name'), counterText: ''),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
                decoration: InputDecoration(hintText: context.tr('Email')),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                obscureText: true,
                validator: Validators.password,
                decoration: InputDecoration(hintText: context.tr('Password (6+ characters)')),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) => Validators.required(v, 'Enter the 6-digit code.'),
                      decoration:
                          InputDecoration(hintText: context.tr('6-digit code'), counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 110,
                    child: OutlinedButton(
                      onPressed: _sendCode,
                      child: Text(context.tr('Send code')),
                    ),
                  ),
                ],
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    context.tr(_message!),
                    style: TextStyle(
                      color: _messageIsError ? AppColors.danger : context.appMute,
                      fontSize: 13,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _busy ? null : _register,
                child: Text(context.tr('Create account')),
              ),
              GoogleButton(onPressed: _google),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  context.tr('Demo build: the code appears here instead of being emailed.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.appMute, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
