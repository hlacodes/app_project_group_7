import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import 'admin_dashboard_screen.dart';
import '../utils/app_strings.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _login() {
    if (context.read<AuthService>().adminLogin(_email.text, _password.text)) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
      );
    } else {
      setState(() => _error = 'Wrong email or password. Check the demo access below.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                  24, MediaQuery.of(context).padding.top + 40, 24, 50),
              color: context.accentDark,
              child: Column(children: [
                Icon(Icons.shield_outlined, color: Colors.white, size: 40),
                SizedBox(height: 12),
                Text(context.tr('Admin'),
                    style: TextStyle(
                        color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
                SizedBox(height: 4),
                Text(context.tr('Manage reports and users.'), style: TextStyle(color: Colors.white70)),
              ]),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('Admin login'),
                        style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                    Text(context.tr('For university staff only.'), style: TextStyle(color: context.appMute)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                          hintText: context.tr('Admin email'), prefixIcon: Icon(Icons.mail_outline)),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _password,
                      obscureText: true,
                      onSubmitted: (_) => _login(),
                      decoration: InputDecoration(
                          hintText: context.tr('Password'), prefixIcon: Icon(Icons.lock_outline)),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(_error!,
                            style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                      ),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: _login, child: Text(context.tr('Log in as admin'))),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.tr('← Back'), style: TextStyle(color: context.appMute)),
                      ),
                    ),
                    Center(
                      child: Text(
                        'Demo access: ${AppConstants.adminEmail} / ${AppConstants.adminPassword}',
                        style: TextStyle(color: context.appMute, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
