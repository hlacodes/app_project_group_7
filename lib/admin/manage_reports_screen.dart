import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/data_service.dart';
import '../utils/app_theme.dart';
import '../widgets/alert_card.dart';
import '../utils/app_strings.dart';

class ManageReportsScreen extends StatelessWidget {
  const ManageReportsScreen({super.key});

  String _csv(DataService db) {
    String q(Object? s) => '"${(s ?? '').toString().replaceAll('"', '""')}"';
    final rows = db.reports
        .map((r) => [r.id, r.car, r.kind, r.loc, r.user, r.status, r.text].map(q).join(','));
    return ['id,car,kind,loc,user,status,text', ...rows].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataService>();
    final reports = db.reports;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Reports')),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _csv(db)));
              if (context.mounted) context.toast('CSV copied to clipboard');
            },
            child: Text(context.tr('Copy CSV')),
          ),
        ],
      ),
      body: reports.isEmpty
          ? Center(
              child: Text(context.tr('No reports yet.'), style: TextStyle(color: context.appMute)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
              children: [
                for (final r in reports)
                  AlertCard(
                    title: '${r.car}: ${r.kind}',
                    status: r.status,
                    statusKind: r.status,
                    details: [r.user, if (r.loc.isNotEmpty) r.loc],
                    body: r.text,
                    imageBase64: r.imageBase64,
                    actions: r.status == 'open'
                        ? [
                            ElevatedButton(
                              onPressed: () => db.resolveReport(r.id),
                              child: Text(context.tr('Mark resolved')),
                            ),
                            OutlinedButton(
                              onPressed: () => db.blockUser(r.user),
                              child: Text(context.tr('Block user')),
                            ),
                          ]
                        : null,
                  ),
              ],
            ),
    );
  }
}
