import 'dart:convert';

import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_strings.dart';
import '../utils/app_theme.dart';

/// Photo stored as base64 text.
class Base64Image extends StatelessWidget {
  const Base64Image(this.data, {super.key, this.height = 150});

  final String data;
  final double height;

  @override
  Widget build(BuildContext context) {
    try {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(
          base64Decode(data),
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      );
    } catch (_) {
      return const SizedBox.shrink();
    }
  }
}

/// Generic card used for incoming alerts and for reports you sent.
class AlertCard extends StatelessWidget {
  const AlertCard({
    super.key,
    required this.title,
    required this.status,
    this.statusKind = 'open',
    this.details = const [],
    this.body,
    this.imageBase64,
    this.actions,
    this.onTap,
  });

  final String title;
  final String status;

  /// open | resolved | blocked (colors the status chip)
  final String statusKind;
  final List<String> details;
  final String? body;
  final String? imageBase64;
  final List<Widget>? actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chipBg = switch (statusKind) {
      'blocked' => const Color(0xFFF7E1DC),
      'resolved' => const Color(0xFFDFEADB),
      _ => const Color(0xFFE6EEE3),
    };
    final chipFg = statusKind == 'blocked' ? const Color(0xFF9A4A40) : context.accentDark;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      decoration: context.cardBox,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: chipBg,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(context.tr(status),
                        style: TextStyle(
                            color: chipFg, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              for (final d in details)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(d, style: TextStyle(color: context.appMute, fontSize: 12)),
                ),
              if (body != null && body!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(body!, style: const TextStyle(fontSize: 14)),
                ),
              if (imageBase64 != null && imageBase64!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Base64Image(imageBase64!),
                ),
              if (actions != null && actions!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      for (var i = 0; i < actions!.length; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(child: actions![i]),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
