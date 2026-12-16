import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../app/shell.dart';
import '../../data/db.dart';
import '../../design/charts.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../domain/focus_engine.dart';
import '../../platform/focus_platform.dart';
import 'profile_editor.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  /// Set by "Focus on this task" before navigating here.
  static DbRow? preselect;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  void update(VoidCallback fn) => setState(fn);
  FocusMode mode = FocusMode.pomodoro;
  int minutes = 25;
  int breakMin = 5;
  Strictness strictness = Strictness.standard;
  DbRow? task;
  String? profileId;
  bool? permission;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final p = context.s.platform;
    if (!p.caps.usageStats) return;
    final ok = await p.hasPermission();
    if (mounted) setState(() => permission = ok);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    if (FocusScreen.preselect != null) {
      task = FocusScreen.preselect;
      FocusScreen.preselect = null;
    }
    return ListenableBuilder(
      listenable: Listenable.merge([s.focus, s.db.watch(['focus_sessions', 'focus_profiles', 'tasks'])]),
      builder: (context, _) {
        final f = s.focus;
        final wide = MediaQuery.sizeOf(context).width >= BP.expanded;
        final left = f.running ? _Running(engine: f) : _Setup(state: this);
        final right = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _TodayStats(),
          const SizedBox(height: S.lg),
          _PlatformCard(caps: s.platform.caps, permission: permission, onGrant: () async {
            await s.platform.requestPermission();
            await Future<void>.delayed(const Duration(seconds: 1));
            _checkPermission();
          }),
          const SizedBox(height: S.lg),
          _History(),
        ]);
        return PageFrame(
          idx: '02',
          eyebrow: 'Концентрация',
          title: 'Focus',
          children: [
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 11, child: left), const SizedBox(width: S.lg), Expanded(flex: 10, child: right)])
            else ...[left, const SizedBox(height: S.lg), right],
          ],
        );
      },
    );
  }

  Future<void> start() async {
    final s = context.s;
    final profile = profileId == null ? null : s.db.get('focus_profiles', profileId!);
    await s.notifier.requestPermission();
    await s.focus.start(mode: mode, minutes: mode == FocusMode.free ? 0 : minutes, breakMinutes: breakMin, task: task, profile: profile, strictness: strictness);
  }
}

class _Setup extends StatelessWidget {
  const _Setup({required this.state});
  final _FocusScreenState state;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = state;
    final profiles = s.db.query('focus_profiles', orderBy: 'created_at');
    final openTasks = s.ws.openTasks().take(40).toList();
    final compact = MediaQuery.sizeOf(context).width < BP.compact;
    void set(VoidCallback fn) => st.update(fn);
    final free = st.mode == FocusMode.free;
    return Panel(
      padding: EdgeInsets.all(compact ? S.lg : S.xl),
      glow: C.ice,
      glowAt: const Alignment(0, -0.45),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Eyebrow(st.mode.title, idx: '01')),
          RoundIconBtn(Icons.tune, tooltip: 'Профили и приложения', size: 36, onTap: () => showProfileEditor(context, profile: st.profileId == null ? null : s.db.get('focus_profiles', st.profileId!))),
        ]),
        SizedBox(height: compact ? S.lg : S.xl),
        LayoutBuilder(
          builder: (context, c) => Center(
            child: FocusDial(
              size: math.min(compact ? 230.0 : 270.0, c.maxWidth * 0.8),
              progress: 0,
              text: free ? '00:00' : '${st.minutes.toString().padLeft(2, '0')}:00',
              caption: free ? 'свободный таймер' : 'минут фокуса',
              label: free ? 'Свободный таймер' : '${st.minutes} минут фокуса',
            ),
          ),
        ),
        SizedBox(height: compact ? S.lg : S.xl),
        Center(child: Btn('Начать сессию', icon: Icons.play_arrow_rounded, onPressed: st.start)),
        const SizedBox(height: S.xl),
        const Hairline(soft: false),
        const SizedBox(height: S.lg),
        const Eyebrow('Режим'),
        const SizedBox(height: S.md),
        Wrap(spacing: S.sm, runSpacing: S.sm, children: [
          for (final m in FocusMode.values)
            Tag(m.title, selected: st.mode == m, onTap: () => set(() {
                  st.mode = m;
                  if (m != FocusMode.free) {
                    st.minutes = m.focusMin;
                    st.breakMin = m.breakMin;
                  }
                })),
        ]),
        if (!free) ...[
          const SizedBox(height: S.lg),
          Flex(
            direction: compact ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: compact ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
            children: [
              _flex(compact, LedSlider(label: 'Фокус', value: st.minutes, min: 5, max: 180, step: 5, onChanged: (v) => set(() => st.minutes = v))),
              SizedBox(width: S.xl, height: S.lg),
              _flex(compact, LedSlider(label: 'Перерыв', value: st.breakMin, min: 0, max: 30, onChanged: (v) => set(() => st.breakMin = v))),
            ],
          ),
        ],
        const SizedBox(height: S.lg),
        Flex(
          direction: compact ? Axis.vertical : Axis.horizontal,
          crossAxisAlignment: compact ? CrossAxisAlignment.stretch : CrossAxisAlignment.start,
          children: [
            _flex(
              compact,
              DropdownButtonFormField<String?>(
                initialValue: openTasks.any((t) => t['id'] == st.task?['id']) ? (st.task!['id'] as String?) : null,
                isExpanded: true,
                style: T.body,
                decoration: const InputDecoration(labelText: 'Задача', prefixIcon: Icon(Icons.task_alt, size: 18)),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Без задачи')),
                  for (final t in openTasks) DropdownMenuItem(value: t['id'] as String, child: Text(t['title'] as String, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => set(() => st.task = v == null ? null : s.db.get('tasks', v)),
              ),
            ),
            const SizedBox(width: S.md, height: S.md),
            _flex(
              compact,
              DropdownButtonFormField<String?>(
                initialValue: profiles.any((p) => p['id'] == st.profileId) ? st.profileId : null,
                isExpanded: true,
                style: T.body,
                decoration: const InputDecoration(labelText: 'Рабочий профиль', prefixIcon: Icon(Icons.tune, size: 18)),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Без профиля')),
                  for (final p in profiles) DropdownMenuItem(value: p['id'] as String, child: Text(p['name'] as String, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) => set(() {
                  st.profileId = v;
                  final p = v == null ? null : s.db.get('focus_profiles', v);
                  if (p != null) {
                    st.mode = FocusMode.values.firstWhere((m) => m.name == p['mode'], orElse: () => FocusMode.pomodoro);
                    st.minutes = st.mode == FocusMode.free ? st.minutes : (p['focus_minutes'] as int? ?? st.mode.focusMin);
                    if (st.mode != FocusMode.free && st.mode.focusMin != 25) st.minutes = st.mode.focusMin;
                    st.strictness = Strictness.values.firstWhere((x) => x.name == p['strictness'], orElse: () => Strictness.standard);
                  }
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: S.lg),
        const Eyebrow('Уровень контроля'),
        const SizedBox(height: S.md),
        Wrap(spacing: S.lg, runSpacing: S.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Segmented<Strictness>(items: [for (final x in Strictness.values) (x, x.title)], value: st.strictness, onChanged: (x) => set(() => st.strictness = x)),
          Text(st.strictness.hint, style: T.small.copyWith(color: st.strictness == Strictness.strict ? C.rose : C.textDim)),
        ]),
      ]),
    );
  }

  static Widget _flex(bool compact, Widget w) => compact ? w : Expanded(child: w);
}

class _Running extends StatelessWidget {
  const _Running({required this.engine});
  final FocusEngine engine;

  @override
  Widget build(BuildContext context) {
    final f = engine;
    final isBreak = f.phase == FocusPhase.breakTime;
    final lost = f.distractingApp != null;
    final color = isBreak ? C.mint : (lost ? C.rose : C.ice);
    final free = f.mode == FocusMode.free;
    final clock = free ? fmtClock(f.elapsed) : fmtClock(f.remaining);
    final compact = MediaQuery.sizeOf(context).width < BP.compact;
    final status = isBreak ? 'Перерыв' : (f.paused ? 'Пауза' : 'Сессия идёт');
    return Panel(
      padding: EdgeInsets.all(compact ? S.lg : S.xl),
      glow: color,
      glowAt: const Alignment(0, -0.45),
      accent: lost ? C.rose : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Eyebrow(f.mode.title, idx: '01')),
          SignalDot(color: color),
          const SizedBox(width: 6),
          Text(status.toUpperCase(), style: T.label.copyWith(color: color)),
        ]),
        SizedBox(height: compact ? S.lg : S.xl),
        LayoutBuilder(
          builder: (context, c) => Center(
            child: FocusDial(
              size: math.min(compact ? 240.0 : 290.0, c.maxWidth * 0.82),
              progress: free ? (f.elapsed % 3600) / 3600 : f.progress,
              text: clock,
              caption: isBreak ? 'перерыв' : (free ? 'прошло' : 'осталось'),
              color: color,
              label: '$status, ${free ? 'прошло' : 'осталось'} $clock',
            ),
          ),
        ),
        const SizedBox(height: S.lg),
        Text(f.task?['title'] as String? ?? 'Сессия без задачи', style: T.h2, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
        const SizedBox(height: S.lg),
        Row(children: [
          Expanded(child: Metric(label: 'В фокусе', value: fmtDuration(f.totalFocused))),
          Expanded(child: Metric(label: 'Отвлечений', value: '${f.distractions}', color: f.distractions > 0 ? C.rose : C.text)),
          Expanded(child: Metric(label: 'Циклов', value: '${f.cycles}')),
        ]),
        if (lost) ...[
          const SizedBox(height: S.lg),
          Container(
            padding: const EdgeInsets.all(S.md),
            decoration: BoxDecoration(color: C.rose.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(R.md), border: Border.all(color: C.rose.withValues(alpha: 0.3))),
            child: Text('Ты теряешь фокус. Вернись к своей цели.', style: T.body.copyWith(color: C.rose)),
          ),
        ],
        const SizedBox(height: S.xl),
        Wrap(spacing: S.md, runSpacing: S.md, alignment: WrapAlignment.center, children: [
          Btn(f.paused ? 'Продолжить' : 'Пауза', kind: BtnKind.ghost, icon: f.paused ? Icons.play_arrow : Icons.pause, onPressed: f.togglePause),
          if (free || isBreak)
            Btn('Завершить', icon: Icons.check, onPressed: () => _finish(context, 'completed'))
          else
            Btn('Остановить', kind: BtnKind.danger, icon: Icons.stop, onPressed: () => _finish(context, 'stopped')),
        ]),
      ]),
    );
  }

  Future<void> _finish(BuildContext context, String outcome) async {
    final s = context.s;
    await s.focus.stop(outcome: outcome);
    final id = s.focus.lastSessionId;
    if (id == null || !context.mounted) return;
    final c = await promptText(context, title: 'Комментарий к сессии', hint: 'Что получилось? (необязательно)', multiline: true);
    if (c != null && c.isNotEmpty) s.focus.addComment(id, c);
  }
}

class _TodayStats extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final days = s.analytics.daysBack(7);
    final f = s.analytics.focusByDay(days);
    final today = f.last;
    final total = f.fold(0, (a, d) => a + d.focusedSeconds);
    Widget stat(String label, String value, Color color) => Expanded(
          child: Semantics(
            label: '$label: $value',
            excludeSemantics: true,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label.toUpperCase(), style: T.label, maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 12),
              DotMatrix(value, dot: 4.2, gap: 2, color: color, glow: color == C.ice),
            ]),
          ),
        );
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          stat('Сегодня, мин', '${today.focusedSeconds ~/ 60}', C.ice),
          stat('Сессии', '${today.sessions}', C.textSoft),
          stat('Отвлечений', '${today.distractions}', today.distractions > 0 ? C.rose : C.textSoft),
        ]),
        const SizedBox(height: S.lg),
        const Hairline(),
        const SizedBox(height: S.md),
        Row(children: [
          Expanded(child: Text('7 ДНЕЙ', style: T.label)),
          Text(fmtDuration(total).toUpperCase(), style: T.label.copyWith(color: C.ice)),
        ]),
        const SizedBox(height: S.md),
        BarSeriesChart(
          labels: days.map((d) => DateFormat('E', 'ru').format(parseDay(d))).toList(),
          values: f.map((d) => d.focusedSeconds / 60).toList(),
          color: C.ice,
          height: 96,
          format: (v) => fmtDuration((v * 60).round()),
        ),
      ]),
    );
  }
}

class _PlatformCard extends StatelessWidget {
  const _PlatformCard({required this.caps, required this.permission, required this.onGrant});
  final FocusCaps caps;
  final bool? permission;
  final VoidCallback onGrant;
  @override
  Widget build(BuildContext context) {
    final needs = caps.usageStats && permission == false;
    return Panel(
      accent: needs ? C.ember : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: C.sunken, borderRadius: BorderRadius.circular(R.sm), border: Border.all(color: C.line)),
          child: Icon(needs ? Icons.lock_outline : Icons.desktop_windows_outlined, size: 18, color: needs ? C.ember : C.textSoft),
        ),
        const SizedBox(width: S.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(switch (caps.platform) { 'android' => 'Мониторинг Android', 'windows' => 'Мониторинг Windows', 'ios' => 'Focus на iPhone', _ => 'Мониторинг приложений' }, style: T.h3),
            const SizedBox(height: 4),
            Text(caps.limitations, style: T.small),
            if (needs) ...[
              const SizedBox(height: S.md),
              Text('Без разрешения PROD не видит другие приложения: работает таймер и учёт ухода из PROD.', style: T.small.copyWith(color: C.ember)),
              const SizedBox(height: S.md),
              Btn('Выдать доступ к статистике', dense: true, onPressed: onGrant),
            ],
            if (!kIsWeb && Platform.isAndroid && permission == true) ...[
              const SizedBox(height: S.md),
              Btn('Оптимизация батареи', kind: BtnKind.ghost, dense: true, onPressed: () => (context.s.platform as AndroidFocusPlatform).openBatterySettings()),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _History extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final rows = s.db.query('focus_sessions', where: "outcome != 'running'", orderBy: 'started_at DESC', limit: 30);
    final weekAgo = DateTime.now().subtract(const Duration(days: 7)).millisecondsSinceEpoch;
    final week = rows.where((r) => (r['started_at'] as int) >= weekAgo).length;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CardHeader('История сессий', trailing: Bracket('$week за неделю')),
        if (rows.isEmpty) Text('Здесь появятся завершённые сессии.', style: T.small),
        for (final (i, r) in rows.indexed) ...[if (i > 0) const Hairline(), _SessionRow(r)],
      ]),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow(this.r);
  final DbRow r;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final start = DateTime.fromMillisecondsSinceEpoch(r['started_at'] as int);
    final end = r['ended_at'] == null ? null : DateTime.fromMillisecondsSinceEpoch(r['ended_at'] as int);
    final task = r['task_id'] == null ? null : s.db.get('tasks', r['task_id'] as String, includeDeleted: true);
    final outcome = r['outcome'] as String;
    final apps = ((r['apps'] as Map?) ?? {}).cast<String, Object?>();
    final top = apps.entries.toList()..sort((a, b) => (b.value as num).compareTo(a.value as num));
    final ok = outcome == 'completed';
    final dist = r['distractions'] as int;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      leading: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(shape: BoxShape.circle, color: (ok ? C.mint : C.textFaint).withValues(alpha: 0.14)),
        child: Icon(ok ? Icons.check : (outcome == 'interrupted' ? Icons.priority_high : Icons.stop), size: 15, color: ok ? C.mint : C.textDim),
      ),
      title: Text(task?['title'] as String? ?? 'Сессия без задачи', style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text('${DateFormat('d MMM', 'ru').format(start)} · ${DateFormat('HH:mm').format(start)}${end == null ? '' : '–${DateFormat('HH:mm').format(end)}'}', style: T.small),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(fmtDuration(r['focused_seconds'] as int, short: true).toUpperCase(), style: T.label.copyWith(color: C.text)),
        const SizedBox(width: S.lg),
        SizedBox(width: 58, child: Text('отвл. $dist'.toUpperCase(), textAlign: TextAlign.end, style: T.label.copyWith(color: dist > 0 ? C.rose : C.textDim))),
      ]),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Режим: ${FocusMode.values.firstWhere((m) => m.name == r['mode'], orElse: () => FocusMode.pomodoro).title} · план: ${r['planned_minutes']} мин · ${r['platform']}', style: T.small),
            if ((r['comment'] as String).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('«${r['comment']}»', style: T.small.copyWith(color: C.text))),
            if (top.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Приложения: ${top.take(4).map((e) => '${e.key} ${fmtDuration((e.value as num).toInt())}').join(', ')}', style: T.small)),
            const SizedBox(height: S.sm),
          ]),
        ),
      ],
    );
  }
}
