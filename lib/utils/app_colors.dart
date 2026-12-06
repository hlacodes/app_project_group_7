import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const sage = Color(0xFF5F8069);
  static const sageDark = Color(0xFF41594A);
  static const sageLight = Color(0xFF9BB8A2);
  static const clay = Color(0xFFBF7D54);
  static const clayDark = Color(0xFF965A38);
  static const danger = Color(0xFFB5574D);
  static const badge = Color(0xFFE0584F);

  static const screenLight = Color(0xFFFAF6F1);
  static const cardLight = Color(0xFFFFFDFA);
  static const inkLight = Color(0xFF3A2F2B);
  static const muteLight = Color(0xFF8F8178);
  static const lineLight = Color(0xFFE6DCCF);

  static const screenDark = Color(0xFF26201D);
  static const cardDark = Color(0xFF2F2825);
  static const inkDark = Color(0xFFF3ECE4);
  static const muteDark = Color(0xFFA89B90);
  static const lineDark = Color(0xFF433A35);

  /// Admin-selectable accent colors: (main, dark, light, name).
  static const accents = <(Color, Color, Color, String)>[
    (Color(0xFF5F8069), Color(0xFF41594A), Color(0xFF9BB8A2), 'Sage'),
    (Color(0xFFB87474), Color(0xFF8F5252), Color(0xFFD9A3A3), 'Rose'),
    (Color(0xFF8574B0), Color(0xFF615285), Color(0xFFB3A5D6), 'Lavender'),
    (Color(0xFFBF7D54), Color(0xFF965A38), Color(0xFFE0AA88), 'Clay'),
    (Color(0xFF6A8CA8), Color(0xFF4A677F), Color(0xFF9AB9D1), 'Mist'),
  ];

  static const navBar = Color(0xF0282220);

  static const tileColors = [
    Color(0xFF5F8069),
    Color(0xFFB87474),
    Color(0xFF8574B0),
    Color(0xFFBF7D54),
  ];
  static const tileTints = [
    Color(0xFFE6EEE3),
    Color(0xFFF6E6E3),
    Color(0xFFECE8F4),
    Color(0xFFF6E8DE),
  ];
}
