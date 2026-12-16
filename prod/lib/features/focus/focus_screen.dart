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
          eyebrow: 'Концентрация',
          title: 'Focus',
          children: [
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 5, child: left), const SizedBox(width: S.xl), Expanded(flex: 4, child: right)])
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
    void set(VoidCallback fn) => st.update(fn);
    return Panel(
      padding: const EdgeInsets.all(S.xl),
      accent: C.plasma,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: SizedBox(
            width: 240,
            height: 240,
            child: CustomPaint(
              painter: RingPainter(0, C.plasma, 3, track: C.surface3),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(st.mode == FocusMode.free ? '∞' : '${st.minutes}', style: T.metricXL),
                  Text(st.mode == FocusMode.free ? 'свободный таймер' : 'минут фокуса', style: T.small),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: S.xl),
        const Eyebrow('Режим'),
        const SizedBox(height: S.sm),
        Wrap(spacing: S.sm, runSpacing: S.sm, children: [
          for (final m in FocusMode.values)
            Tag(m.title, selected: st.mode == m, color: C.plasma, onTap: () => set(() {
                  st.mode = m;
                  if (m != FocusMode.free) {
                    st.minutes = m.focusMin;
                    st.breakMin = m.breakMin;
                  }
                })),
        ]),
        if (st.mode != FocusMode.free) ...[
          const SizedBox(height: S.lg),
          Row(children: [
            Expanded(child: Text('Фокус: ${st.minutes} мин', style: T.small)),
            Expanded(child: Text('Перерыв: ${st.breakMin} мин', style: T.small, textAlign: TextAlign.end)),
          ]),
          Slider(value: st.minutes.toDouble(), min: 5, max: 180, divisions: 35, onChanged: (v) => set(() => st.minutes = v.round())),
          Slider(value: st.breakMin.toDouble(), min: 0, max: 30, divisions: 30, onChanged: (v) => set(() => st.breakMin = v.round())),
        ],
        const SizedBox(height: S.md),
        DropdownButtonFormField<String?>(
          initialValue: openTasks.any((t) => t['id'] == st.task?['id']) ? (st.task!['id'] as String?) : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Задача'),
          items: [
            const DropdownMenuItem(value: null, child: Text('Без задачи')),
            for (final t in openTasks) DropdownMenuItem(value: t['id'] as String, child: Text(t['title'] as String, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => set(() => st.task = v == null ? null : s.db.get('tasks', v)),
        ),
        const SizedBox(height: S.md),
        Row(children: [
          Expanded(
            child: DropdownButtonFormField<String?>(
              initialValue: profiles.any((p) => p['id'] == st.profileId) ? st.profileId : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Рабочий профиль'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Без профиля')),
                for (final p in profiles) DropdownMenuItem(value: p['id'] as String, child: Text(p['name'] as String)),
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
          const SizedBox(width: S.sm),
          IconButton(
            tooltip: 'Профили и приложения',
            icon: const Icon(Icons.tune, color: C.textDim),
            onPressed: () => showProfileEditor(context, profile: st.profileId == null ? null : s.db.get('focus_profiles', st.profileId!)),
          ),
        ]),
        const SizedBox(height: S.lg),
        const Eyebrow('Уровень контроля'),
        const SizedBox(height: S.sm),
        Wrap(spacing: S.sm, runSpacing: S.sm, children: [
          for (final x in Strictness.values) Tag(x.title, selected: st.strictness == x, color: x == Strictness.strict ? C.flare : C.solar, onTap: () => set(() => st.strictness = x)),
        ]),
        const SizedBox(height: 6),
        Text(st.strictness.hint, style: T.small),
        const SizedBox(height: S.xl),
        Center(child: Btn('Начать сессию', kind: BtnKind.focus, icon: Icons.play_arrow_rounded, onPressed: st.start)),
      ]),
    );
  }
}

class _Running extends StatelessWidget {
  const _Running({required this.engine});
  final FocusEngine engine;

  @override
  Widget build(BuildContext context) {
    final f = engine;
    final isBreak = f.phase == FocusPhase.breakTime;
    final color = isBreak ? C.ion : (f.distractingApp != null ? C.flare : C.plasma);
    final clock = f.mode == FocusMode.free ? fmtClock(f.elapsed) : fmtClock(f.remaining);
    return Panel(
      padding: const EdgeInsets.all(S.xl),
      accent: color,
      child: Column(children: [
        Eyebrow(isBreak ? 'Перерыв' : (f.paused ? 'Пауза' : 'Сессия идёт'), color: color),
        const SizedBox(height: S.lg),
        SizedBox(
          width: 280,
          height: 280,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: CustomPaint(painter: RingPainter(f.mode == FocusMode.free ? 1 : f.progress, color, 4, glow: true))),
            if (!f.paused) Positioned.fill(child: _Orbit(color: color)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(clock, style: T.metricXL.copyWith(fontSize: 60)),
              const SizedBox(height: 6),
              Text(f.task?['title'] as String? ?? f.mode.title, style: T.bodyDim, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ]),
        ),
        const SizedBox(height: S.xl),
        Wrap(spacing: S.xxl, runSpacing: S.md, alignment: WrapAlignment.center, children: [
          Metric(label: 'В фокусе', value: fmtDuration(f.totalFocused)),
          Metric(label: 'Отвлечений', value: '${f.distractions}', color: f.distractions > 0 ? C.flare : C.text),
          Metric(label: 'Циклов', value: '${f.cycles}'),
        ]),
        if (f.distractingApp != null) ...[
          const SizedBox(height: S.lg),
          Container(
            padding: const EdgeInsets.all(S.md),
            decoration: BoxDecoration(color: C.flare.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(R.md)),
            child: Text('Ты теряешь фокус. Вернись к своей цели.', style: T.body.copyWith(color: C.flare)),
          ),
        ],
        const SizedBox(height: S.xl),
        Wrap(spacing: S.md, runSpacing: S.md, alignment: WrapAlignment.center, children: [
          Btn(f.paused ? 'Продолжить' : 'Пауза', kind: BtnKind.ghost, icon: f.paused ? Icons.play_arrow : Icons.pause, onPressed: f.togglePause),
          if (f.mode == FocusMode.free || isBreak)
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

class _Orbit extends StatefulWidget {
  const _Orbit({required this.color});
  final Color color;
  @override
  State<_Orbit> createState() => _OrbitState();
}

class _OrbitState extends State<_Orbit> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, _) => CustomPaint(painter: _OrbitPainter(c.value, widget.color)),
      );
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.t, this.color);
  final double t;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 26;
    final a = t * math.pi * 2;
    final p = c + Offset(math.cos(a), math.sin(a)) * r;
    canvas.drawCircle(p, 3, Paint()..color = color);
    canvas.drawCircle(p, 9, Paint()
      ..color = color.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
  }

  @override
  bool shouldRepaint(_OrbitPainter o) => o.t != t;
}

class _TodayStats extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final days = s.analytics.daysBack(7);
    final f = s.analytics.focusByDay(days);
    final today = f.last;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Metric(label: 'Сегодня в фокусе', value: fmtDuration(today.focusedSeconds), color: C.plasma)),
          Expanded(child: Metric(label: 'Сессий', value: '${today.sessions}')),
          Expanded(child: Metric(label: 'Отвлечений', value: '${today.distractions}')),
        ]),
        const SizedBox(height: S.lg),
        BarSeriesChart(
          labels: days.map((d) => DateFormat('E', 'ru').format(parseDay(d))).toList(),
          values: f.map((d) => d.focusedSeconds / 60).toList(),
          color: C.plasma,
          height: 110,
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
      accent: needs ? C.solar : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(needs ? Icons.lock_outline : Icons.shield_outlined, size: 18, color: needs ? C.solar : C.textDim),
          const SizedBox(width: S.sm),
          Text(switch (caps.platform) { 'android' => 'Мониторинг Android', 'windows' => 'Мониторинг Windows', 'ios' => 'Focus на iPhone', _ => 'Мониторинг' }, style: T.h3),
        ]),
        const SizedBox(height: S.sm),
        Text(caps.limitations, style: T.small),
        if (needs) ...[
          const SizedBox(height: S.md),
          Text('Без разрешения PROD не видит другие приложения: работает таймер и учёт ухода из PROD.', style: T.small.copyWith(color: C.solar)),
          const SizedBox(height: S.md),
          Btn('Выдать доступ к статистике', dense: true, onPressed: onGrant),
        ],
        if (!kIsWeb && Platform.isAndroid && permission == true) ...[
          const SizedBox(height: S.md),
          Btn('Оптимизация батареи', kind: BtnKind.ghost, dense: true, onPressed: () => (context.s.platform as AndroidFocusPlatform).openBatterySettings()),
        ],
      ]),
    );
  }
}


class _History extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final rows = s.db.query('focus_sessions', where: "outcome != 'running'", orderBy: 'started_at DESC', limit: 30);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('История сессий', style: T.h3),
        const SizedBox(height: S.sm),
        if (rows.isEmpty) Text('Здесь появятся завершённые сессии.', style: T.small),
        for (final r in rows) _SessionRow(r),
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
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      title: Text(task?['title'] as String? ?? 'Сессия без задачи', style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
          '${DateFormat('d MMM, HH:mm', 'ru').format(start)}${end == null ? '' : '–${DateFormat('HH:mm').format(end)}'} · ${fmtDuration(r['focused_seconds'] as int)} · отвлечений: ${r['distractions']}',
          style: T.small),
      trailing: Icon(outcome == 'completed' ? Icons.check_circle : (outcome == 'interrupted' ? Icons.error_outline : Icons.stop_circle_outlined),
          size: 18, color: outcome == 'completed' ? C.aurora : C.textFaint),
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
