import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../services/app_config_service.dart';
import '../services/auth_service.dart';
import '../services/deep_link_service.dart';
import '../services/google_maps_service.dart';
import '../services/location_service.dart';
import '../services/settings_service.dart';
import '../utils/app_strings.dart';
import '../services/supabase_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/alert_card.dart';
import '../widgets/car_code_input.dart';
import '../widgets/qr_scanner_button.dart';
import 'car_qr_screen.dart';

/// Two steps in one screen: 1) scan/enter the car code, 2) pick the problem,
/// add a photo (required) and notify the owner.
class ReportCarScreen extends StatefulWidget {
  const ReportCarScreen({super.key, this.onSubmitted});

  /// Called after a report is sent (the shell uses it to open the Alerts tab).
  final VoidCallback? onSubmitted;

  @override
  State<ReportCarScreen> createState() => _ReportCarScreenState();
}

class _ReportCarScreenState extends State<ReportCarScreen> {
  final _code = TextEditingController();
  final _desc = TextEditingController();
  final _loc = TextEditingController();

  bool _problemStep = false;
  String _car = '';
  int _kind = -1;
  String? _photo;
  bool _sending = false;

  late final DeepLinkService _links;

  @override
  void initState() {
    super.initState();
    _links = context.read<DeepLinkService>();
    _links.addListener(_checkLink);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkLink());
  }

  /// A sticker was scanned with the phone camera: jump straight to the problem step.
  void _checkLink() {
    if (!mounted) return;
    final code = _links.take();
    if (code != null) _continue(code);
  }

  @override
  void dispose() {
    _links.removeListener(_checkLink);
    _code.dispose();
    _desc.dispose();
    _loc.dispose();
    super.dispose();
  }

  void _continue([String? scanned]) {
    final c = Validators.normalizeCode(scanned ?? _code.text);
    if (c.isEmpty) {
      context.toast('Enter a car code');
      return;
    }
    context.read<SupabaseService>().addRecent(c);
    setState(() {
      _car = c;
      _kind = -1;
      _photo = null;
      _problemStep = true;
    });
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(context.tr('Take a photo')),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.tr('Choose from gallery')),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 720,
        maxHeight: 720,
        imageQuality: 70,
      );
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() => _photo = base64Encode(bytes));
    } catch (_) {
      if (mounted) context.toast('Couldn’t read that photo');
    }
  }

  Future<void> _send() async {
    final me = context.read<AuthService>().me;
    if (me == null) return context.toast('Please log in first');
    if (_kind < 0) return context.toast('Pick the problem first');
    if (_photo == null)
      return context.toast('Please add a photo of the problem');

    setState(() => _sending = true);
    final res = await context.read<SupabaseService>().submitReport(
      reporter: me,
      car: _car,
      kind: AppConstants.problemKinds[_kind],
      text: _desc.text.trim(),
      loc: _loc.text.trim(),
      imageBase64: _photo!,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (res.error != null) return context.toast(res.error!);

    _desc.clear();
    _loc.clear();
    _code.clear();
    setState(() {
      _problemStep = false;
      _kind = -1;
      _photo = null;
    });
    context.read<SettingsService>().buzz();
    context.toast(
      res.ownerNotified
          ? 'Owner notified'
          : 'Report sent (no registered owner yet)',
    );
    widget.onSubmitted?.call();
  }

  @override
  Widget build(BuildContext context) =>
      _problemStep ? _buildProblem(context) : _buildCode(context);

  // ------------------------------------------------------------- step 1

  Widget _buildCode(BuildContext context) {
    final me = context.watch<AuthService>().me;
    final hour = DateTime.now().hour;
    final greet = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final first = me?.name.split(' ').first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        ScreenHeader(
          title: 'Report a car',
          subtitle: first == null
              ? 'Alert the owner in one tap'
              : '${context.tr(greet)}, $first. ${context.tr('Alert an owner in one tap')}',
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.appCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.appLine),
          ),
          // Flutter can't draw a one-sided colored border together with rounded
          // corners, so the colored left edge is an inner container.
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: Color(0xFFE8A88C), width: 4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.watch<AppConfigService>().bannerTitle,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr(
                    'Scan the sticker on the windshield and the owner is notified instantly.',
                  ),
                  style: TextStyle(
                    color: context.appMute,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                QrScannerButton(onCode: _continue),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: Divider(color: context.appLine)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                context.tr('OR ENTER THE CODE'),
                style: TextStyle(
                  color: context.appMute,
                  fontSize: 12,
                  letterSpacing: .6,
                ),
              ),
            ),
            Expanded(child: Divider(color: context.appLine)),
          ],
        ),
        const SizedBox(height: 12),
        CarCodeInput(controller: _code, onSubmitted: _continue),
        Wrap(
          spacing: 8,
          children: [
            for (final c in [
              AppConstants.demoCarCode,
              ...context.watch<SupabaseService>().recentCodes.where(
                (x) => x != AppConstants.demoCarCode,
              ),
            ])
              ActionChip(
                label: Text(
                  c == AppConstants.demoCarCode ? '${context.tr('Try')} $c' : c,
                ),
                onPressed: () => _continue(c),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _continue,
          child: Text(context.tr('Continue →')),
        ),
        const SizedBox(height: 16),
        _spotButton(context),
      ],
    );
  }

  Widget _spotButton(BuildContext context) {
    final db = context.watch<SupabaseService>();
    final me = context.watch<AuthService>().me;
    final cars = me == null ? const [] : db.carsOf(me.email);
    final spot = db.spot;
    final time = spot == null
        ? ''
        : TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(spot.t))
              .format(context);
    return Column(
      children: [
        Material(
          color: AppColors.clay,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _findMyCarAndSaveLocation,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.my_location, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('Find my car'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          spot == null
                              ? context.tr(
                                  'Save current location & locate your car',
                                )
                              : '${context.tr('Saved')} $time (${spot.lat.toStringAsFixed(4)}, ${spot.lon.toStringAsFixed(4)})',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (spot != null)
                    IconButton(
                      tooltip: context.tr('Open in Google Maps'),
                      icon: const Icon(
                        Icons.directions_walk,
                        color: Colors.white,
                      ),
                      onPressed: _openSpot,
                    ),
                ],
              ),
            ),
          ),
        ),
        if (cars.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.appCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.appLine),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.qr_code_2, size: 18, color: context.accent),
                    const SizedBox(width: 6),
                    Text(
                      context.tr('My Cars & QR Codes'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final car in cars)
                      ActionChip(
                        avatar: const Icon(Icons.qr_code, size: 16),
                        label: Text('${car.name} (${car.code})'),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CarQrScreen(code: car.code),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Captures and saves the current GPS location whenever "Find my car" is clicked
  /// (and syncs it to the user's car record in Supabase), then opens Google Maps if a spot exists.
  Future<void> _findMyCarAndSaveLocation() async {
    final loc = context.read<LocationService>();
    final db = context.read<SupabaseService>();
    final me = context.read<AuthService>().me;
    final previousSpot = db.spot;

    context.toast('Saving current location…');
    final p = await loc.currentPosition();
    if (!mounted) return;
    if (p == null) {
      if (previousSpot != null) {
        await _openSpot();
      } else {
        context.toast('Location permission denied');
      }
      return;
    }

    db.saveSpot(p.latitude, p.longitude, ownerEmail: me?.email);
    context.read<SettingsService>().buzz();
    context.toast(
      'Location saved (${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)})',
    );
    await context.read<GoogleMapsService>().walkTo(p.latitude, p.longitude);
  }

  Future<void> _openSpot() async {
    final s = context.read<SupabaseService>().spot;
    if (s == null) return;
    context.toast('Opening Google Maps…');
    await context.read<GoogleMapsService>().walkTo(s.lat, s.lon);
  }

  // ------------------------------------------------------------- step 2

  Widget _buildProblem(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        InkWell(
          onTap: () => setState(() => _problemStep = false),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.arrow_back),
                const SizedBox(width: 12),
                Text(
                  'Car $_car',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          context.tr('What is the problem?'),
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Text(
          context.tr('Pick the problem, add a photo, then send'),
          style: TextStyle(color: context.appMute, fontSize: 14),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 3.2,
          children: [
            for (var i = 0; i < AppConstants.problemKinds.length; i++)
              _KindChip(
                label: AppConstants.problemKinds[i],
                selected: i == _kind,
                onTap: () => setState(() => _kind = i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _desc,
          maxLength: AppConstants.maxDescription,
          minLines: 3,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: context.tr('Add details (optional)'),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: _loc,
          maxLength: 40,
          decoration: InputDecoration(
            hintText: context.tr('Where? e.g. Gate 3, Lot B'),
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        _photo == null
            ? InkWell(
                onTap: _pickPhoto,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 84,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.appCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: context.appMute.withOpacity(.5)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.photo_camera_outlined, color: context.appMute),
                      const SizedBox(height: 4),
                      Text(
                        context.tr('Add a photo of the problem (required)'),
                        style: TextStyle(color: context.appMute, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              )
            : Stack(
                children: [
                  Base64Image(_photo!, height: 210),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: () => setState(() => _photo = null),
                      child: const CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(0xCC28221F),
                        child: Icon(Icons.close, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _sending ? null : _send,
          icon: const Icon(Icons.send, size: 18),
          label: Text(context.tr('Notify the owner')),
        ),
        const SizedBox(height: 14),
        Text(
          context.tr(
            'Messages are checked automatically. Spam and inappropriate content are blocked.',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: context.appMute, fontSize: 11, height: 1.4),
        ),
      ],
    );
  }
}

class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? context.accent : context.appCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? context.accent : context.appLine,
            ),
          ),
          child: Text(
            context.tr(label),
            style: TextStyle(
              color: selected ? Colors.white : context.appInk,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}
