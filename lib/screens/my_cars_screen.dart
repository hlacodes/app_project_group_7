import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../services/qr_scanner_service.dart';
import '../services/settings_service.dart';
import '../utils/app_theme.dart';
import 'car_qr_screen.dart';
import '../utils/app_strings.dart';

/// All my cars with a QR code each. Add a car to generate its own new QR.
class MyCarsScreen extends StatefulWidget {
  const MyCarsScreen({super.key});

  @override
  State<MyCarsScreen> createState() => _MyCarsScreenState();
}

class _MyCarsScreenState extends State<MyCarsScreen> {
  final _plate = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _plate.dispose();
    super.dispose();
  }

  Future<void> _add(String email) async {
    final plate = _plate.text.trim();
    if (plate.isEmpty) return context.toast('Enter your plate number');
    setState(() => _busy = true);
    final r = await context.read<DataService>().createCar(email, plate);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.car == null) return context.toast(r.error ?? 'Could not save the car online');
    _plate.clear();
    context.read<SettingsService>().buzz();
    context.toast('New QR code created');
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CarQrScreen(code: r.car!.code)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthService>().me;
    final db = context.watch<DataService>();
    final qr = context.read<QrScannerService>();
    if (me == null) return const Scaffold(body: SizedBox.shrink());
    final cars = db.carsOf(me.email);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('My cars & QR codes'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
        children: [
          Text(context.tr('Every car gets its own QR code. Stick it on the windshield so people can alert you.'),
              style: TextStyle(color: context.appMute, height: 1.4)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _plate,
                maxLength: 24,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _add(me.email),
                decoration: InputDecoration(hintText: context.tr('Plate number'), counterText: ''),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 110,
              child: ElevatedButton(
                onPressed: _busy ? null : () => _add(me.email),
                child: Text(context.tr('Create QR')),
              ),
            ),
          ]),
          if (cars.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Text(context.tr('No cars yet.'), style: TextStyle(color: context.appMute)),
              ),
            ),
          for (final c in cars)
            Container(
              margin: const EdgeInsets.only(top: 12),
              decoration: context.cardBox,
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: Container(
                  color: Colors.white,
                  child: QrImageView(
                    data: qr.carUrl(c.code),
                    size: 72,
                    padding: const EdgeInsets.all(4),
                    backgroundColor: Colors.white,
                  ),
                ),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(c.code, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CarQrScreen(code: c.code)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
