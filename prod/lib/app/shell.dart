import 'package:material_ui/material_ui.dart';

import '../design/components.dart';
import '../design/theme.dart';
import '../design/tokens.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/calendar/calendar_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/focus/focus_screen.dart';
import '../features/habits/habits_screen.dart';
import '../features/notes/notes_screen.dart';
import '../features/product/product_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tasks/tasks_screen.dart';
import 'services.dart';

enum Section {
  home('Главная', Icons.space_dashboard_outlined),
  focus('Focus', Icons.radio_button_checked),
  product('Product', Icons.auto_awesome_outlined),
  tasks('Задачи', Icons.check_circle_outline),
  goals('Цели и проекты', Icons.flag_outlined),
  notes('Заметки', Icons.notes_outlined),
  habits('Привычки', Icons.repeat),
  calendar('Календарь', Icons.calendar_month_outlined),
  analytics('Аналитика', Icons.insights_outlined),
  finance('Финансы', Icons.account_balance_wallet_outlined),
  settings('Настройки', Icons.tune);

  const Section(this.title, this.icon);
  final String title;
  final IconData icon;
}

/// Lets any screen switch sections (e.g. "Start Focus" from a task).
class Nav extends InheritedWidget {
  const Nav({super.key, required this.go, required super.child});
  final void Function(Section) go;
  static void to(BuildContext c, Section s) => c.getInheritedWidgetOfExactType<Nav>()!.go(s);
  @override
  bool updateShouldNotify(Nav old) => false;
}

class Shell extends StatefulWidget {
  const Shell({super.key, this.initial = Section.home});
  final Section initial;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late Section current = widget.initial;
  final _cache = <Section, Widget>{};

  Widget _page(Section s) => _cache.putIfAbsent(
      s,
      () => switch (s) {
            Section.home => const DashboardScreen(),
            Section.focus => const FocusScreen(),
            Section.product => const ProductScreen(),
            Section.tasks => const TasksScreen(),
            Section.goals => const ProjectsScreen(),
            Section.notes => const NotesScreen(),
            Section.habits => const HabitsScreen(),
            Section.calendar => const CalendarScreen(),
            Section.analytics => const AnalyticsScreen(),
            Section.finance => const FinanceScreen(),
            Section.settings => const SettingsScreen(),
          });

  void go(Section s) => setState(() => current = s);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= BP.expanded;
    final body = AnimatedSwitcher(
      duration: M.base,
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(position: Tween(begin: const Offset(0, 0.012), end: Offset.zero).animate(a), child: c),
      ),
      child: KeyedSubtree(key: ValueKey(current), child: _page(current)),
    );
    return Nav(
      go: go,
      child: Scaffold(
        body: SpaceBackground(
          child: wide
              ? Row(children: [_Rail(current: current, onSelect: go), const VerticalDivider(width: 1), Expanded(child: body)])
              : Stack(children: [
                  Positioned.fill(child: body),
                  Positioned(left: 0, right: 0, bottom: 0, child: _BottomBar(current: current, onSelect: go)),
                ]),
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.current, required this.onSelect});
  final Section current;
  final void Function(Section) onSelect;

  @override
  Widget build(BuildContext context) {
    final focus = context.s.focus;
    return Container(
      width: 248,
      color: C.deep.withValues(alpha: 0.6),
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Padding(padding: EdgeInsets.fromLTRB(S.xl, S.xl, S.xl, S.xl), child: Wordmark()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: S.lg),
            child: ListenableBuilder(
              listenable: focus,
              builder: (_, _) => _FocusLaunch(running: focus.running, label: focus.running ? fmtClock(focus.mode.focusMin == 0 ? focus.elapsed : focus.remaining) : 'Начать Focus', onTap: () => onSelect(Section.focus)),
            ),
          ),
          const SizedBox(height: S.lg),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: S.md), children: [
              for (final s in Section.values)
                if (s != Section.settings) _RailItem(section: s, selected: s == current, onTap: () => onSelect(s)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(S.md),
            child: _RailItem(section: Section.settings, selected: current == Section.settings, onTap: () => onSelect(Section.settings)),
          ),
        ]),
      ),
    );
  }
}

String fmtClock(int s) {
  final m = (s.abs() ~/ 60).toString().padLeft(2, '0');
  final ss = (s.abs() % 60).toString().padLeft(2, '0');
  return '$m:$ss';
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 22});
  final double size;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: size * 0.5,
          height: size * 0.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(colors: [C.text, C.ion]),
            boxShadow: [BoxShadow(color: C.ion.withValues(alpha: 0.6), blurRadius: 12)],
          ),
        ),
        SizedBox(width: size * 0.45),
        Text('PROD', style: T.h2.copyWith(fontSize: size, letterSpacing: size * 0.28, fontWeight: FontWeight.w700, fontVariations: const [FontVariation('wght', 700)])),
      ]);
}

class _FocusLaunch extends StatelessWidget {
  const _FocusLaunch({required this.running, required this.label, required this.onTap});
  final bool running;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: running ? C.plasma.withValues(alpha: 0.12) : C.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: BorderSide(color: running ? C.plasma.withValues(alpha: 0.5) : C.lineStrong)),
        child: InkWell(
          borderRadius: BorderRadius.circular(R.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: 14),
            child: Row(children: [
              _Pulse(active: running),
              const SizedBox(width: S.md),
              Expanded(child: Text(label, style: (running ? T.mono : T.h3).copyWith(color: running ? C.plasma : C.text, fontSize: 15))),
              const Icon(Icons.arrow_forward, size: 16, color: C.textDim),
            ]),
          ),
        ),
      );
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.active});
  final bool active;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  @override
  void initState() {
    super.initState();
    if (widget.active) c.repeat();
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    widget.active ? c.repeat() : c.stop();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, _) => Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.active ? C.plasma : C.ion,
            boxShadow: [BoxShadow(color: (widget.active ? C.plasma : C.ion).withValues(alpha: widget.active ? 0.8 * (1 - c.value) : 0.4), blurRadius: 4 + 10 * c.value, spreadRadius: 4 * c.value)],
          ),
        ),
      );
}

class _RailItem extends StatelessWidget {
  const _RailItem({required this.section, required this.selected, required this.onTap});
  final Section section;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Material(
          color: selected ? C.surface3.withValues(alpha: 0.8) : Colors.transparent,
          borderRadius: BorderRadius.circular(R.sm + 2),
          child: InkWell(
            borderRadius: BorderRadius.circular(R.sm + 2),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: S.md, vertical: 10),
              child: Row(children: [
                Icon(section.icon, size: 19, color: selected ? (section == Section.product ? C.nebula : C.text) : C.textDim),
                const SizedBox(width: S.md),
                Text(section.title, style: T.body.copyWith(color: selected ? C.text : C.textDim, fontWeight: selected ? FontWeight.w600 : FontWeight.w400, fontVariations: [FontVariation('wght', selected ? 600 : 400)])),
              ]),
            ),
          ),
        ),
      );
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.current, required this.onSelect});
  final Section current;
  final void Function(Section) onSelect;

  static const primary = [Section.home, Section.tasks, Section.focus, Section.product];

  @override
  Widget build(BuildContext context) {
    final more = !primary.contains(current);
    return ClipRect(
      child: Container(
        decoration: BoxDecoration(color: C.deep.withValues(alpha: 0.94), border: const Border(top: BorderSide(color: C.line))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(children: [
              for (final s in primary)
                Expanded(
                  child: s == Section.focus
                      ? Center(child: _FocusOrb(onTap: () => onSelect(s), selected: current == s))
                      : _BarItem(icon: s.icon, label: s.title, selected: current == s, onTap: () => onSelect(s)),
                ),
              Expanded(child: _BarItem(icon: Icons.grid_view_rounded, label: 'Ещё', selected: more, onTap: () => _more(context))),
            ]),
          ),
        ),
      ),
    );
  }

  void _more(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(S.lg, 0, S.lg, S.lg),
          child: GridView.count(
            shrinkWrap: true,
            crossAxisCount: 3,
            mainAxisSpacing: S.md,
            crossAxisSpacing: S.md,
            childAspectRatio: 1.15,
            children: [
              for (final s in Section.values.where((s) => !primary.contains(s)))
                Panel(
                  padding: const EdgeInsets.all(S.md),
                  onTap: () {
                    Navigator.pop(ctx);
                    onSelect(s);
                  },
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(s.icon, color: C.text),
                    const SizedBox(height: S.sm),
                    Text(s.title, style: T.small.copyWith(color: C.text), textAlign: TextAlign.center, maxLines: 2),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 22, color: selected ? C.text : C.textFaint),
          const SizedBox(height: 4),
          Text(label, style: T.label.copyWith(letterSpacing: 0.2, fontSize: 10.5, color: selected ? C.text : C.textFaint)),
        ]),
      );
}

class _FocusOrb extends StatelessWidget {
  const _FocusOrb({required this.onTap, required this.selected});
  final VoidCallback onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) {
    final focus = context.s.focus;
    return ListenableBuilder(
      listenable: focus,
      builder: (_, _) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: M.base,
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: focus.running ? [C.plasma, const Color(0xFF138C7C)] : [C.ion, C.ionDeep]),
            boxShadow: [BoxShadow(color: (focus.running ? C.plasma : C.ion).withValues(alpha: 0.45), blurRadius: 18)],
          ),
          child: Center(
            child: focus.running
                ? Text(fmtClock(focus.mode.focusMin == 0 ? focus.elapsed : focus.remaining), style: T.mono.copyWith(color: C.void_, fontSize: 11, fontWeight: FontWeight.w700))
                : const Icon(Icons.radio_button_checked, color: C.void_),
          ),
        ),
      ),
    );
  }
}
