import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/data_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_theme.dart';
import '../widgets/alert_card.dart';
import '../utils/app_strings.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  late final TextEditingController _domain;

  @override
  void initState() {
    super.initState();
    _domain = TextEditingController(text: context.read<DataService>().domain);
  }

  @override
  void dispose() {
    _domain.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(DataService db, String email) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.tr('Delete account')),
        content: Text('Delete $email and all of their data? This can’t be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(context.tr('No'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Yes'), style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (yes == true) db.deleteUser(email);
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<DataService>();
    final students = db.users.where((u) => u.isStudent).toList();
    final guests = db.users.where((u) => !u.isStudent).toList();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Users'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        children: [
          Text(context.tr('Student verification'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Container(
            decoration: context.cardBox,
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Row(children: [
                Expanded(child: Text(context.tr('University domain'))),
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _domain,
                    autocorrect: false,
                    decoration: const InputDecoration(isDense: true),
                    onSubmitted: db.setDomain,
                    onEditingComplete: () => db.setDomain(_domain.text),
                  ),
                ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(context.tr('Only verified students can report')),
                value: db.verifiedOnly,
                activeColor: context.accent,
                onChanged: db.setVerifiedOnly,
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Text('${context.tr('Students')} (${students.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          if (students.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Text(context.tr('No students yet.'), style: TextStyle(color: context.appMute)),
            ),
          for (final u in students)
            Builder(builder: (_) {
              final v = u.isVerified(db.domain);
              return AlertCard(
                title: u.name,
                status: v ? 'verified' : 'not verified',
                statusKind: v ? 'resolved' : 'blocked',
                details: [u.email],
                actions: [
                  v
                      ? OutlinedButton(
                          onPressed: () => db.setVerified(u.email, false),
                          child: Text(context.tr('Remove verification')))
                      : ElevatedButton(
                          onPressed: () => db.setVerified(u.email, true),
                          child: Text(context.tr('Verify student'))),
                  OutlinedButton(
                    onPressed: () => _confirmDelete(db, u.email),
                    child: Text(context.tr('Delete'),
                        style: TextStyle(color: AppColors.danger)),
                  ),
                ],
              );
            }),
          if (guests.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('${context.tr('Guests')} (${guests.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            for (final u in guests)
              AlertCard(
                title: u.name,
                status: 'guest',
                details: [u.email],
                actions: [
                  OutlinedButton(
                    onPressed: () => _confirmDelete(db, u.email),
                    child: Text(context.tr('Delete'),
                        style: TextStyle(color: AppColors.danger)),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
