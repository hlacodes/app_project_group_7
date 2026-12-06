import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/settings_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../widgets/alert_card.dart';

class AlertDetailsScreen extends StatefulWidget {
  const AlertDetailsScreen({super.key, required this.alertId});

  final int alertId;

  @override
  State<AlertDetailsScreen> createState() => _AlertDetailsScreenState();
}

class _AlertDetailsScreenState extends State<AlertDetailsScreen> {
  final _reply = TextEditingController();

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  void _send(SupabaseService db, String text) {
    final t = text.trim();
    if (t.isEmpty) return context.toast('Write a reply first');
    db.replyAlert(widget.alertId, t);
    context.read<SettingsService>().buzz();
    _reply.clear();
    FocusScope.of(context).unfocus();
    context.toast('Reply sent');
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<SupabaseService>();
    final a = db.alertById(widget.alertId);
    if (a == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.tr('This alert no longer exists.'))),
      );
    }
    final when = DateTime.fromMillisecondsSinceEpoch(a.ts);
    String two(int n) => n.toString().padLeft(2, '0');

    return Scaffold(
      appBar: AppBar(title: Text(a.car)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text(
            context.tr(a.kind),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            '${when.year}-${two(when.month)}-${two(when.day)}  ${two(when.hour)}:${two(when.minute)}',
            style: TextStyle(color: context.appMute, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (a.ver) _tag(context, '✓ Verified student'),
              if (a.fwd) _tag(context, '↪ Forwarded: the owner hasn’t replied'),
              if (a.eta != null && !a.hasReply)
                _tag(context, '${context.tr('In class until')} ${a.eta}'),
              if (a.loc.isNotEmpty) _tag(context, a.loc),
            ],
          ),
          const SizedBox(height: 14),
          Text(a.text, style: const TextStyle(fontSize: 15, height: 1.4)),
          if (a.imageBase64 != null) ...[
            const SizedBox(height: 14),
            Base64Image(a.imageBase64!, height: 260),
          ],
          const SizedBox(height: 22),
          if (a.hasReply)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: context.cardBox,
              child: Text('${context.tr('You replied')}: ${a.reply}'),
            )
          else ...[
            Text(
              context.tr('Reply'),
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _send(db, 'Coming in 5 min'),
                    child: Text(context.tr('5 min')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _send(db, 'Moving it now'),
                    child: Text(context.tr('Moving now')),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reply,
              maxLength: 120,
              decoration: InputDecoration(
                hintText: context.tr('Or write your own reply'),
                suffixIcon: IconButton(
                  icon: Icon(Icons.send, color: context.accent),
                  onPressed: () => _send(db, _reply.text),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tag(BuildContext context, String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: context.accent.withOpacity(.15),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      context.tr(t),
      style: TextStyle(fontSize: 12, color: context.accent),
    ),
  );
}
