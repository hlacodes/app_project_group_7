import 'package:url_launcher/url_launcher.dart';

class GoogleMapsService {
  Future<bool> _open(String url) =>
      launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

  /// Search for [query] around a position.
  Future<bool> searchNear(String query, double lat, double lon) => _open(
      'https://www.google.com/maps/search/${Uri.encodeComponent(query)}/@$lat,$lon,15z');

  /// Search without a position (used when location is denied).
  Future<bool> search(String query) => _open(
      'https://www.google.com/maps/search/${Uri.encodeComponent(query)}');

  Future<bool> walkTo(double lat, double lon) => _open(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lon&travelmode=walking');

  Future<bool> call(String number) => launchUrl(
      Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[^\d+]'), '')));
}
