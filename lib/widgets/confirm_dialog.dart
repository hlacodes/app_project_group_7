import 'package:flutter/material.dart';

import '../utils/app_colors.dart';
import '../utils/app_strings.dart';

/// Yes/No dialog. Returns true when the user taps Yes.
Future<bool> confirmBox(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(context.tr(title)),
      content: Text(context.tr(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(context.tr('No')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(context.tr('Yes'), style: const TextStyle(color: AppColors.danger)),
        ),
      ],
    ),
  );
  return yes ?? false;
}
