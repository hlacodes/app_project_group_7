import 'package:flutter/material.dart';

import '../utils/app_strings.dart';
import '../utils/app_theme.dart';

/// "or" separator + white "Continue with Google" button.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onPressed, this.busy = false});

  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: Divider(color: context.appLine)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(context.tr('or'),
                style: TextStyle(color: context.appMute, fontSize: 12)),
          ),
          Expanded(child: Divider(color: context.appLine)),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF3C4043),
              shape: const StadiumBorder(),
              side: const BorderSide(color: Color(0xFFD9CDBD)),
            ),
            onPressed: busy ? null : onPressed,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(context.tr('G'),
                    style: TextStyle(
                        color: Color(0xFF4285F4), fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(width: 10),
                Text(context.tr('Continue with Google'),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
