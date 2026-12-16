import 'package:flutter/material.dart';

import '../utils/app_strings.dart';

/// Displays an AlertDialog when user input is invalid.
Future<void> showInvalidInputDialog(
  BuildContext context, {
  String title = 'Invalid Input',
  String message = 'Please enter valid title, amount and date.',
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr(title)),
      content: Text(ctx.tr(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(ctx.tr('OK')),
        ),
      ],
    ),
  );
}
