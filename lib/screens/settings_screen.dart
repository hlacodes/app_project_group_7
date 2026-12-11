import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/class_slot_model.dart';
import '../services/ai_assistant_service.dart';
import '../services/app_config_service.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/qr_scanner_service.dart';
import '../services/settings_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';
import '../widgets/confirm_dialog.dart';
import 'car_qr_screen.dart';

const _days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _defaultSchedMsg =
      'The AI reads your timetable and sets your class times. During class, reporters see “in class, will reply at …”.';

  final _plate = TextEditingController();
  late final TextEditingController _backup;
  bool _showPriv = false;
  String _schedMsg = _defaultSchedMsg;
  int _day = 1;
  String? _from;
  String? _to;

  @override
  void initState() {
    super.initState();
    final me = context.read<AuthService>().me;
    _backup = TextEditingController(
      text:
          me == null ? '' : context.read<SupabaseService>().backupOf(me.email),
    );
  }

  @override
  void dispose() {
    _plate.dispose();
    _backup.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ helpers

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 22, 6, 8),
        child: Text(
          context.tr(t).toUpperCase(),
          style: TextStyle(
            color: context.appMute,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: .6,
          ),
        ),
      );

  Widget _card(List<Widget> rows) => Container(
        decoration: context.cardBox,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) Divider(height: 1, color: context.appLine),
              rows[i],
            ],
          ],
        ),
      );

  Widget _switch(String title, bool value, ValueChanged<bool> onChanged) =>
      SwitchListTile(
        title: Text(context.tr(title)),
        value: value,
        activeColor: context.accent,
        onChanged: onChanged,
      );

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  TimeOfDay _parse(String hm) {
    final p = hm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  Future<String?> _pickTime(String? current) async {
    final t = await showTimePicker(
      context: context,
      initialTime: current == null
          ? const TimeOfDay(hour: 8, minute: 0)
          : _parse(current),
    );
    return t == null ? null : _fmt(t);
  }

  // ------------------------------------------------------------ actions

  Future<void> _addCar(String me) async {
    final plate = _plate.text.trim();
    if (plate.isEmpty) return context.toast('Enter your plate number');
    final r = await context.read<SupabaseService>().createCar(me, plate);
    if (!mounted) return;
    if (r.error != null || r.car == null)
      return context.toast(r.error ?? 'Could not save the car online');
    _plate.clear();
    context.read<SettingsService>().buzz();
    context.toast('New QR code created');
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CarQrScreen(code: r.car!.code)));
  }

  void _addClass(String email) {
    final f = _from, t = _to;
    if (f == null || t == null || f.compareTo(t) >= 0)
      return context.toast('Check the times');
    context.read<SupabaseService>().addClass(
          email,
          ClassSlot(day: _day, start: f, end: t),
        );
    setState(() {
      _from = null;
      _to = null;
    });
    context.toast('Class added');
  }

  Future<void> _readSchedule(String email) async {
    final db = context.read<SupabaseService>();
    final ai = context.read<AiAssistantService>();
    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1400,
      maxHeight: 1400,
      imageQuality: 80,
    );
    if (x == null) return;
    setState(() => _schedMsg = 'Reading your timetable…');
    try {
      final b64 = base64Encode(await x.readAsBytes());
      final list = await ai.readTimetable(b64);
      db.setClasses(email, ClassSchedule(on: true, list: list));
      if (!mounted) return;
      setState(() => _schedMsg = _defaultSchedMsg);
      context.toast(
        '${context.tr('Found')} ${list.length} ${context.tr('classes')}',
      );
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _schedMsg =
            'Couldn’t read the timetable. Use a clear photo and make sure the AI service is connected.',
      );
    }
  }

  Future<void> _logout() async {
    final yes = await confirmBox(
      context,
      title: 'Log out',
      message: 'Are you sure you want to log out?',
    );
    if (!yes || !mounted) return;
    final auth = context.read<AuthService>();
    Navigator.of(context).popUntil((r) => r.isFirst);
    await auth.logout();
  }

  Future<void> _reset() async {
    final yes = await confirmBox(
      context,
      title: 'Reset data',
      message:
          'Are you sure you want to reset data? Everything will be erased.',
    );
    if (!yes || !mounted) return;
    final db = context.read<SupabaseService>();
    final auth = context.read<AuthService>();
    final settings = context.read<SettingsService>();
    final theme = context.read<ThemeController>();
    final cfg = context.read<AppConfigService>();
    Navigator.of(context).popUntil((r) => r.isFirst);
    await db.wipe();
    settings.reload();
    theme.reload();
    cfg.reload();
    await auth.logout();
  }

  Future<void> _deleteAccount() async {
    final yes = await confirmBox(
      context,
      title: 'Delete account',
      message:
          'Are you sure you want to delete your account? This can\'t be undone.',
    );
    if (!yes || !mounted) return;
    final auth = context.read<AuthService>();
    final r = await auth.sendDeleteCode();
    if (!mounted) return;
    if (!r.ok) return context.toast(r.message);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _DeleteCodeDialog(hint: r.message, auth: auth),
    );
    if (ok != true || !mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await auth.deleteAccount();
  }

  // -------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final db = context.watch<SupabaseService>();
    final settings = context.watch<SettingsService>();
    final theme = context.watch<ThemeController>();
    final me = auth.me;

    if (me == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }

    final cars = db.carsOf(me.email);
    final cls = db.classOf(me.email);
    final status = me.isVerified(db.domain)
        ? 'Verified student'
        : me.isStudent
            ? 'Student'
            : 'Guest';

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
        children: [
          Text(
            '${me.name} · ${me.email} · ${context.tr(status)}',
            style: TextStyle(color: context.appMute, fontSize: 14),
          ),

          // ---- Look & feel
          _label('Look & feel'),
          _card([
            _switch('Dark mode', theme.isDark, (_) => theme.toggle()),
            ListTile(
              title: Text(context.tr('Language · اللغة')),
              trailing: SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(value: false, label: Text(context.tr('EN'))),
                  ButtonSegment(value: true, label: Text(context.tr('عربي'))),
                ],
                selected: {settings.ar},
                onSelectionChanged: (s) {
                  settings.setArabic(s.first);
                  settings.buzz();
                },
              ),
            ),
            _switch('Haptics', settings.haptic, settings.setHaptic),
          ]),

          // ---- Notifications
          _label('Notifications'),
          _card([
            _switch('Alerts for my cars', settings.notif, (v) {
              settings.setNotif(v);
              if (v) context.read<NotificationService>().requestPermission();
            }),
            _switch('Quiet hours', settings.quiet, settings.setQuiet),
            ListTile(
              title: Text(context.tr('From / to')),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(72, 36),
                    ),
                    onPressed: () async {
                      final t = await _pickTime(settings.quietFrom);
                      if (t != null) settings.setQuietFrom(t);
                    },
                    child: Text(settings.quietFrom),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(72, 36),
                    ),
                    onPressed: () async {
                      final t = await _pickTime(settings.quietTo);
                      if (t != null) settings.setQuietTo(t);
                    },
                    child: Text(settings.quietTo),
                  ),
                ],
              ),
            ),
          ]),

          // ---- My cars
          _label('My cars'),
          _card([
            if (cars.isEmpty)
              ListTile(
                title: Text(
                  context.tr('No cars yet.'),
                  style: TextStyle(color: context.appMute),
                ),
              ),
            for (final c in cars)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                c.code,
                                style: TextStyle(
                                  color: context.appMute,
                                  fontFamily: 'monospace',
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: context.tr('Remove'),
                          icon: const Icon(
                            Icons.close,
                            color: AppColors.danger,
                          ),
                          onPressed: () => db.removeCar(c.code),
                        ),
                      ],
                    ),
                    QrImageView(
                      data: context.read<QrScannerService>().carUrl(c.code),
                      size: 150,
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.all(10),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.qr_code_2),
                      label: Text(context.tr('QR & print')),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => CarQrScreen(code: c.code),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _plate,
                      maxLength: 24,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: context.tr('Plate number'),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 80,
                    child: ElevatedButton(
                      onPressed: () => _addCar(me.email),
                      child: Text(context.tr('Add')),
                    ),
                  ),
                ],
              ),
            ),
          ]),

          // ---- Class schedule
          _label('Class schedule'),
          _card([
            _switch('Class mode', cls.on, (v) {
              db.setClassMode(me.email, v);
              context.toast(v ? 'Class mode on' : 'Class mode off');
            }),
            for (var i = 0; i < cls.list.length; i++)
              ListTile(
                title: Text(
                  '${context.tr(_days[cls.list[i].day])} ${cls.list[i].start}–${cls.list[i].end}',
                ),
                trailing: IconButton(
                  tooltip: context.tr('Remove'),
                  icon: const Icon(Icons.close, color: AppColors.danger),
                  onPressed: () => db.removeClass(me.email, i),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  DropdownButton<int>(
                    value: _day,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (var d = 0; d < 7; d++)
                        DropdownMenuItem(
                          value: d,
                          child: Text(context.tr(_days[d])),
                        ),
                    ],
                    onChanged: (v) => setState(() => _day = v ?? 1),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final t = await _pickTime(_from);
                        if (t != null) setState(() => _from = t);
                      },
                      child: Text(_from ?? context.tr('Start')),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final t = await _pickTime(_to);
                        if (t != null) setState(() => _to = t);
                      },
                      child: Text(_to ?? context.tr('End')),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 64,
                    child: ElevatedButton(
                      onPressed: () => _addClass(me.email),
                      child: Text(context.tr('Add')),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton(
                    onPressed: () => _readSchedule(me.email),
                    child: Text(context.tr('Upload timetable photo')),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(_schedMsg),
                    style: TextStyle(
                      color: context.appMute,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ]),

          // ---- If I don't reply
          _label('If I don’t reply'),
          _card([
            ListTile(
              title: Text(context.tr('Repeat after (min)')),
              trailing: SizedBox(
                width: 70,
                child: TextFormField(
                  initialValue: '${settings.esc}',
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(isDense: true),
                  onChanged: (v) {
                    final n = int.tryParse(v);
                    if (n != null && n > 0) settings.setEsc(n);
                  },
                ),
              ),
            ),
            ListTile(
              title: Text(context.tr('Backup contact')),
              trailing: SizedBox(
                width: 170,
                child: TextField(
                  controller: _backup,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.tr('friend@mail.com'),
                  ),
                  onChanged: (v) => db.setBackup(me.email, v),
                  onSubmitted: (_) => context.toast('Backup contact saved'),
                ),
              ),
            ),
          ]),

          // ---- Privacy & data
          _label('Privacy & data'),
          _card([
            ListTile(
              title: Text(context.tr('Terms & Privacy')),
              trailing: Icon(
                _showPriv ? Icons.expand_less : Icons.chevron_right,
              ),
              onTap: () => setState(() => _showPriv = !_showPriv),
            ),
            if (_showPriv)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Text(
                  context.tr(
                    'Reporters never see owner details, and owners never see who reported. Only admins can see report emails. This demo stores data on your device only.',
                  ),
                  style: TextStyle(
                    color: context.appMute,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ListTile(
              title: Text(
                context.tr('Delete my account'),
                style: const TextStyle(color: AppColors.danger),
              ),
              onTap: _deleteAccount,
            ),
          ]),

          // ---- App
          _label('App'),
          _card([
            ListTile(
              title: Text(
                context.tr('Reset all app data'),
                style: const TextStyle(color: AppColors.danger),
              ),
              onTap: _reset,
            ),
          ]),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _logout,
            child: Text(context.tr('Log out')),
          ),
        ],
      ),
    );
  }
}

class _DeleteCodeDialog extends StatefulWidget {
  const _DeleteCodeDialog({required this.hint, required this.auth});

  final String hint;
  final AuthService auth;

  @override
  State<_DeleteCodeDialog> createState() => _DeleteCodeDialogState();
}

class _DeleteCodeDialogState extends State<_DeleteCodeDialog> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _busy = true);
    final ok = await widget.auth.verifyDeleteCode(_code.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = 'Wrong code. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr('Confirm by email')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(
              'To delete your account, enter the code sent to your email.',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.hint,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, letterSpacing: 6),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              hintText: context.tr('000000'),
              counterText: '',
            ),
          ),
          if (_error != null)
            Text(
              context.tr(_error!),
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('Cancel')),
        ),
        TextButton(
          onPressed: _busy ? null : _confirm,
          child: Text(
            context.tr('Delete account'),
            style: TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    );
  }
}
