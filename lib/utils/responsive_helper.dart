import 'package:flutter/material.dart';

/// Orientation and breakpoint helpers using MediaQuery and LayoutBuilder.
class ResponsiveHelper {
  ResponsiveHelper._();

  static const double tabletBreakpoint = 600.0;

  static bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  static bool isPortrait(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.portrait;
  }
}

/// Switches between wide and narrow layouts based on available width constraints.
class ResponsiveLayoutBuilder extends StatelessWidget {
  const ResponsiveLayoutBuilder({
    super.key,
    required this.wideBuilder,
    required this.narrowBuilder,
    this.breakpoint = ResponsiveHelper.tabletBreakpoint,
  });

  final WidgetBuilder wideBuilder;
  final WidgetBuilder narrowBuilder;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth > breakpoint) {
          return wideBuilder(ctx);
        } else {
          return narrowBuilder(ctx);
        }
      },
    );
  }
}
