import 'dart:ui';

/// PROD design tokens. Single source of truth for colour, type, spacing,
/// radii and motion. See docs/DESIGN_SYSTEM.md.
abstract final class C {
  // Space — the canvas.
  static const void_ = Color(0xFF04050A);
  static const deep = Color(0xFF080A11);
  static const surface = Color(0xFF0D1018);
  static const surface2 = Color(0xFF131722);
  static const surface3 = Color(0xFF1A1F2D);
  static const line = Color(0x14FFFFFF);
  static const lineStrong = Color(0x26FFFFFF);

  // Text.
  static const text = Color(0xFFECEEF5);
  static const textDim = Color(0xFF959CB0);
  static const textFaint = Color(0xFF5C6377);

  // Signals.
  static const ion = Color(0xFF7C9CFF); // primary accent, cold periwinkle
  static const ionDeep = Color(0xFF4A63D9);
  static const plasma = Color(0xFF36E2C8); // focus state
  static const solar = Color(0xFFFFB547); // warning / attention
  static const flare = Color(0xFFFF5C7A); // danger / distraction
  static const aurora = Color(0xFF3DDC97); // success / done
  static const nebula = Color(0xFFB57CFF); // AI / Product

  /// Categorical palette for charts (ordered, colour-blind tested pairs
  /// avoided adjacent red/green).
  static const series = <Color>[
    ion, plasma, solar, nebula, flare, aurora, Color(0xFF5AC8FA), Color(0xFFE0E0E0),
  ];

  static Color priority(int p) => switch (p) {
        3 => flare,
        2 => solar,
        1 => ion,
        _ => textFaint,
      };
}

abstract final class S {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const huge = 48.0;
}

abstract final class R {
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
}

abstract final class M {
  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 420);
}

abstract final class Fonts {
  static const sans = 'Onest';
  static const mono = 'JetBrainsMono';
}

/// Breakpoints for adaptive layout.
abstract final class BP {
  static const compact = 600.0;
  static const expanded = 960.0;
}
