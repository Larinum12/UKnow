import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

TextStyle _t(double size, FontWeight w, {double h = 1.3, double ls = 0, Color c = C.text, String f = Fonts.sans}) => TextStyle(
      fontFamily: f,
      fontSize: size,
      height: h,
      letterSpacing: ls,
      color: c,
      fontWeight: w,
      // Onest and JetBrains Mono are variable fonts: map weight onto the wght
      // axis explicitly. Unbounded ships as static 300/400/500 files.
      fontVariations: f == Fonts.display ? null : [FontVariation('wght', w.value.toDouble())],
    );

/// Type scale «SIGNAL».
/// Display/figures — Unbounded; UI — Onest; annotations — JetBrains Mono.
abstract final class T {
  // Unbounded. Callers upper-case display text (see [upper]).
  static final display = _t(52, FontWeight.w300, h: 1.04, ls: -0.8, f: Fonts.display);
  static final displayM = _t(28, FontWeight.w300, h: 1.06, ls: -0.4, f: Fonts.display);
  static final h1 = _t(26, FontWeight.w300, h: 1.08, ls: -0.3, f: Fonts.display);
  static final figure = _t(18, FontWeight.w400, h: 1.1, ls: -0.2, f: Fonts.display);
  static final metric = _t(32, FontWeight.w300, h: 1.0, ls: -0.8, f: Fonts.display);
  static final metricXL = _t(60, FontWeight.w300, h: 1.0, ls: -1.8, f: Fonts.display);

  // Onest.
  static final h2 = _t(17, FontWeight.w500, h: 1.3);
  static final h3 = _t(15, FontWeight.w500, h: 1.3);
  static final body = _t(14.5, FontWeight.w400, h: 1.45);
  static final bodySoft = _t(14.5, FontWeight.w400, h: 1.5, c: C.textSoft);
  static final bodyDim = _t(14, FontWeight.w400, h: 1.45, c: C.textDim);
  static final small = _t(12.5, FontWeight.w400, h: 1.4, c: C.textDim);
  static final button = _t(14, FontWeight.w600, h: 1.2);

  // JetBrains Mono — tracked uppercase annotations ("02 / ПЛАН И ФАКТ").
  static final label = _t(10.5, FontWeight.w400, h: 1.2, ls: 1.5, c: C.textDim, f: Fonts.mono);
  static final mono = _t(12, FontWeight.w400, h: 1.3, c: C.textDim, f: Fonts.mono);
}

/// Display text is set in capitals, as in the SIGNAL mockups.
String upper(String s) => s.toUpperCase();

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: C.ember,
    onPrimary: C.emberInk,
    secondary: C.ice,
    onSecondary: C.ground,
    surface: C.panel,
    onSurface: C.text,
    surfaceContainerHighest: C.raised,
    error: C.rose,
    outline: C.lineStrong,
    outlineVariant: C.line,
  );
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(R.md), borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.ground,
    canvasColor: C.ground,
    fontFamily: Fonts.sans,
    splashFactory: InkSparkle.splashFactory,
    highlightColor: Colors.white.withValues(alpha: 0.03),
    hoverColor: Colors.white.withValues(alpha: 0.03),
    focusColor: C.ember.withValues(alpha: 0.18),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: C.ember,
      selectionColor: C.ember.withValues(alpha: 0.35),
      selectionHandleColor: C.ember,
    ),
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
    iconTheme: const IconThemeData(color: C.textSoft, size: 20),
    dividerTheme: const DividerThemeData(color: C.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.sunken,
      hintStyle: T.bodyDim,
      labelStyle: T.small,
      floatingLabelStyle: T.label.copyWith(color: C.ember),
      prefixIconColor: C.textDim,
      suffixIconColor: C.textDim,
      contentPadding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: 14),
      border: border(C.line),
      enabledBorder: border(const Color(0x1AFFFFFF)),
      focusedBorder: border(C.ember, 1.2),
      errorBorder: border(C.rose),
      focusedErrorBorder: border(C.rose, 1.2),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFF0E0F12),
      surfaceTintColor: Colors.transparent,
      titleTextStyle: T.h1.copyWith(fontSize: 22),
      contentTextStyle: T.bodySoft,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl), side: const BorderSide(color: C.line)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF0E0F12),
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: C.lineStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: C.line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.raised,
      contentTextStyle: T.body,
      actionTextColor: C.ember,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: const BorderSide(color: C.lineStrong)),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const CircleBorder(),
      side: const BorderSide(color: C.textFaint, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.mint : Colors.transparent),
      checkColor: const WidgetStatePropertyAll(Color(0xFF0A1A12)),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.ember : C.textFaint),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFF0B0B0D) : C.textDim),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.ember : C.surface3),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      thumbIcon: const WidgetStatePropertyAll(null),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: C.ember,
      inactiveTrackColor: C.surface3,
      thumbColor: C.text,
      overlayColor: C.ember.withValues(alpha: 0.15),
      trackHeight: 3,
      valueIndicatorColor: C.raised,
      valueIndicatorTextStyle: T.mono.copyWith(color: C.text),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: C.raised,
      surfaceTintColor: Colors.transparent,
      textStyle: T.body,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: const BorderSide(color: C.lineStrong)),
    ),
    menuTheme: const MenuThemeData(style: MenuStyle(backgroundColor: WidgetStatePropertyAll(C.raised))),
    dropdownMenuTheme: DropdownMenuThemeData(textStyle: T.body),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: C.raised, borderRadius: BorderRadius.circular(R.sm), border: Border.all(color: C.lineStrong)),
      textStyle: T.small.copyWith(color: C.text),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(4),
      radius: const Radius.circular(4),
      thumbColor: WidgetStatePropertyAll(Colors.white.withValues(alpha: 0.14)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.ember, linearTrackColor: C.surface3, circularTrackColor: C.surface3),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: const Color(0xFF0E0F12),
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: C.panel,
      todayBorder: const BorderSide(color: C.ember),
      dayForegroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.emberInk : C.text),
      dayBackgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.ember : null),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl)),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: const Color(0xFF0E0F12),
      dialHandColor: C.ember,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.xl)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
