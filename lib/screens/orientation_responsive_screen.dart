import 'package:flutter/material.dart';

import '../utils/app_strings.dart';

/// Adapts layout between a portrait Column and a landscape Row using MediaQuery.
class OrientationExample extends StatelessWidget {
  const OrientationExample({super.key});

  @override
  Widget build(BuildContext context) {
    final orientation = MediaQuery.of(context).orientation;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('Orientation Responsive UI')),
      ),
      body: orientation == Orientation.portrait
          ? _buildColumnLayout()
          : _buildRowLayout(),
    );
  }

  Widget _buildColumnLayout() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildBox(Colors.blue, 'Widget 1'),
          const SizedBox(height: 12),
          _buildBox(Colors.green, 'Widget 2'),
          const SizedBox(height: 12),
          _buildBox(Colors.orange, 'Widget 3'),
        ],
      ),
    );
  }

  Widget _buildRowLayout() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: _buildBox(Colors.blue, 'Widget 1')),
        const SizedBox(width: 12),
        Expanded(child: _buildBox(Colors.green, 'Widget 2')),
        const SizedBox(width: 12),
        Expanded(child: _buildBox(Colors.orange, 'Widget 3')),
      ],
    );
  }

  Widget _buildBox(Color color, String label) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
    );
  }
}
