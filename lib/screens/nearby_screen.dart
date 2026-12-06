import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../models/nearby_place_model.dart';
import '../services/app_config_service.dart';
import '../services/google_maps_service.dart';
import '../services/location_service.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';
import '../widgets/nearby_place_card.dart';
import '../utils/app_strings.dart';

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  bool _loading = true;
  Position? _pos;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  Future<void> _locate() async {
    setState(() => _loading = true);
    final p = await context.read<LocationService>().currentPosition();
    if (!mounted) return;
    setState(() {
      _pos = p;
      _loading = false;
    });
    context.toast(
      p == null
          ? 'Location unavailable. Searching without it.'
          : 'Location loaded successfully',
    );
  }

  Future<void> _open(String query) async {
    final maps = context.read<GoogleMapsService>();
    final p = _pos;
    final ok = p == null
        ? await maps.search(query)
        : await maps.searchNear(query, p.latitude, p.longitude);
    if (!ok && mounted) context.toast('Could not open Google Maps');
  }

  @override
  Widget build(BuildContext context) {
    final saved = context.watch<AppConfigService>().places;
    // With location: the standard categories. Without it: the admin's saved places.
    final places = _pos != null
        ? AppConstants.nearbyCategories
        : [
            for (final p
                in (saved.isEmpty
                    ? AppConstants.defaultPlaces.map(
                        (n) => NearbyPlaceModel(name: n, query: n),
                      )
                    : saved
                          .where((p) => p.name.trim().isNotEmpty)
                          .map(
                            (p) =>
                                NearbyPlaceModel(name: p.name, query: p.name),
                          )))
              p,
          ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        ScreenHeader(
          title: 'Nearby',
          subtitle: 'Places around you on Google Maps',
          trailing: IconButton(
            tooltip: context.tr('Refresh location'),
            icon: const Icon(Icons.my_location),
            onPressed: _loading ? null : _locate,
          ),
        ),
        if (_loading)
          Padding(
            padding: const EdgeInsets.only(top: 60),
            child: Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 14),
                Text(
                  context.tr('Detecting location & nearby services...'),
                  style: TextStyle(color: context.appMute),
                ),
              ],
            ),
          )
        else
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.15,
            children: [
              for (var i = 0; i < places.length; i++)
                NearbyPlaceCard(
                  place: places[i],
                  index: i,
                  onTap: () => _open(places[i].query),
                ),
            ],
          ),
      ],
    );
  }
}
