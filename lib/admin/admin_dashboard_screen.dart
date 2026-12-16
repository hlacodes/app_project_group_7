import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/data_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';
import 'edit_app_screen.dart';
import 'manage_reports_screen.dart';
import 'manage_users_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _showHot = false;

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataService>();
    final hot = db.hotspots();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Admin'))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const ScreenHeader(
            title: 'Dashboard',
            subtitle: 'Review reports and manage students.',
          ),
          Row(children: [
            _Stat(value: db.countStatus('open'), label: 'Open'),
            const SizedBox(width: 8),
            _Stat(value: db.countStatus('resolved'), label: 'Resolved'),
            const SizedBox(width: 8),
            _Stat(value: db.blockedUsers, label: 'Blocked users'),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: db.reportsCsv()));
                  if (context.mounted) context.toast('CSV copied to clipboard');
                },
                child: Text(context.tr('Copy CSV')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _showHot = !_showHot),
                child: Text(context.tr('Hotspots')),
              ),
            ),
          ]),
          if (_showHot)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: context.cardBox,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('Hotspots'), style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                if (hot.isEmpty)
                  Text(context.tr('No locations tagged yet.'),
                      style: TextStyle(color: context.appMute, fontSize: 13)),
                for (final h in hot)
                  Text('${h.key}: ${h.value} ${context.tr(h.value > 1 ? 'reports' : 'report')}',
                      style: TextStyle(color: context.appMute, fontSize: 13)),
              ]),
            ),
          const SizedBox(height: 16),
          _NavTile(
            icon: Icons.report_gmailerrorred_outlined,
            title: 'Manage reports',
            subtitle: '${db.reports.length} ${context.tr('total')}',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManageReportsScreen()),
            ),
          ),
          _NavTile(
            icon: Icons.people_outline,
            title: 'Manage users',
            subtitle: '${db.users.length} ${context.tr('accounts')}',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ManageUsersScreen()),
            ),
          ),
          _NavTile(
            icon: Icons.palette_outlined,
            title: 'Edit the app',
            subtitle: 'Design, emergency numbers, places, pricing',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EditAppScreen()),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.tr('← Leave admin'), style: TextStyle(color: context.appMute)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: context.cardBox,
        child: Column(children: [
          Text('$value', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Text(context.tr(label), style: TextStyle(color: context.appMute, fontSize: 11)),
        ]),
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: context.cardBox,
      child: ListTile(
        leading: Icon(icon),
        title: Text(context.tr(title), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(context.tr(subtitle)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
