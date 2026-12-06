class NearbyPlaceModel {
  const NearbyPlaceModel({required this.name, required this.query});

  /// Label shown on the card.
  final String name;

  /// Text sent to Google Maps search.
  final String query;
}
