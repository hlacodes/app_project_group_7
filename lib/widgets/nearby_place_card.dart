import 'package:flutter/material.dart';

import '../models/nearby_place_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';

class NearbyPlaceCard extends StatelessWidget {
  const NearbyPlaceCard({
    super.key,
    required this.place,
    required this.index,
    required this.onTap,
  });

  final NearbyPlaceModel place;

  /// Picks the tint/color from the palette.
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = AppColors.tileTints[index % 4];
    final color = AppColors.tileColors[index % 4];
    return Material(
      color: context.appCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.appLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.isDark ? color.withOpacity(.25) : tint,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(Icons.location_on, color: color, size: 20),
              ),
              Text(context.tr(place.name),
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}
