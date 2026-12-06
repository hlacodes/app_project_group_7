import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../models/car_report_model.dart';
import '../services/app_config_service.dart';
import '../services/auth_service.dart';
import '../services/google_maps_service.dart';
import '../services/location_service.dart';
import '../services/qr_scanner_service.dart';
import '../services/settings_service.dart';
import '../services/supabase_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';
import '../widgets/confirm_dialog.dart';

/// QR generator for each car: switch between cars, preview, share as image,
/// print a sticker, copy link, save/view parked location, or regenerate code.
/// Adapts automatically to both portrait and landscape orientations.
class CarQrScreen extends StatefulWidget {
  const CarQrScreen({super.key, required this.code});

  final String code;

  @override
  State<CarQrScreen> createState() => _CarQrScreenState();
}

class _CarQrScreenState extends State<CarQrScreen> {
  late String _code = widget.code;
  bool _busy = false;

  /// High-resolution PNG with a white quiet zone, so it scans reliably when printed.
  Future<Uint8List> _png(String data) async {
    const qrSize = 1024.0;
    const margin = 88.0;
    const total = qrSize + margin * 2;
    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.M,
      gapless: true,
      eyeStyle: const QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: Colors.black,
      ),
      dataModuleStyle: const QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: Colors.black,
      ),
    );
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, total, total));
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, total, total),
      Paint()..color = Colors.white,
    );
    canvas.translate(margin, margin);
    painter.paint(canvas, const Size(qrSize, qrSize));
    final image = await recorder.endRecording().toImage(
      total.toInt(),
      total.toInt(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }

  Future<void> _share(String url, String name) async {
    setState(() => _busy = true);
    try {
      final png = await _png(url);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/safepark_$_code.png');
      await file.writeAsBytes(png);
      await Share.shareXFiles([
        XFile(file.path, mimeType: 'image/png'),
      ], text: 'SafePark QR for $name');
    } catch (_) {
      if (mounted) context.toast('Could not create the image');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _print(String url, String name) async {
    setState(() => _busy = true);
    try {
      final png = await _png(url);
      final appName = context.read<AppConfigService>().appName;
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a6,
          build: (_) => pw.Center(
            child: pw.Column(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Text(
                  appName,
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  'Blocking this car? Scan to alert the owner.',
                  style: const pw.TextStyle(fontSize: 11),
                ),
                pw.SizedBox(height: 14),
                pw.Image(pw.MemoryImage(png), width: 220, height: 220),
                pw.SizedBox(height: 10),
                pw.Text(
                  _code,
                  style: pw.TextStyle(font: pw.Font.courier(), fontSize: 14),
                ),
                pw.Text(name, style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          ),
        ),
      );
      await Printing.layoutPdf(
        onLayout: (_) async => doc.save(),
        name: 'SafePark $_code',
      );
    } catch (_) {
      if (mounted) context.toast('Could not print');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _saveCurrentCarLocation(CarModel car) async {
    final loc = context.read<LocationService>();
    final db = context.read<SupabaseService>();
    context.toast('Saving current location…');
    final p = await loc.currentPosition();
    if (!mounted) return;
    if (p == null) {
      context.toast('Location permission denied');
      return;
    }
    db.saveCarSpot(car.code, p.latitude, p.longitude);
    context.read<SettingsService>().buzz();
    context.toast('Parking spot saved');
  }

  Future<void> _regenerate() async {
    final yes = await confirmBox(
      context,
      title: 'Regenerate QR',
      message: 'The old sticker will stop working. You will need to print the new one.',
    );
    if (!yes || !mounted) return;
    setState(() => _busy = true);
    final r = await context.read<SupabaseService>().regenerateCar(_code);
    if (!mounted) return;
    setState(() => _busy = false);
    if (r.car == null) {
      return context.toast(
        r.error ?? 'Could not create a unique code. Try again.',
      );
    }
    context.read<SettingsService>().buzz();
    setState(() => _code = r.car!.code);
    context.toast('New QR code created');
  }

  Widget _buildCarSwitcher(List<CarModel> cars) {
    if (cars.length <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final item in cars)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(item.name),
                  selected: item.code == _code,
                  onSelected: (_) => setState(() => _code = item.code),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQrCard(CarModel car, String url, double size) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          car.name,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          car.code,
          style: TextStyle(
            color: context.appMute,
            fontFamily: 'monospace',
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(color: Color(0x22000000), blurRadius: 16),
            ],
          ),
          child: QrImageView(
            data: url,
            version: QrVersions.auto,
            size: size,
            errorCorrectionLevel: QrErrorCorrectLevel.M,
            backgroundColor: Colors.white,
            padding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildActions(CarModel car, String url) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr(
            'Each car has its own code. Stick this on the windshield: anyone who scans it can alert you without seeing your details.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.appMute, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _busy ? null : () => _saveCurrentCarLocation(car),
          icon: const Icon(Icons.my_location),
          label: Text(
            car.hasSpot
                ? '${context.tr('Update parked location')} (${car.parkedLat!.toStringAsFixed(4)}, ${car.parkedLon!.toStringAsFixed(4)})'
                : context.tr('Save current location for this car'),
          ),
        ),
        if (car.hasSpot) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.read<GoogleMapsService>().walkTo(
              car.parkedLat!,
              car.parkedLon!,
            ),
            icon: const Icon(Icons.directions_walk),
            label: Text(context.tr('Find my car')),
          ),
        ],
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _busy ? null : () => _print(url, car.name),
          icon: const Icon(Icons.print_outlined),
          label: Text(context.tr('Print sticker')),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _share(url, car.name),
          icon: const Icon(Icons.ios_share),
          label: Text(context.tr('Share image')),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (context.mounted) context.toast('Link copied');
          },
          icon: const Icon(Icons.link),
          label: Text(context.tr('Copy link')),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: _busy ? null : _regenerate,
          icon: const Icon(Icons.refresh),
          label: Text(context.tr('Regenerate QR')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final db = context.watch<SupabaseService>();
    final me = context.watch<AuthService>().me;
    final qr = context.read<QrScannerService>();
    final allCars = me == null ? <CarModel>[] : db.carsOf(me.email);
    final car = db.carByCode(_code);

    if (car == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.tr('This car no longer exists.'))),
      );
    }
    final url = qr.carUrl(car.code);

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('QR & print'))),
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            if (orientation == Orientation.landscape) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildCarSwitcher(allCars),
                            _buildQrCard(car, url, 200),
                          ],
                        ),
                      ),
                    ),
                    const VerticalDivider(width: 24),
                    Expanded(
                      child: SingleChildScrollView(
                        child: _buildActions(car, url),
                      ),
                    ),
                  ],
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                _buildCarSwitcher(allCars),
                Center(child: _buildQrCard(car, url, 260)),
                const SizedBox(height: 14),
                _buildActions(car, url),
              ],
            );
          },
        ),
      ),
    );
  }
}
