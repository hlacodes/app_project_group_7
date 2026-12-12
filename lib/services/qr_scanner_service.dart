import 'dart:math';

import '../utils/app_constants.dart';
import '../utils/validators.dart';

/// Helpers around car codes and the links stored in QR stickers.
/// (The camera itself lives in widgets/qr_scanner_button.dart.)
class QrScannerService {
  // Matches https://host/c/CODE, safepark://car/CODE and the old #car-CODE links.
  static final _link = RegExp(r'(?:#car-|/c/|://car/)([A-Za-z0-9-]+)', caseSensitive: false);

  String carUrl(String code) => AppConstants.carUrl(code);

  /// New random code for a car, e.g. SP-7KQ4-M2XD. Random (not the plate), so it
  /// can't be guessed, and every car gets a different one.
  static String newCarCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no 0/O/1/I
    final r = Random.secure();
    String part() => List.generate(4, (_) => chars[r.nextInt(chars.length)]).join();
    return 'SP-${part()}-${part()}';
  }

  /// Code from a SafePark link, or '' if [text] is not one.
  static String codeFromLink(String text) {
    final m = _link.firstMatch(text);
    if (m == null) return '';
    final c = Validators.normalizeCode(m.group(1)!);
    return c.length > 20 ? c.substring(0, 20) : c;
  }

  /// Extracts the car code from a scanned link or a plain typed code.
  String codeFromScan(String raw) {
    final fromLink = codeFromLink(raw);
    if (fromLink.isNotEmpty) return fromLink;
    final t = raw.trim();
    if (t.contains('/') || t.contains(':')) return '';
    final c = Validators.normalizeCode(t);
    return c.length > 20 ? c.substring(0, 20) : c;
  }
}
