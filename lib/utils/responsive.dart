import 'package:flutter/material.dart';

/// Material 3 aligned breakpoints. Change here — affects the whole app.
class Breakpoints {
  static const double compact  = 360;   // iPhone SE, old Androids, BlackBerry
  static const double medium   = 600;   // normal phones
  static const double expanded = 900;   // tablets, unfolded foldables
  static const double wide     = 1200;  // desktop-class

  static const double contentMaxWidth = 720;

  static EdgeInsets pagePadding(double w) {
    if (w < compact)  return const EdgeInsets.symmetric(horizontal: 12, vertical: 12);
    if (w < medium)   return const EdgeInsets.symmetric(horizontal: 16, vertical: 16);
    return const EdgeInsets.symmetric(horizontal: 24, vertical: 20);
  }

  static EdgeInsets cardPadding(double w) =>
      EdgeInsets.all(w < compact ? 10 : 14);

  /// Only ever apply this to display/headline text.
  /// Body text uses theme defaults so it stays accessible.
  static double headlineScale(double w) {
    if (w < compact)  return 0.9;
    if (w < medium)   return 1.0;
    if (w < expanded) return 1.08;
    return 1.15;
  }
}

/// Caps content width on wide screens (foldables, tablets).
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  const ResponsiveContent({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth <= Breakpoints.contentMaxWidth) return child;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: Breakpoints.contentMaxWidth,
            ),
            child: child,
          ),
        );
      },
    );
  }
}

extension ResponsiveContext on BuildContext {
  double get screenWidth  => MediaQuery.sizeOf(this).width;
  double get screenHeight => MediaQuery.sizeOf(this).height;
  bool get isCompact  => screenWidth < Breakpoints.compact;
  bool get isPhone    => screenWidth < Breakpoints.medium;
  bool get isExpanded => screenWidth >= Breakpoints.expanded;
  double get headlineScale => Breakpoints.headlineScale(screenWidth);
  EdgeInsets get pagePadding => Breakpoints.pagePadding(screenWidth);
}