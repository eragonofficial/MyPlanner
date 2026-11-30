import 'package:flutter/material.dart';

/// Central responsive breakpoints and adaptive layout helpers across
/// compact phones (320px–430px), tablets (600px–1024px), and desktops (1024px–2560px+).
class Responsive {
  static const double mobileBreakpoint = 600;
  static const double desktopBreakpoint = 1024;
  static const double defaultMaxContentWidth = 1200;
  static const double modalMaxContentWidth = 460;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= mobileBreakpoint && w < desktopBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  static double contentMaxWidth(BuildContext context) =>
      defaultMaxContentWidth;

  static EdgeInsets adaptivePadding(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 360) {
      return const EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    }
    if (w < mobileBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: 16, vertical: 12);
    }
    if (w < desktopBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: 24, vertical: 16);
    }
    return const EdgeInsets.symmetric(horizontal: 32, vertical: 20);
  }

  static double adaptiveFontSize(BuildContext context, double base) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < 360) return base * 0.9;
    if (w >= desktopBreakpoint) return base * 1.05;
    return base;
  }

  static int taskGridColumns(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w < mobileBreakpoint) return 1;
    if (w < desktopBreakpoint) return 2;
    return 3;
  }

  static int gridColumnsForWidth(double availableWidth) {
    if (availableWidth < mobileBreakpoint) return 1;
    if (availableWidth < 960) return 2;
    return 3;
  }

  static int featureColumnsForWidth(double availableWidth) {
    if (availableWidth < mobileBreakpoint) return 1;
    if (availableWidth < desktopBreakpoint) return 2;
    return 4;
  }
}

/// Centers content on wide monitors with a clean [maxWidth] while
/// filling horizontal space cleanly on mobile and tablet viewports.
class ResponsiveContainer extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = Responsive.defaultMaxContentWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveMaxWidth = constraints.maxWidth.isFinite && constraints.maxWidth < maxWidth
            ? constraints.maxWidth
            : maxWidth;

        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: effectiveMaxWidth),
            child: Padding(
              padding: padding ?? EdgeInsets.zero,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
