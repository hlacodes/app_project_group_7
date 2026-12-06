import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/car_report_model.dart';
import '../services/auth_service.dart';
import '../services/settings_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';
import '../widgets/alert_card.dart';
import 'alert_details_screen.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  bool _inbox = true;

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthService>().me;
    final db = context.watch<SupabaseService>();
    final settings = context.read<SettingsService>();
    if (me == null) return const SizedBox.shrink();

    final incoming = db.alertsFor(me.email);
    final sent = db.reportsBy(me.email);

    if (_inbox && db.unreadFor(me.email) > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) db.markAllRead(me.email);
      });
    }

    final empty = _inbox ? incoming.isEmpty : sent.isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        const ScreenHeader(
          title: 'Alerts',
          subtitle: 'Messages about your car',
        ),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: true, label: Text(context.tr('Sent to you'))),
            ButtonSegment(value: false, label: Text(context.tr('Sent by you'))),
          ],
          selected: {_inbox},
          onSelectionChanged: (s) => setState(() => _inbox = s.first),
        ),
        if (empty)
          Padding(
            padding: const EdgeInsets.only(top: 80),
            child: Column(
              children: [
                Icon(
                  Icons.notifications_none,
                  size: 40,
                  color: context.appMute,
                ),
                const SizedBox(height: 12),
                Text(
                  '${context.tr('No alerts yet.')}\n${context.tr('You will see them here.')}',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.appMute, height: 1.5),
                ),
              ],
            ),
          ),
        if (_inbox)
          for (final a in incoming)
            AlertCard(
              title: '${a.car}: ${context.tr(a.kind)}',
              status: a.hasReply
                  ? 'replied'
                  : a.read
                  ? 'seen'
                  : 'new',
              details: [
                if (a.ver) context.tr('✓ Verified student'),
                if (a.fwd) context.tr('↪ Forwarded: the owner hasn’t replied'),
                if (a.eta != null && !a.hasReply)
                  '${context.tr('In class until')} ${a.eta}',
                if (a.loc.isNotEmpty) a.loc,
              ],
              body: a.text,
              imageBase64: a.imageBase64,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AlertDetailsScreen(alertId: a.id),
                ),
              ),
              actions: a.hasReply
                  ? null
                  : [
                      ElevatedButton(
                        onPressed: () {
                          db.replyAlert(a.id, 'Coming in 5 min');
                          settings.buzz();
                          context.toast('Reply sent');
                        },
                        child: Text(context.tr('5 min')),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          db.replyAlert(a.id, 'Moving it now');
                          settings.buzz();
                          context.toast('Reply sent');
                        },
                        child: Text(context.tr('Moving now')),
                      ),
                    ],
            )
        else
          for (final r in sent) _sentCard(context, db, r),
      ],
    );
  }

  Widget _sentCard(BuildContext context, SupabaseService db, CarReportModel r) {
    final a = db.alertById(r.id);
    final status = a == null
        ? r.status
        : a.hasReply
        ? 'replied'
        : a.fwdTo != null
        ? 'sent to backup'
        : a.rep1
        ? 'repeated'
        : a.eta != null
        ? 'in class'
        : a.read
        ? 'seen'
        : 'sent';
    return AlertCard(
      title: '${r.car}: ${context.tr(r.kind)}',
      status: status,
      statusKind: r.status,
      details: [
        if (r.loc.isNotEmpty) r.loc,
        if (a != null && a.eta != null && !a.hasReply)
          '${context.tr('Owner is in class, will reply at')} ${a.eta}',
        if (a != null && a.hasReply) '${context.tr('Owner')}: ${a.reply}',
      ],
      body: r.text,
      imageBase64: r.imageBase64,
    );
  }
}
