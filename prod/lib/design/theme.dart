import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

TextStyle _t(double size, FontWeight w, {double h = 1.3, double ls = 0, Color c = C.text, String f = Fonts.sans}) =>
    TextStyle(
      fontFamily: f,
      fontSize: size,
      height: h,
      letterSpacing: ls,
      color: c,
      fontWeight: w,
      // Variable fonts: map weight onto the wght axis explicitly.
      fontVariations: [FontVariation('wght', w.value.toDouble())],
    );

abstract final class T {
  static final display = _t(40, FontWeight.w700, h: 1.05, ls: -1.2);
  static final h1 = _t(28, FontWeight.w700, h: 1.1, ls: -0.6);
  static final h2 = _t(20, FontWeight.w600, h: 1.2, ls: -0.3);
  static final h3 = _t(16, FontWeight.w600, h: 1.25, ls: -0.1);
  static final body = _t(14.5, FontWeight.w400, h: 1.45);
  static final bodyDim = _t(14, FontWeight.w400, h: 1.45, c: C.textDim);
  static final small = _t(12.5, FontWeight.w500, h: 1.35, c: C.textDim);
  static final label = _t(11, FontWeight.w600, h: 1.2, ls: 1.4, c: C.textFaint);
  static final mono = _t(13, FontWeight.w500, f: Fonts.mono, c: C.textDim);
  static final metric = _t(30, FontWeight.w600, h: 1.0, ls: -1, f: Fonts.mono);
  static final metricXL = _t(64, FontWeight.w300, h: 1.0, ls: -3, f: Fonts.mono);
}

ThemeData buildTheme() {
  final scheme = const ColorScheme.dark(
    primary: C.ion,
    onPrimary: C.void_,
    secondary: C.plasma,
    onSecondary: C.void_,
    surface: C.surface,
    onSurface: C.text,
    error: C.flare,
    outline: C.lineStrong,
  );
  OutlineInputBorder border(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(R.md), borderSide: BorderSide(color: c));
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.void_,
    fontFamily: Fonts.sans,
    splashFactory: InkSparkle.splashFactory,
    textTheme: TextTheme(
      displayLarge: T.display,
      headlineMedium: T.h1,
      titleLarge: T.h2,
      titleMedium: T.h3,
      bodyLarge: T.body,
      bodyMedium: T.body,
      bodySmall: T.small,
      labelSmall: T.label,
    ),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.surface2,
      hintStyle: T.bodyDim.copyWith(color: C.textFaint),
      labelStyle: T.small,
      contentPadding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: 14),
      border: border(C.line),
      enabledBorder: border(C.line),
      focusedBorder: border(C.ion.withValues(alpha: 0.7)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: C.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl), side: const BorderSide(color: C.line)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      showDragHandle: true,
      dragHandleColor: C.lineStrong,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(R.xl))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.surface3,
      contentTextStyle: T.body,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: const BorderSide(color: C.textFaint, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.aurora : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(C.void_),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.void_ : C.textDim),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.ion : C.surface3),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(activeTrackColor: C.ion, inactiveTrackColor: C.surface3, thumbColor: C.text),
    popupMenuTheme: PopupMenuThemeData(
      color: C.surface2,
      textStyle: T.body,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: const BorderSide(color: C.line)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: C.surface3, borderRadius: BorderRadius.circular(R.sm)),
      textStyle: T.small.copyWith(color: C.text),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.ion, linearTrackColor: C.surface3),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
