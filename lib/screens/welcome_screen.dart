import 'package:flutter/material.dart';

import '../admin/admin_login_screen.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../services/app_config_service.dart';
import 'package:provider/provider.dart';
import '../utils/app_theme.dart';
import 'login_screen.dart';
import '../utils/app_strings.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _pick(BuildContext context, String role) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => LoginScreen(role: role)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
                24, MediaQuery.of(context).padding.top + 56, 24, 54),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [context.accentDark, context.accent, context.accentDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Text(context.tr('Hello there!'),
                    style: TextStyle(
                        color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${context.tr('Welcome to')} ${context.watch<AppConfigService>().appName}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14)),
              ],
            ),
          ),
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('Who is parking today?'),
                          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text(context.tr('Pick one to get started.'),
                          style: TextStyle(color: context.appMute)),
                      const SizedBox(height: 8),
                      _RoleButton(
                        color: context.accent,
                        title: "I'm a student",
                        subtitle: 'Sign in with your university email',
                        onTap: () => _pick(context, 'student'),
                      ),
                      _RoleButton(
                        color: AppColors.clay,
                        title: "I'm not a student",
                        subtitle: 'Staff, visitors and guests',
                        onTap: () => _pick(context, 'guest'),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
                          ),
                          child: Text(context.tr('Admin login'),
                              style: TextStyle(color: context.appMute)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleButton extends StatelessWidget {
  const _RoleButton({
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(20),
        elevation: 3,
        shadowColor: Colors.black26,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr(title),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(context.tr(subtitle),
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
