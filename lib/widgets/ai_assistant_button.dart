import 'package:flutter/material.dart';

import '../screens/ai_assistant_screen.dart';
import '../utils/app_strings.dart';

/// Floating robot button that opens the AI car-help chat.
class AiAssistantButton extends StatelessWidget {
  const AiAssistantButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.small(
      heroTag: 'ai-fab',
      tooltip: context.tr('SafePark AI Agent'),
      shape: const CircleBorder(),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AiAssistantScreen()),
      ),
      child: const Icon(Icons.smart_toy_outlined),
    );
  }
}
