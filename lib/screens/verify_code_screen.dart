import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/app_strings.dart';

/// Shown after "Continue with Google": the user types the 6-digit code that
/// SafePark.support@gmail.com emailed to their Google address.
class VerifyCodeScreen extends StatefulWidget {
  const VerifyCodeScreen({super.key, this.firstMessage = ''});

  /// Shown under the instructions (e.g. the demo code in local mode).
  final String firstMessage;

  @override
  State<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends State<VerifyCodeScreen> {
  final _code = TextEditingController();
  late String _message = widget.firstMessage;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.trim().length != 6) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await context.read<AuthService>().verifyGoogleCode(_code.text);
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
      return;
    }
    context.read<SettingsService>().buzz();
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _resend() async {
    final r = await context.read<AuthService>().resendGoogleCode();
    if (!mounted) return;
    setState(() {
      _message = r.message;
      _error = r.ok ? null : r.message;
    });
  }

  Future<void> _cancel() async {
    await context.read<AuthService>().cancelGoogle();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final email = context.read<AuthService>().pendingEmail;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Verify your email')),
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _cancel),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(Icons.mark_email_read_outlined, size: 56, color: context.accent),
            const SizedBox(height: 14),
            Text(
              '${context.tr('We sent a 6-digit code to')} $email',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              '${context.tr('It comes from')} ${AppConstants.supportEmail}. ${context.tr('Check your spam folder too. The code works for 10 minutes.')}',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.appMute, fontSize: 13, height: 1.4),
            ),
            if (_message.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(_message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: context.appMute, fontSize: 13)),
              ),
            const SizedBox(height: 20),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 26, letterSpacing: 10, fontWeight: FontWeight.w700),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (_) => _verify(),
              decoration: InputDecoration(hintText: context.tr('000000'), counterText: ''),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(context.tr(_error!),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.danger, fontSize: 13)),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _verify,
              child: Text(context.tr('Verify')),
            ),
            TextButton(onPressed: _resend, child: Text(context.tr('Send a new code'))),
            TextButton(
              onPressed: _cancel,
              child: Text(context.tr('Cancel'), style: TextStyle(color: context.appMute)),
            ),
          ],
        ),
      ),
    );
  }
}
