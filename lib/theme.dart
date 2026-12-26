import 'package:flutter/material.dart';
import 'widgets/wide.dart';

class C {
  /// Set by the app root before building; getters below switch palette.
  static bool dark = false;
  static const blue = Color(0xFF1F6FDB), blueD = Color(0xFF1654A8);
  static const green = Color(0xFF2FB36B), greenD = Color(0xFF1F8A50);
  static const red = Color(0xFFE5484D), redD = Color(0xFFB5303A);
  static const yellow = Color(0xFFFFC53D), yellowD = Color(0xFFD99A0B);
  // Translucent so it stays const (exercise_views uses it in const contexts) and reads on both themes.
  static const line = Color(0x558A9BB8);
  static Color get bg => dark ? const Color(0xFF0F1626) : const Color(0xFFFAFBFF);
  static Color get card => dark ? const Color(0xFF182238) : Colors.white;
  static Color get text => dark ? const Color(0xFFE6ECF7) : const Color(0xFF2B3A55);
  static Color get sub => dark ? const Color(0xFF93A3C0) : const Color(0xFF7A8AA6);
  static Color get lineD => dark ? const Color(0xFF3C4B68) : const Color(0xFFB9C4D8);
  static Color get locked => dark ? const Color(0xFF263249) : const Color(0xFFE3E8F1);
  static Color get blueL => dark ? const Color(0xFF1B2D4F) : const Color(0xFFE3EEFF);
  static Color get greenL => dark ? const Color(0xFF173A2B) : const Color(0xFFDDF6E8);
  static Color get redL => dark ? const Color(0xFF40202A) : const Color(0xFFFFE1E2);
  static Color get yellowL => dark ? const Color(0xFF45391A) : const Color(0xFFFFEFC2);
}

final _themes = <bool, ThemeData>{};

/// Cached: working out the colour scheme is slow, and the app root asks for it after every change.
ThemeData buildTheme(bool dark) {
  C.dark = dark;
  return _themes[dark] ??= _theme(dark);
}

ThemeData _theme(bool dark) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    colorScheme: ColorScheme.fromSeed(seedColor: C.blue, brightness: dark ? Brightness.dark : Brightness.light),
    scaffoldBackgroundColor: C.bg,
    fontFamily: 'Roboto',
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: C.card, modalBackgroundColor: C.card),
    dialogTheme: DialogThemeData(backgroundColor: C.card),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
  return base.copyWith(textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: C.text));
}

const heavy = FontWeight.w900;
TextStyle ts(double size, {Color? color, FontWeight w = heavy, double? h}) =>
    TextStyle(fontSize: size, color: color ?? C.text, fontWeight: w, height: h);

Route<T> slideUp<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 350),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, _, _) => Narrow(child: page),
      transitionsBuilder: (_, a, _, child) => SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
