import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';
import 'app_strings.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light([int accent = 0]) => _build(Brightness.light, accent);
  static ThemeData dark([int accent = 0]) => _build(Brightness.dark, accent);

  static ThemeData _build(Brightness brightness, int accentIndex) {
    final acc = AppColors.accents[accentIndex.clamp(0, AppColors.accents.length - 1)];
    final dark = brightness == Brightness.dark;
    final screen = dark ? AppColors.screenDark : AppColors.screenLight;
    final card = dark ? AppColors.cardDark : AppColors.cardLight;
    final ink = dark ? AppColors.inkDark : AppColors.inkLight;
    final line = dark ? AppColors.lineDark : AppColors.lineLight;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: line),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: acc.$1,
        brightness: brightness,
      ).copyWith(
        primary: acc.$1,
        primaryContainer: acc.$2,
        tertiary: acc.$3,
        onPrimary: Colors.white,
        surface: screen,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: screen,
      dividerColor: line,
      appBarTheme: AppBarTheme(
        backgroundColor: screen,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: acc.$1, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: acc.$1,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(44),
          side: BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: acc.$1),
      ),
    );
  }
}

/// Light/dark mode, remembered between launches.
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs) : _dark = _prefs.getBool('dark') ?? false;

  final SharedPreferences _prefs;
  bool _dark;

  bool get isDark => _dark;
  ThemeMode get mode => _dark ? ThemeMode.dark : ThemeMode.light;

  void reload() {
    _dark = _prefs.getBool('dark') ?? false;
    notifyListeners();
  }

  void toggle() {
    _dark = !_dark;
    _prefs.setBool('dark', _dark);
    notifyListeners();
  }
}

extension AppContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get appCard => isDark ? AppColors.cardDark : AppColors.cardLight;
  Color get appLine => isDark ? AppColors.lineDark : AppColors.lineLight;
  Color get appMute => isDark ? AppColors.muteDark : AppColors.muteLight;
  Color get appInk => isDark ? AppColors.inkDark : AppColors.inkLight;

  /// Current accent color (admin can change it) and its darker variant.
  Color get accent => Theme.of(this).colorScheme.primary;
  Color get accentDark => Theme.of(this).colorScheme.primaryContainer;

  BoxDecoration get cardBox => BoxDecoration(
        color: appCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: appLine),
      );

  void toast(String message) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(this.tr(message)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ));
  }
}

/// Title + subtitle used at the top of every tab.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(title),
                    style: const TextStyle(
                        fontSize: 26, fontWeight: FontWeight.w700)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(context.tr(subtitle!),
                        style: TextStyle(color: context.appMute, fontSize: 14)),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
