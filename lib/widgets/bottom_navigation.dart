import 'package:flutter/material.dart';

import '../utils/app_colors.dart';

/// Floating pill-shaped bottom bar with an unread badge on Alerts.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.alertsBadge = 0,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final int alertsBadge;

  static const _items = <(IconData, String)>[
    (Icons.qr_code_scanner, 'Report'),
    (Icons.notifications_none, 'Alerts'),
    (Icons.warning_amber_rounded, 'Emergency'),
    (Icons.explore_outlined, 'Nearby'),
    (Icons.sell_outlined, 'Pricing'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.navBar,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(color: Color(0x59000000), blurRadius: 24, offset: Offset(0, 8)),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == currentIndex,
                    label: _items[i].$2,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        height: 46,
                        decoration: BoxDecoration(
                          color: i == currentIndex
                              ? Colors.white.withOpacity(.2)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(_items[i].$1, color: Colors.white, size: 24),
                            if (i == 1 && alertsBadge > 0)
                              Positioned(
                                top: 4,
                                right: 12,
                                child: Container(
                                  constraints: const BoxConstraints(minWidth: 18),
                                  height: 18,
                                  padding: const EdgeInsets.symmetric(horizontal: 5),
                                  decoration: BoxDecoration(
                                    color: AppColors.badge,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '$alertsBadge',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
