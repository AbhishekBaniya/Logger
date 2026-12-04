import 'package:responsive_framework/responsive_framework.dart';

abstract final class AppBreakpoints {
  static const double mobileMax = 599;
  static const double tabletMax = 899;
  static const double desktopMax = 1199;

  static const List<Breakpoint> values = [
    Breakpoint(start: 0, end: mobileMax, name: MOBILE),
    Breakpoint(start: 600, end: tabletMax, name: TABLET),
    Breakpoint(start: 900, end: desktopMax, name: DESKTOP),
    Breakpoint(start: 1200, end: 10000, name: 'WIDE'),
  ];
}
