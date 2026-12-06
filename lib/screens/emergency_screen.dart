import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_config_service.dart';
import '../services/google_maps_service.dart';
import '../utils/app_strings.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final numbers = context.watch<AppConfigService>().em;
    final guide = context.isAr
        ? AppConstants.emergencyGuideAr
        : AppConstants.emergencyGuide;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      children: [
        Container(
          height: 4,
          margin: const EdgeInsets.only(bottom: 16),
          color: const Color(0xFFD9857B),
        ),
        const ScreenHeader(
          title: 'Emergency',
          subtitle: 'Tap a number to call',
        ),
        if (numbers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: Text(
                context.tr('No emergency numbers yet.'),
                style: TextStyle(color: context.appMute),
              ),
            ),
          ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.15,
          children: [
            for (var i = 0; i < numbers.length; i++)
              _CallTile(
                index: i,
                name: numbers[i].name,
                number: numbers[i].number,
                onTap: () async {
                  final ok = await context.read<GoogleMapsService>().call(
                    numbers[i].number,
                  );
                  if (!ok && context.mounted)
                    context.toast('Could not start the call');
                },
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('OFFLINE EMERGENCY GUIDE'),
          style: TextStyle(
            color: context.appMute,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: .6,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: context.cardBox,
          child: Column(
            children: [
              for (var i = 0; i < guide.length; i++) ...[
                if (i > 0) Divider(height: 1, color: context.appLine),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      guide[i],
                      style: const TextStyle(fontSize: 14, height: 1.35),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CallTile extends StatelessWidget {
  const _CallTile({
    required this.index,
    required this.name,
    required this.number,
    required this.onTap,
  });

  final int index;
  final String name;
  final String number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                  color: color.withOpacity(.18),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(Icons.call, color: color, size: 20),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr(name),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    number,
                    style: TextStyle(
                      color: color,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
