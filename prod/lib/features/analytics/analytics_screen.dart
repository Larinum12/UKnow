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
import '../dashboard/dashboard_screen.dart' show plural;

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

        final usage = s.platform.caps.usageStats || sum(screen) > 0;
        final mx = _max([pvf.plannedMin, pvf.focusedMin, pvf.distractingMin, pvf.productiveMin]);
        final periodLabel = period == 1 ? 'сегодня' : 'за $period ${plural(period, 'день', 'дня', 'дней')}';
        final peakHour = byHour.isEmpty ? -1 : byHour.indexOf(byHour.reduce((a, b) => a > b ? a : b));
        return PageFrame(
          idx: '09',
          eyebrow: 'Реальная картина',
          title: 'Аналитика',
          actions: [
            if (importing) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.5)),
            Segmented<int>(items: const [(1, 'День'), (7, '7 дн'), (30, '30 дн'), (90, '90 дн')], value: period, onChanged: (p) => setState(() => period = p)),
          ],
          children: [
            AdaptiveGrid(minTile: MediaQuery.sizeOf(context).width < BP.compact ? 150 : 220, gap: S.md, children: [
              _Kpi(label: 'Фокус', value: fmtDuration(fMin), sub: '$periodLabel · ${_delta(fMin, pfMin, 'к прошлому')}', color: C.ice),
              _Kpi(label: 'Экранное время', value: usage ? fmtDuration(sum(screen)) : '—', sub: usage ? 'по данным устройства' : 'нет данных на этом устройстве', color: usage ? C.text : C.textDim),
              _Kpi(label: 'Задач выполнено', value: '${sum(tasksDone)}', sub: '$periodLabel · ${_delta(sum(tasksDone), sum(an.tasksDoneByDay(prevDays)), 'к прошлому')}'),
              _Kpi(label: 'Отвлечений', value: '$distr', color: distr > 0 ? C.rose : C.text, sub: 'в Focus-сессиях'),
            ]),
            SectionTitle('План и факт', idx: 'A'),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _PlanBar(label: 'Запланировано', sub: 'оценки задач + рабочие блоки', minutes: pvf.plannedMin, max: mx, color: C.textSoft),
                _PlanBar(label: 'Фактически в Focus', minutes: pvf.focusedMin, max: mx, color: C.ice),
                _PlanBar(label: 'Продуктивные приложения', sub: usage ? null : 'нет данных', minutes: pvf.productiveMin, max: mx, color: C.mint),
                _PlanBar(label: 'Отвлекающие приложения', sub: usage ? null : 'нет данных', minutes: pvf.distractingMin, max: mx, color: C.rose, last: true),
                const SizedBox(height: S.lg),
                Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, spacing: S.lg, runSpacing: S.md, children: [
                  Text('Попросите Product объяснить расхождение и предложить корректировки.', style: T.small),
                  Btn('Спросить Product', dense: true, kind: BtnKind.ghost, icon: Icons.auto_awesome_outlined, onPressed: () => Nav.to(context, Section.product)),
                ]),
              ]),
            ),
            if (period > 1) ...[
              SectionTitle('Динамика', idx: 'B'),
              AdaptiveGrid(minTile: 420, children: [
                Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  CardHeader('Минуты фокуса', trailing: Bracket('$period дней')),
                  BarSeriesChart(labels: labels(), values: focus.map((d) => d.focusedSeconds / 60).toList(), color: C.ice, height: 140, format: (v) => fmtDuration((v * 60).round())),
                ])),
                Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  CardHeader('Выполненные задачи', trailing: Bracket('$period дней')),
                  BarSeriesChart(labels: labels(), values: tasksDone.map((x) => x.toDouble()).toList(), color: C.mint, height: 140, format: (v) => '${v.round()} ${plural(v.round(), 'задача', 'задачи', 'задач')}'),
                ])),
                if (usage)
                  Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    CardHeader('Экранное время', trailing: Bracket('$period дней')),
                    BarSeriesChart(labels: labels(), values: screen.map((x) => x / 60.0).toList(), color: C.textSoft, height: 140, format: (v) => fmtDuration((v * 60).round())),
                  ])),
              ]),
              if (!usage) Padding(padding: const EdgeInsets.only(top: S.sm), child: Text('Экранное время на этом устройстве недоступно — графики показывают только Focus и задачи.', style: T.small)),
            ],
            SectionTitle('Время по категориям', idx: 'C'),
            if (cats.isEmpty && apps.isEmpty)
              _NoUsage(caps: s.platform.caps.limitations)
            else
              AdaptiveGrid(minTile: 420, children: [
                Panel(
                  child: cats.isEmpty
                      ? _NoUsage(caps: s.platform.caps.limitations)
                      : DonutChart(
                          values: sortedCats.map((e) => e.value.toDouble()).toList(),
                          labels: sortedCats.map((e) => appCategories[e.key] ?? e.key).toList(),
                          center: Text(fmtDuration(sortedCats.fold(0, (a, e) => a + e.value), short: true), style: T.figure),
                        ),
                ),
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    CardHeader('Приложения', trailing: Text('нажмите, чтобы сменить категорию', style: T.small)),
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
              SectionTitle('Когда вы концентрируетесь', idx: 'D'),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  BarSeriesChart(labels: [for (var h = 0; h < 24; h++) h % 3 == 0 ? '$h' : ''], values: byHour.map((x) => x / 60.0).toList(), color: C.ice, height: 120, highlight: byHour.any((x) => x > 0) ? peakHour : -1, highlightLast: false, format: (v) => fmtDuration((v * 60).round())),
                  const SizedBox(height: S.sm),
                  Text('Минуты фокуса по часу начала сессии${byHour.any((x) => x > 0) ? ' · пик в $peakHour:00' : ''}.', style: T.small),
                ]),
              ),
              SectionTitle('Привычки', idx: 'E'),
              Panel(child: Row(children: [
                Ring(value: an.habitRate(days), size: 60, stroke: 2, color: C.mint, child: Text('${(an.habitRate(days) * 100).round()}%', style: T.label.copyWith(color: C.text, letterSpacing: 0.5))),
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
        'work' || 'code' || 'study' => C.mint,
        'social' || 'entertainment' => C.rose,
        'communication' => C.textSoft,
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
                Tag(e.value, selected: a.category == e.key, onTap: () {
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

class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.sub, this.color = C.text});
  final String label;
  final String value;
  final String sub;
  final Color color;
  @override
  Widget build(BuildContext context) => Panel(
        semanticLabel: '$label: $value, $sub',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), style: T.label),
          const SizedBox(height: S.md),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: T.metric.copyWith(fontSize: 38, color: color))),
          const SizedBox(height: S.sm),
          Text(sub, style: T.small, maxLines: 2, overflow: TextOverflow.ellipsis),
        ]),
      );
}

class _PlanBar extends StatelessWidget {
  const _PlanBar({required this.label, this.sub, required this.minutes, required this.max, required this.color, this.last = false});
  final String label;
  final String? sub;
  final int minutes;
  final int max;
  final Color color;
  final bool last;
  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < BP.compact;
    final title = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: T.body),
      if (sub != null) Text(sub!, style: T.small),
    ]);
    final value = Text(fmtDuration(minutes * 60).toUpperCase(), style: T.label.copyWith(color: C.text));
    return Container(
      padding: const EdgeInsets.symmetric(vertical: S.md),
      decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: C.lineSoft))),
      child: compact
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [Expanded(child: title), value]),
              const SizedBox(height: S.sm),
              Bar(value: minutes / max, color: color, height: 3),
            ])
          : Row(children: [
              SizedBox(width: 240, child: title),
              const SizedBox(width: S.lg),
              Expanded(child: Bar(value: minutes / max, color: color, height: 3)),
              const SizedBox(width: S.lg),
              SizedBox(width: 72, child: Align(alignment: Alignment.centerRight, child: value)),
            ]),
    );
  }
}

class _NoUsage extends StatelessWidget {
  const _NoUsage({required this.caps});
  final String caps;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Bracket('нет данных'),
        const SizedBox(height: S.sm),
        Text('Нет данных об экранном времени', style: T.h3),
        const SizedBox(height: S.sm),
        Text(caps, style: T.small),
        const SizedBox(height: S.sm),
        Text('Данные с Android и Windows можно перенести сюда через экспорт/импорт.', style: T.small),
      ]);
}
