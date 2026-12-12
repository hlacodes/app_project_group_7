import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'screens/alerts_screen.dart';
import 'screens/emergency_screen.dart';
import 'screens/nearby_screen.dart';
import 'screens/pricing_screen.dart';
import 'screens/report_car_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/app_config_service.dart';
import 'services/auth_service.dart';
import 'services/deep_link_service.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';
import 'services/data_service.dart';
import 'utils/app_strings.dart';
import 'utils/app_theme.dart';
import 'widgets/ai_assistant_button.dart';
import 'widgets/bottom_navigation.dart';

class SafeParkApp extends StatelessWidget {
  const SafeParkApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    final auth = context.watch<AuthService>();
    final settings = context.watch<SettingsService>();
    final cfg = context.watch<AppConfigService>();
    return MaterialApp(
      title: cfg.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(cfg.accent),
      darkTheme: AppTheme.dark(cfg.accent),
      themeMode: theme.mode,
      // English / Arabic (Arabic switches the whole app to right-to-left).
      locale: Locale(settings.ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Content keeps a readable width, so landscape and tablets look right.
      builder: (context, child) => LangScope(
        ar: settings.ar,
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
      // Logging in/out swaps this widget; pushed auth routes are popped by the screens.
      home: auth.isLoggedIn ? const HomeShell() : const WelcomeScreen(),
    );
  }
}

/// Logged-in area: five tabs, floating AI button, settings, theme and log out.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _visited = <int>{0};
  late final DataService _db;
  late final SettingsService _settings;
  late final DeepLinkService _links;
  Timer? _timer;
  int _lastUnread = 0;

  @override
  void initState() {
    super.initState();
    _db = context.read<DataService>();
    _settings = context.read<SettingsService>();
    final me = context.read<AuthService>().me;
    _lastUnread = me == null ? 0 : _db.unreadFor(me.email);
    _db.addListener(_onData);
    _links = context.read<DeepLinkService>();
    _links.addListener(_onLink);
    if (me != null) _db.syncRemote(me.email);
    // Every 15 s: repeat unanswered alerts, forward to the backup contact later.
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _db.removeListener(_onData);
    _links.removeListener(_onLink);
    super.dispose();
  }

  String _t(String s) => _settings.ar ? (kAr[s] ?? s) : s;

  /// A car QR was opened from outside the app: show the Report tab.
  void _onLink() {
    if (mounted) _go(0);
  }

  Future<void> _tick() async {
    final me = context.read<AuthService>().me;
    if (me == null) return;
    await _db.syncRemote(me.email);
    if (!mounted) return;
    final repeated = _db.escalate(_settings.esc, me.email);
    if (repeated.isNotEmpty && mounted) {
      _settings.buzz();
      context.toast('${_t('Reminder')}: ${repeated.first.car} ${_t('needs you')}');
    }
  }

  /// Local notification when a new (or repeated) alert for one of my cars arrives.
  void _onData() {
    if (!mounted) return;
    final me = context.read<AuthService>().me;
    if (me == null) return;
    final unread = _db.unreadFor(me.email);
    if (unread > _lastUnread && _settings.notif && !_settings.inQuietHours) {
      final a = _db.alertsFor(me.email).where((x) => !x.read).firstOrNull;
      context.read<NotificationService>().show(
            _t('Car alert'),
            a == null ? _t('Someone needs you at your car.') : '${a.car}: ${_t(a.kind)}',
          );
    }
    _lastUnread = unread;
  }

  void _go(int i) => setState(() {
        _index = i;
        _visited.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthService>().me;
    final db = context.watch<DataService>();
    final cfg = context.watch<AppConfigService>();
    final badge = me == null ? 0 : db.unreadFor(me.email);

    final pages = <Widget>[
      ReportCarScreen(onSubmitted: () => _go(1)),
      const AlertsScreen(),
      const EmergencyScreen(),
      const NearbyScreen(),
      const PricingScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(cfg.appName),
        actions: [
          IconButton(
            tooltip: context.tr('Settings'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        // Tabs are built on first visit (Nearby asks for location only when opened).
        children: [
          for (var i = 0; i < pages.length; i++)
            _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
        ],
      ),
      floatingActionButton: const AiAssistantButton(),
      bottomNavigationBar: AppBottomNavigation(
        currentIndex: _index,
        alertsBadge: badge,
        onTap: _go,
      ),
    );
  }
}
