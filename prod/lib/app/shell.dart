import 'dart:async';

import 'package:intl/intl.dart';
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

/// App sections in sidebar order. [idx] is the SIGNAL number shown in the
/// sidebar, breadcrumbs and page eyebrows.
enum Section {
  home('Главная', Icons.grid_view_outlined, '01'),
  focus('Focus', Icons.radio_button_checked, '02'),
  product('Product', Icons.auto_awesome_outlined, '03'),
  tasks('Задачи', Icons.check_circle_outline, '04'),
  goals('Цели и проекты', Icons.outlined_flag, '05'),
  notes('Заметки', Icons.notes, '06'),
  habits('Привычки', Icons.repeat, '07'),
  calendar('Календарь', Icons.calendar_today_outlined, '08'),
  analytics('Аналитика', Icons.show_chart, '09'),
  finance('Финансы', Icons.account_balance_wallet_outlined, '10'),
  settings('Настройки', Icons.tune, '11'),
  more('Ещё', Icons.more_horiz, '—');

  const Section(this.title, this.icon, this.idx);
  final String title;
  final IconData icon;
  final String idx;

  static const sidebar = [home, focus, product, tasks, goals, notes, habits, calendar, analytics, finance];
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
  int _goalsGen = 0;

  Widget _page(Section s) => _cache.putIfAbsent(
      s,
      () => switch (s) {
            Section.home => const DashboardScreen(),
            Section.focus => const FocusScreen(),
            Section.product => const ProductScreen(),
            Section.tasks => const TasksScreen(),
            Section.goals => ProjectsScreen(key: ValueKey(_goalsGen)),
            Section.notes => const NotesScreen(),
            Section.habits => const HabitsScreen(),
            Section.calendar => const CalendarScreen(),
            Section.analytics => const AnalyticsScreen(),
            Section.finance => const FinanceScreen(),
            Section.settings => const SettingsScreen(),
            Section.more => MoreScreen(onSelect: go),
          });

  void go(Section s) => setState(() {
        // Tapping the active "Цели и проекты" again returns from a project
        // detail to the list (other sections keep their state).
        if (s == current && s == Section.goals) {
          _cache.remove(s);
          _goalsGen++;
        }
        current = s;
      });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= BP.expanded;
    // "Ещё" is a phone-only hub; on a wide window it falls back to Home.
    final shown = wide && current == Section.more ? Section.home : current;
    final body = AnimatedSwitcher(
      duration: M.base,
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(position: Tween(begin: const Offset(0, 0.01), end: Offset.zero).animate(a), child: c),
      ),
      child: KeyedSubtree(key: ValueKey(shown), child: _page(shown)),
    );
    return Nav(
      go: go,
      child: Scaffold(
        body: SignalBackground(
          child: wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _Sidebar(current: shown, onSelect: go),
                  Expanded(
                    child: Column(children: [
                      _TopBar(section: shown),
                      Expanded(child: body),
                    ]),
                  ),
                ])
              : Stack(children: [
                  Positioned.fill(child: body),
                  Positioned(left: 0, right: 0, bottom: 0, child: _TabBar(current: current, onSelect: go)),
                ]),
        ),
      ),
    );
  }
}

String fmtClock(int s) {
  final m = (s.abs() ~/ 60).toString().padLeft(2, '0');
  final ss = (s.abs() % 60).toString().padLeft(2, '0');
  return '$m:$ss';
}

// ─────────────────────────────────────────────────────────────── Sidebar

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.current, required this.onSelect});
  final Section current;
  final void Function(Section) onSelect;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    // Short windows (e.g. 1280×720 laptops): compact rail so every section
    // stays visible without scrolling.
    final short = MediaQuery.sizeOf(context).height < 820;
    return Container(
      width: kSidebarWidth,
      decoration: const BoxDecoration(color: C.rail, border: Border(right: BorderSide(color: C.line))),
      child: SafeArea(
        right: false,
        child: Semantics(
          container: true,
          label: 'Разделы PROD',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: EdgeInsets.fromLTRB(26, short ? 18 : 28, 22, short ? 14 : 22),
              child: Row(children: [
                const Wordmark(size: 20),
                const Spacer(),
                Text('v$appVersion', style: T.label.copyWith(fontSize: 9.5)),
              ]),
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: _FocusMini(dense: short, onOpen: () => onSelect(Section.focus))),
            SizedBox(height: short ? 14 : 22),
            Padding(padding: const EdgeInsets.fromLTRB(26, 0, 16, 8), child: Text('РАБОЧАЯ ОБЛАСТЬ', style: T.label.copyWith(fontSize: 9.5))),
            Expanded(
              child: ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                for (final sec in Section.sidebar) _NavItem(section: sec, dense: short, selected: sec == current, onTap: () => onSelect(sec)),
              ]),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, short ? 4 : 8, 16, short ? 6 : 10),
              child: _NavItem(section: Section.settings, dense: short, selected: current == Section.settings, onTap: () => onSelect(Section.settings)),
            ),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Hairline(soft: false)),
            Padding(
              padding: EdgeInsets.fromLTRB(26, short ? 10 : 14, 16, short ? 12 : 18),
              child: Row(children: [
                Icon(s.db.encrypted ? Icons.lock_outline : Icons.lock_open, size: 12, color: C.textDim),
                const SizedBox(width: 8),
                Flexible(child: Bracket(s.db.encrypted ? 'локально · aes-256' : 'локально')),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Sidebar Focus card: live dot-matrix clock + start / open button.
class _FocusMini extends StatelessWidget {
  const _FocusMini({required this.onOpen, this.dense = false});
  final VoidCallback onOpen;
  final bool dense;
  @override
  Widget build(BuildContext context) {
    final focus = context.s.focus;
    return ListenableBuilder(
      listenable: focus,
      builder: (_, _) {
        final running = focus.running;
        final secs = running ? (focus.mode.focusMin == 0 ? focus.elapsed : focus.remaining) : focus.mode.focusMin * 60;
        final color = running ? C.ice : C.ember;
        final matrix = DotMatrix(fmtClock(secs), dot: dense ? 3 : 4, gap: 2, color: color, semanticsLabel: running ? 'Осталось ${fmtClock(secs)}' : 'Таймер ${focus.mode.focusMin} минут');
        if (dense) {
          return Panel(
            radius: 14,
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            glow: color,
            glowAt: const Alignment(1, -1),
            child: Row(children: [
              matrix,
              const Spacer(),
              RoundIconBtn(running ? Icons.open_in_new : Icons.play_arrow_rounded, tooltip: running ? 'Открыть Focus' : 'Начать Focus', filled: true, color: color, onTap: onOpen),
            ]),
          );
        }
        return Panel(
          radius: 14,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          glow: color,
          glowAt: const Alignment(1, -1),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('FOCUS', style: T.label.copyWith(fontSize: 9.5)),
              const Spacer(),
              SignalDot(color: running ? C.ice : C.mint, size: 5),
              const SizedBox(width: 6),
              Text(running ? (focus.phase.name == 'breakTime' ? 'ПЕРЕРЫВ' : 'ИДЁТ') : 'ГОТОВ', style: T.label.copyWith(fontSize: 9.5, color: running ? C.ice : C.mint)),
            ]),
            const SizedBox(height: 12),
            matrix,
            const SizedBox(height: 14),
            Btn(running ? 'Открыть Focus' : 'Начать Focus', dense: true, onPressed: onOpen),
          ]),
        );
      },
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.section, required this.selected, required this.onTap, this.dense = false});
  final Section section;
  final bool dense;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Semantics(
          button: true,
          selected: selected,
          label: section.title,
          excludeSemantics: true,
          child: Material(
            color: selected ? const Color(0x0BFFFFFF) : Colors.transparent,
            borderRadius: BorderRadius.circular(R.sm),
            child: InkWell(
              borderRadius: BorderRadius.circular(R.sm),
              onTap: onTap,
              child: SizedBox(
                height: dense ? 36 : 40,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(children: [
                    SizedBox(width: 22, child: Text(section.idx, style: T.label.copyWith(color: selected ? C.ember : C.textMute))),
                    Icon(section.icon, size: 17, color: selected ? C.text : C.textDim),
                    const SizedBox(width: 12),
                    Expanded(child: Text(section.title, style: T.body.copyWith(fontSize: 14, color: selected ? C.text : const Color(0xFFA3A6AE)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    if (selected) const SignalDot(),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Desktop top bar: breadcrumb, storage status, date and time.
class _TopBar extends StatefulWidget {
  const _TopBar({required this.section});
  final Section section;
  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final sep = T.label.copyWith(color: const Color(0xFF55585F));
    return SafeArea(
      bottom: false,
      left: false,
      child: Container(
        height: 64,
        margin: const EdgeInsets.symmetric(horizontal: S.page),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
        child: Row(children: [
          Flexible(
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'PROD'),
                TextSpan(text: '   /   ', style: sep),
                TextSpan(text: widget.section.idx, style: T.label.copyWith(color: C.ember)),
                TextSpan(text: '   /   ', style: sep),
                TextSpan(text: widget.section.title.toUpperCase(), style: T.label.copyWith(color: C.textSoft)),
              ]),
              style: T.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Spacer(),
          const SignalDot(color: C.mint, size: 6),
          const SizedBox(width: 8),
          Text('ЛОКАЛЬНО', style: T.label),
          const SizedBox(width: 24),
          Text(DateFormat('EE dd.MM · HH:mm', 'ru').format(now).toUpperCase(), style: T.label.copyWith(color: C.textSoft)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────── Phone tab bar

class _TabBar extends StatelessWidget {
  const _TabBar({required this.current, required this.onSelect});
  final Section current;
  final void Function(Section) onSelect;

  static const primary = [Section.home, Section.tasks, Section.focus, Section.product, Section.more];

  @override
  Widget build(BuildContext context) {
    final inMore = !primary.contains(current);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment(0, -0.2), colors: [Color(0xE608090B), C.ground]),
        border: Border(top: BorderSide(color: Color(0x14FFFFFF))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final s in primary)
              Expanded(
                child: s == Section.focus
                    ? _FocusOrb(onTap: () => onSelect(s))
                    : _TabItem(section: s, selected: current == s || (s == Section.more && inMore), onTap: () => onSelect(s)),
              ),
          ]),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.section, required this.selected, required this.onTap});
  final Section section;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: section.title,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 32,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(children: [
              Icon(section.icon, size: 21, color: selected ? C.text : C.textDim),
              const SizedBox(height: 5),
              Text(section.title, style: T.small.copyWith(fontSize: 10.5, color: selected ? C.text : C.textDim, fontWeight: FontWeight.w500), maxLines: 1),
              const SizedBox(height: 4),
              if (selected) const SignalDot(size: 4) else const SizedBox(height: 4),
            ]),
          ),
        ),
      );
}

class _FocusOrb extends StatelessWidget {
  const _FocusOrb({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final focus = context.s.focus;
    return ListenableBuilder(
      listenable: focus,
      builder: (_, _) {
        final running = focus.running;
        final c = running ? C.ice : C.ember;
        return Semantics(
          button: true,
          label: running ? 'Focus, идёт сессия' : 'Focus',
          excludeSemantics: true,
          child: Transform.translate(
            offset: const Offset(0, -24),
            child: Center(
              child: GestureDetector(
                onTap: onTap,
                child: AnimatedContainer(
                  duration: M.base,
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(center: const Alignment(0, -0.3), colors: [Color.lerp(c, Colors.white, 0.2)!, c]),
                    border: Border.all(color: C.ground, width: 6),
                    boxShadow: [BoxShadow(color: c.withValues(alpha: 0.6), blurRadius: 30)],
                  ),
                  child: Center(
                    child: running
                        ? Text(fmtClock(focus.mode.focusMin == 0 ? focus.elapsed : focus.remaining),
                            style: T.mono.copyWith(color: C.ground, fontSize: 10.5, fontWeight: FontWeight.w700, fontVariations: const [FontVariation('wght', 700)]))
                        : const Icon(Icons.adjust, color: C.emberInk, size: 24),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────── «Ещё»

/// Phone hub for the sections that are not in the tab bar.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.onSelect});
  final void Function(Section) onSelect;
  static const items = [Section.goals, Section.notes, Section.habits, Section.calendar, Section.analytics, Section.finance, Section.settings];

  @override
  Widget build(BuildContext context) {
    final enc = context.s.db.encrypted;
    return PageFrame(
      eyebrow: 'Навигация',
      idx: '—',
      title: 'Ещё',
      children: [
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const Hairline(soft: false),
              Semantics(
                button: true,
                label: items[i].title,
                excludeSemantics: true,
                child: InkWell(
                  onTap: () => onSelect(items[i]),
                  child: SizedBox(
                    height: 60,
                    child: Row(children: [
                      SizedBox(width: 30, child: Text(items[i].idx, style: T.label.copyWith(color: C.ember))),
                      Icon(items[i].icon, size: 19, color: C.textSoft),
                      const SizedBox(width: 14),
                      Expanded(child: Text(items[i].title, style: T.body.copyWith(fontSize: 16))),
                      const Icon(Icons.chevron_right, size: 18, color: C.textDim),
                    ]),
                  ),
                ),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 22),
        Center(child: Bracket(enc ? 'локально · aes-256' : 'локально')),
      ],
    );
  }
}
