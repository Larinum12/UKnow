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

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int period = 7;
  bool importing = false;

  @override
  void initState() {
    super.initState();
    _import();
  }

  Future<void> _import() async {
    setState(() => importing = true);
    try {
      await context.s.focus.importUsage(days: 30);
    } catch (_) {}
    if (mounted) setState(() => importing = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: s.db.watch(['focus_sessions', 'app_usage', 'tasks', 'habit_logs', 'app_categories']),
      builder: (context, _) {
        final an = s.analytics;
        final days = an.daysBack(period);
        final prevDays = an.daysBack(period, end: parseDay(days.first).subtract(const Duration(days: 1)));
        final focus = an.focusByDay(days);
        final prevFocus = an.focusByDay(prevDays);
        final apps = an.appUsage(days.first, days.last);
        final cats = an.categoryTotals(apps);
        final pvf = an.planVsFact(days);
        final tasksDone = an.tasksDoneByDay(days);
        final screen = an.screenTimeSeries(days);
        int sum(List<int> l) => l.fold(0, (a, b) => a + b);
        final fMin = focus.fold<int>(0, (a, d) => a + d.focusedSeconds);
        final pfMin = prevFocus.fold<int>(0, (a, d) => a + d.focusedSeconds);
        final distr = focus.fold<int>(0, (a, d) => a + d.distractions);
        final labelFmt = period <= 7 ? DateFormat('E', 'ru') : DateFormat('d.MM');
        final step = period <= 14 ? 1 : (period <= 30 ? 3 : 7);
        List<String> labels() => [for (var i = 0; i < days.length; i++) i % step == 0 || i == days.length - 1 ? labelFmt.format(parseDay(days[i])) : ''];
        final byHour = an.focusByHour(period);
        final sortedCats = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

        return PageFrame(
          eyebrow: 'Реальная картина',
          title: 'Аналитика',
          actions: [
            if (importing) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            for (final p in const [1, 7, 30, 90]) Tag(p == 1 ? 'День' : '$p дн', selected: period == p, color: C.ion, onTap: () => setState(() => period = p)),
          ],
          children: [
            AdaptiveGrid(minTile: 200, children: [
              Panel(child: Metric(label: 'Фокус', value: fmtDuration(fMin), sub: _delta(fMin, pfMin, 'к прошлому периоду'), color: C.plasma)),
              Panel(child: Metric(label: 'Экранное время', value: fmtDuration(sum(screen)), sub: s.platform.caps.usageStats ? 'по данным устройства' : 'нет данных на этом устройстве')),
              Panel(child: Metric(label: 'Задач выполнено', value: '${sum(tasksDone)}', sub: _delta(sum(tasksDone), sum(an.tasksDoneByDay(prevDays)), 'к прошлому периоду'))),
              Panel(child: Metric(label: 'Отвлечений', value: '$distr', color: distr > 0 ? C.flare : C.text, sub: 'в Focus-сессиях')),
            ]),
            const SectionTitle('План и факт'),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _PlanBar(label: 'Запланировано (оценки задач + рабочие блоки)', minutes: pvf.plannedMin, max: _max([pvf.plannedMin, pvf.focusedMin, pvf.distractingMin, pvf.productiveMin]), color: C.ion),
                _PlanBar(label: 'Фактически в Focus', minutes: pvf.focusedMin, max: _max([pvf.plannedMin, pvf.focusedMin, pvf.distractingMin, pvf.productiveMin]), color: C.plasma),
                _PlanBar(label: 'В продуктивных приложениях', minutes: pvf.productiveMin, max: _max([pvf.plannedMin, pvf.focusedMin, pvf.distractingMin, pvf.productiveMin]), color: C.aurora),
                _PlanBar(label: 'В отвлекающих приложениях', minutes: pvf.distractingMin, max: _max([pvf.plannedMin, pvf.focusedMin, pvf.distractingMin, pvf.productiveMin]), color: C.flare),
                const SizedBox(height: S.sm),
                Row(children: [
                  Expanded(child: Text('Попросите Product объяснить расхождение и предложить корректировки.', style: T.small)),
                  Btn('Спросить Product', dense: true, kind: BtnKind.ghost, icon: Icons.auto_awesome, onPressed: () => Nav.to(context, Section.product)),
                ]),
              ]),
            ),
            if (period > 1) ...[
              const SectionTitle('Динамика'),
              AdaptiveGrid(minTile: 420, children: [
                Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Минуты фокуса', style: T.h3),
                  const SizedBox(height: S.md),
                  BarSeriesChart(labels: labels(), values: focus.map((d) => d.focusedSeconds / 60).toList(), color: C.plasma, format: (v) => fmtDuration((v * 60).round())),
                ])),
                Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Экранное время и выполненные задачи', style: T.h3),
                  const SizedBox(height: S.md),
                  LineChart(series: [screen.map((x) => x / 60.0).toList(), tasksDone.map((x) => x * 30.0).toList()], colors: const [C.solar, C.aurora]),
                  const SizedBox(height: S.sm),
                  Wrap(spacing: S.lg, children: [
                    _Legend(C.solar, 'экранное время, мин'),
                    _Legend(C.aurora, 'задачи (×30 для масштаба)'),
                  ]),
                ])),
              ]),
            ],
            const SectionTitle('Время по категориям'),
            AdaptiveGrid(minTile: 420, children: [
              Panel(
                child: cats.isEmpty
                    ? _NoUsage(caps: s.platform.caps.limitations)
                    : DonutChart(
                        values: sortedCats.map((e) => e.value.toDouble()).toList(),
                        labels: sortedCats.map((e) => appCategories[e.key] ?? e.key).toList(),
                        center: Text(fmtDuration(sortedCats.fold(0, (a, e) => a + e.value), short: true), style: T.mono.copyWith(color: C.text)),
                      ),
              ),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [Expanded(child: Text('Приложения', style: T.h3)), Text('нажмите, чтобы сменить категорию', style: T.small)]),
                  const SizedBox(height: S.sm),
                  if (apps.isEmpty) Text('Нет данных об использовании приложений.', style: T.small),
                  for (final a in apps.take(12))
                    InkWell(
                      onTap: () => _recategorize(context, a),
                      child: RankList(
                        items: [(a.name, a.foreground.toDouble(), _catColor(a.category))],
                        format: (v) => '${fmtDuration(v.round())}  ·  ${appCategories[a.category]}',
                      ),
                    ),
                ]),
              ),
            ]),
            if (period > 1) ...[
              const SectionTitle('Когда вы концентрируетесь'),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  BarSeriesChart(labels: [for (var h = 0; h < 24; h++) h % 3 == 0 ? '$h' : ''], values: byHour.map((x) => x / 60.0).toList(), color: C.nebula, height: 120, highlightLast: false, format: (v) => fmtDuration((v * 60).round())),
                  const SizedBox(height: S.sm),
                  Text('Минуты фокуса по часу начала сессии.', style: T.small),
                ]),
              ),
              const SectionTitle('Привычки'),
              Panel(child: Row(children: [
                Ring(value: an.habitRate(days), size: 64, color: C.aurora, child: Text('${(an.habitRate(days) * 100).round()}%', style: T.mono.copyWith(color: C.text, fontSize: 12))),
                const SizedBox(width: S.lg),
                Expanded(child: Text('Выполнение привычек относительно недельного плана за период.', style: T.bodyDim)),
              ])),
            ],
          ],
        );
      },
    );
  }

  static int _max(List<int> l) => l.fold(1, (a, b) => b > a ? b : a);

  String _delta(int now, int prev, String suffix) {
    if (prev == 0) return now == 0 ? 'нет данных для сравнения' : 'новый показатель';
    final d = ((now - prev) / prev * 100).round();
    return '${d >= 0 ? '+' : ''}$d% $suffix';
  }

  Color _catColor(String c) => switch (c) {
        'work' || 'code' || 'study' => C.plasma,
        'social' || 'entertainment' => C.flare,
        'communication' => C.ion,
        _ => C.textDim,
      };

  void _recategorize(BuildContext context, AppUsageStat a) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(S.xl, 0, S.xl, S.xl),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.name, style: T.h2),
            Text('Категория влияет на расчёт продуктивного и отвлекающего времени.', style: T.small),
            const SizedBox(height: S.lg),
            Wrap(spacing: S.sm, runSpacing: S.sm, children: [
              for (final e in appCategories.entries)
                Tag(e.value, selected: a.category == e.key, color: C.ion, onTap: () {
                  context.s.analytics.setCategory(a.appId, e.key, displayName: a.name);
                  Navigator.pop(ctx);
                }),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _PlanBar extends StatelessWidget {
  const _PlanBar({required this.label, required this.minutes, required this.max, required this.color});
  final String label;
  final int minutes;
  final int max;
  final Color color;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: S.md),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(label, style: T.small.copyWith(color: C.text))), Text(fmtDuration(minutes * 60), style: T.mono)]),
          const SizedBox(height: 6),
          Bar(value: minutes / max, color: color, height: 8),
        ]),
      );
}

class _Legend extends StatelessWidget {
  const _Legend(this.c, this.t);
  final Color c;
  final String t;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 10, height: 3, color: c), const SizedBox(width: 6), Text(t, style: T.small)]);
}

class _NoUsage extends StatelessWidget {
  const _NoUsage({required this.caps});
  final String caps;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Нет данных об экранном времени', style: T.h3),
        const SizedBox(height: S.sm),
        Text(caps, style: T.small),
        const SizedBox(height: S.sm),
        Text('Данные с Android и Windows можно перенести сюда через экспорт/импорт.', style: T.small),
      ]);
}
