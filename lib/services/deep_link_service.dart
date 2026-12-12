import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

import 'qr_scanner_service.dart';

/// Listens for SafePark links (QR scanned with the phone camera) and remembers
/// the car code until the Report screen picks it up.
class DeepLinkService extends ChangeNotifier {
  final _links = AppLinks();
  StreamSubscription<Uri>? _sub;
  String? pendingCode;

  Future<void> init() async {
    try {
      _handle(await _links.getInitialLink());
      _sub = _links.uriLinkStream.listen(_handle);
    } catch (e) {
      debugPrint('Deep links unavailable: $e');
    }
  }

  void _handle(Uri? uri) {
    if (uri == null) return;
    final code = QrScannerService.codeFromLink(uri.toString());
    if (code.isEmpty) return;
    pendingCode = code;
    notifyListeners();
  }

  /// Returns the waiting code (once) and clears it.
  String? take() {
    final c = pendingCode;
    pendingCode = null;
    return c;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
