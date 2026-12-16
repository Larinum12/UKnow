import 'dart:ui';

import 'package:flutter/painting.dart' show BoxShadow;

/// PROD design tokens — visual system «SIGNAL».
///
/// Single source of truth for colour, type families, spacing, radii, borders,
/// glow and motion. See docs/DESIGN_SYSTEM.md. Roles, not hues: screens use
/// [C.action] for actions, [C.focus] for Focus data, [C.ok] / [C.danger] for
/// status. The legacy names (ion, plasma, …) are kept as aliases of the new
/// roles so older call sites stay correct while they are migrated.
abstract final class C {
  // Graphite ground.
  static const ground = Color(0xFF08090B); // window background
  static const rail = Color(0xFF060709); // sidebar
  static const panel = Color(0xFF0C0D10); // cards
  static const panelDeep = Color(0xFF0A0B0E); // hero cards, inputs
  static const raised = Color(0xFF17181C); // bubbles, events, menus
  static const sunken = Color(0xFF0A0B0D); // fields, segmented track
  static const line = Color(0x13FFFFFF); // hairline ~7.5%
  static const lineStrong = Color(0x24FFFFFF); // outline buttons ~14%
  static const lineSoft = Color(0x0FFFFFFF); // row dividers ~6%

  // Text (warm white). Contrast on #0C0D10: text 17:1, textDim 5.8:1, textMute 4.9:1.
  static const text = Color(0xFFF2F1EE);
  static const textSoft = Color(0xFFC9CBD1);
  static const textDim = Color(0xFF8C8F98);
  static const textMute = Color(0xFF80838C);
  static const textFaint = Color(0xFF686B73); // decorative only (empty rings)
  static const ghost = Color(0xFF2A2B31); // big decorative numerals

  // Signals — one hot, one cold, two statuses.
  static const ember = Color(0xFFFF5A1F); // actions, selection, "now"
  static const emberInk = Color(0xFF170903); // text on ember
  static const ice = Color(0xFF9CCBFF); // Focus only
  static const mint = Color(0xFF7FE0AE); // done
  static const rose = Color(0xFFFF7A7A); // overdue, danger, distraction

  // Roles.
  static const action = ember;
  static const focus = ice;
  static const ok = mint;
  static const danger = rose;
  static const warn = ember;

  // Legacy aliases (old palette names → SIGNAL roles).
  static const void_ = ground;
  static const deep = rail;
  static const surface = panel;
  static const surface2 = sunken;
  static const surface3 = Color(0xFF1C1D22); // tracks, empty bars
  static const ion = ember;
  static const ionDeep = Color(0xFFC23F0E);
  static const plasma = ice;
  static const solar = ember;
  static const flare = rose;
  static const aurora = mint;
  static const nebula = ember;

  /// Categorical palette for charts. Distinct in lightness as well as hue.
  static const series = <Color>[
    ember, ice, mint, Color(0xFFF2F1EE), rose, Color(0xFF8C8F98), Color(0xFFFFB08A), Color(0xFF5C7EA8),
  ];

  /// Priority ring colour: 3 high = ember, 2 medium = soft white, else muted.
  static Color priority(int p) => switch (p) {
        3 => ember,
        2 => textSoft,
        1 => textDim,
        _ => textFaint,
      };
}

/// Spacing scale.
abstract final class S {
  static const xxs = 2.0;
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const page = 48.0;
  static const huge = 48.0;
}

/// Corner radii.
abstract final class R {
  static const xs = 6.0; // key caps, small tags
  static const sm = 10.0; // nav items
  static const md = 12.0; // fields, list items
  static const lg = 16.0; // cards
  static const xl = 24.0; // dialogs, sheets
  static const pill = 999.0; // buttons, chips
}

/// Glow and shadow recipes. One glow per screen.
abstract final class Fx {
  static List<BoxShadow> glow(Color c, {double blur = 30, double spread = -12, double alpha = 0.9}) =>
      [BoxShadow(color: c.withValues(alpha: alpha * 0.55), blurRadius: blur, spreadRadius: spread, offset: const Offset(0, 10))];
  static List<BoxShadow> dot(Color c) => [BoxShadow(color: c.withValues(alpha: 0.8), blurRadius: 10)];
  static const dialog = [BoxShadow(color: Color(0xCC000000), blurRadius: 80, spreadRadius: -30, offset: Offset(0, 40))];
}

abstract final class M {
  static const fast = Duration(milliseconds: 160);
  static const base = Duration(milliseconds: 260);
  static const slow = Duration(milliseconds: 420);
}

abstract final class Fonts {
  static const display = 'Unbounded'; // headlines, figures
  static const sans = 'Onest'; // UI text
  static const mono = 'JetBrainsMono'; // annotations, labels
}

/// Breakpoints for adaptive layout.
abstract final class BP {
  static const compact = 600.0; // phone
  static const expanded = 960.0; // sidebar appears
  static const wide = 1200.0; // three-column dashboards
}

/// Sidebar order and numbering — shared by sidebar, breadcrumbs and eyebrows.
const kSidebarWidth = 264.0;
