import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/product_agent.dart';
import '../../app/services.dart';
import '../../app/shell.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/markdown.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key});
  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  String? conv;
  final input = TextEditingController();
  final scroll = ScrollController();
  String? error;

  static const prompts = [
    'Составь реалистичный план на сегодня по моим задачам',
    'Проанализируй мою неделю: фокус, отвлечения, задачи',
    'Хочу за 3 месяца выучить Python — разложи на цели, проекты и задачи',
    'Перенеси второстепенные задачи с завтра, тренировку не трогай',
  ];

  @override
  void initState() {
    super.initState();
    final s = context.s;
    conv = s.db.query('conversations', orderBy: 'updated_at DESC', limit: 1).firstOrNull?['id'] as String?;
  }

  Future<void> _send([String? text]) async {
    final s = context.s;
    final t = (text ?? input.text).trim();
    if (t.isEmpty || s.agent.busy) return;
    conv ??= s.agent.newConversation()['id'] as String;
    input.clear();
    setState(() => error = null);
    try {
      await s.agent.send(conv!, t, config: s.llmConfig);
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Bad state: ', ''));
    }
    _toBottom();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent, duration: M.base, curve: Curves.easeOut);
      });

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final w = MediaQuery.sizeOf(context).width;
    final wide = w >= 1100;
    final compact = w < BP.compact;
    final pad = compact ? 18.0 : (w < BP.expanded ? S.xxl : S.page);
    return ListenableBuilder(
      listenable: Listenable.merge([s.agent, s.db.watch(['messages', 'agent_actions', 'conversations'])]),
      builder: (context, _) {
        final configured = s.llmConfig?.isConfigured ?? false;
        final settings = s.agent.settings;
        final convRow = conv == null ? null : s.db.get('conversations', conv!);
        final chat = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!compact) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(S.xl, S.lg, S.lg, S.lg),
              child: Row(children: [
                const Icon(Icons.auto_awesome_outlined, size: 18, color: C.ember),
                const SizedBox(width: S.md),
                Flexible(child: Text(convRow?['title'] as String? ?? 'Новый разговор', style: T.h2, maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: S.md),
                if (w >= 1240) _ModeChip(settings: settings),
                const Spacer(),
                if (!wide) ...[RoundIconBtn(Icons.history, tooltip: 'Разговоры', size: 36, onTap: () => _historySheet(context)), const SizedBox(width: S.sm)],
                RoundIconBtn(Icons.receipt_long_outlined, tooltip: 'Журнал действий', size: 36, onTap: () => _actionLog(context)),
              ]),
            ),
            const Hairline(),
          ],
          Expanded(
            child: !configured
                ? _NotConnected()
                : conv == null || s.agent.messages(conv!).isEmpty
                    ? _Welcome(onPrompt: _send)
                    : _Messages(conv: conv!, scroll: scroll, compact: compact),
          ),
          if (s.agent.busy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5, color: C.ember)),
                const SizedBox(width: S.sm),
                Text((s.agent.status ?? '').toUpperCase(), style: T.label.copyWith(color: C.ember)),
              ]),
            ),
          if (error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: S.xl, vertical: S.sm), child: Text(error!, style: T.small.copyWith(color: C.rose))),
          if (conv != null) _PendingBar(conv: conv!),
          _Composer(controller: input, enabled: configured && settings.enabled && !s.agent.busy, onSend: _send, compact: compact),
          if (!compact && configured)
            Padding(
              padding: const EdgeInsets.fromLTRB(S.xl, 0, S.xl, S.lg),
              child: Text(settings.autonomy == Autonomy.consult ? settings.autonomy.hint : '${settings.autonomy.hint} Отменить можно в журнале.', style: T.small, textAlign: TextAlign.center),
            ),
        ]);
        return SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, compact ? 20 : 8, pad, w < BP.expanded ? 96 : S.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _Heading(
                    settings: settings,
                    compact: compact,
                    onNew: () => setState(() => conv = null),
                    onHistory: wide ? null : () => _historySheet(context),
                    onLog: () => _actionLog(context),
                  ),
                  SizedBox(height: compact ? S.md : S.xl),
                  Expanded(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      if (wide) ...[
                        SizedBox(width: 248, child: _ConvList(current: conv, onSelect: (id) => setState(() => conv = id), onNew: () => setState(() => conv = null))),
                        const SizedBox(width: S.lg),
                      ],
                      Expanded(child: compact ? chat : Panel(padding: EdgeInsets.zero, child: chat)),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }

  void _historySheet(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => AppScope(
          services: context.s,
          child: SizedBox(
            height: 460,
            child: _ConvList(
              current: conv,
              bare: true,
              onSelect: (id) {
                Navigator.pop(ctx);
                setState(() => conv = id);
              },
              onNew: () {
                Navigator.pop(ctx);
                setState(() => conv = null);
              },
            ),
          ),
        ),
      );

  void _actionLog(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AppScope(
          services: context.s,
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.8,
            child: ListenableBuilder(
              listenable: context.s.db.watch(['agent_actions']),
              builder: (ctx, _) {
                final acts = ctx.s.agent.actions();
                return ListView(padding: const EdgeInsets.fromLTRB(S.xl, S.lg, S.xl, S.xl), children: [
                  const Eyebrow('Журнал действий', idx: '03'),
                  const SizedBox(height: S.md),
                  Text('Все изменения, которые предлагал или выполнял Product. Применённые можно отменить.', style: T.small),
                  const SizedBox(height: S.lg),
                  if (acts.isEmpty) Text('Пока пусто.', style: T.bodyDim),
                  for (final a in acts) ActionCard(action: a, showTime: true),
                ]);
              },
            ),
          ),
        ),
      );
}

/// Readable names for agent tools, shown instead of function ids.
const toolLabels = {
  'get_today_overview': 'Обзор дня',
  'list_tasks': 'Задачи',
  'list_projects': 'Проекты',
  'list_goals': 'Цели',
  'list_habits': 'Привычки',
  'get_calendar': 'Календарь',
  'search_notes': 'Поиск заметок',
  'read_note': 'Заметка',
  'get_focus_stats': 'Статистика Focus',
  'get_app_usage': 'Экранное время',
  'get_finance_summary': 'Финансы',
  'get_period_report': 'Отчёт за период',
  'create_task': 'Новая задача',
  'update_task': 'Изменение задачи',
  'complete_task': 'Выполнение задачи',
  'delete_task': 'Удаление задачи',
  'create_project': 'Новый проект',
  'update_project': 'Изменение проекта',
  'create_goal': 'Новая цель',
  'update_goal': 'Изменение цели',
  'create_habit': 'Новая привычка',
  'log_habit': 'Отметка привычки',
  'create_note': 'Новая заметка',
  'append_to_note': 'Дополнение заметки',
  'create_event': 'Новое событие',
  'update_event': 'Изменение события',
  'delete_event': 'Удаление события',
  'add_finance_entry': 'Финансовая запись',
};

class _ModeChip extends StatelessWidget {
  const _ModeChip({required this.settings});
  final AgentSettings settings;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: C.ember.withValues(alpha: 0.45)), color: C.ember.withValues(alpha: 0.06)),
        child: Text('Уровень ${settings.autonomy.level} · ${settings.autonomy.title}'.toUpperCase(), style: T.label.copyWith(color: C.ember, fontSize: 9.5), maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

class _Heading extends StatelessWidget {
  const _Heading({required this.settings, required this.compact, required this.onNew, required this.onLog, this.onHistory});
  final AgentSettings settings;
  final bool compact;
  final VoidCallback onNew;
  final VoidCallback onLog;
  final VoidCallback? onHistory;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final u = s.agent.monthUsage;
    final tokens = ((u['prompt'] ?? 0) + (u['completion'] ?? 0)).toInt();
    final fmt = NumberFormat.decimalPattern('ru');
    if (compact) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Eyebrow('ИИ-агент', idx: '03', size: 9.5),
              const SizedBox(height: 10),
              Text('PRODUCT', style: T.displayM),
            ]),
          ),
          if (onHistory != null) RoundIconBtn(Icons.history, tooltip: 'Разговоры', onTap: onHistory),
          const SizedBox(width: S.sm),
          RoundIconBtn(Icons.receipt_long_outlined, tooltip: 'Журнал действий', onTap: onLog),
          const SizedBox(width: S.sm),
          RoundIconBtn(Icons.add, tooltip: 'Новый разговор', onTap: onNew),
        ]),
        const SizedBox(height: S.md),
        Wrap(spacing: S.sm, runSpacing: S.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
          _ModeChip(settings: settings),
          Text('${fmt.format(tokens)} ток.'.toUpperCase(), style: T.label),
        ]),
      ]);
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: S.lg,
      runSpacing: S.lg,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Eyebrow('ИИ-агент · уровень ${settings.autonomy.level}', idx: '03'),
          const SizedBox(height: 14),
          Text('PRODUCT', style: T.display),
          const SizedBox(height: 12),
          Text('${settings.autonomy.title} · ${fmt.format(tokens)} токенов в этом месяце', style: T.bodyDim),
        ]),
        Wrap(spacing: S.sm, runSpacing: S.sm, children: [
          Btn('Настройки', icon: Icons.tune, dense: true, kind: BtnKind.ghost, onPressed: () => Nav.to(context, Section.settings)),
          Btn('Новый разговор', icon: Icons.add, dense: true, onPressed: onNew),
        ]),
      ],
    );
  }
}

class _ConvList extends StatelessWidget {
  const _ConvList({required this.current, required this.onSelect, required this.onNew, this.bare = false});
  final String? current;
  final void Function(String?) onSelect;
  final VoidCallback onNew;
  final bool bare;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final convs = s.db.query('conversations', orderBy: 'updated_at DESC', limit: 100);
    final u = s.agent.monthUsage;
    final tokens = ((u['prompt'] ?? 0) + (u['completion'] ?? 0)).toInt();
    final budget = s.llmConfig?.monthlyTokenBudget;
    final fmt = NumberFormat.decimalPattern('ru');
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(S.lg, S.lg, S.md, S.md),
        child: Row(children: [
          const Expanded(child: Eyebrow('Разговоры')),
          RoundIconBtn(Icons.add, tooltip: 'Новый разговор', size: 32, onTap: onNew),
        ]),
      ),
      Expanded(
        child: convs.isEmpty
            ? Padding(padding: const EdgeInsets.all(S.lg), child: Text('Разговоров пока нет.', style: T.small))
            : ListView(padding: const EdgeInsets.symmetric(horizontal: S.sm), children: [
                for (final c in convs)
                  _ConvItem(
                    row: c,
                    selected: c['id'] == current,
                    onTap: () => onSelect(c['id'] as String),
                    onDelete: () {
                      s.db.delete('conversations', c['id'] as String);
                      if (c['id'] == current) onSelect(null);
                    },
                  ),
              ]),
      ),
      if (budget != null && budget > 0) ...[
        const Hairline(),
        Padding(
          padding: const EdgeInsets.all(S.lg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Расход в ${const ['январе', 'феврале', 'марте', 'апреле', 'мае', 'июне', 'июле', 'августе', 'сентябре', 'октябре', 'ноябре', 'декабре'][DateTime.now().month - 1]}'.toUpperCase(), style: T.label),
            const SizedBox(height: S.sm),
            Bar(value: tokens / budget, color: tokens >= budget ? C.rose : C.ember, height: 2),
            const SizedBox(height: S.sm),
            Text('${fmt.format(tokens)} из ${fmt.format(budget)} токенов', style: T.small),
          ]),
        ),
      ],
    ]);
    return bare ? body : Panel(padding: EdgeInsets.zero, child: body);
  }
}

class _ConvItem extends StatelessWidget {
  const _ConvItem({required this.row, required this.selected, required this.onTap, required this.onDelete});
  final DbRow row;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: selected ? C.raised : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: BorderSide(color: selected ? C.lineStrong : Colors.transparent)),
          child: InkWell(
            borderRadius: BorderRadius.circular(R.md),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(S.md, 10, 4, 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(row['title'] as String, style: T.body.copyWith(color: selected ? C.text : C.textSoft), maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(DateFormat('d MMM · HH:mm', 'ru').format(DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int)).toUpperCase(), style: T.label.copyWith(fontSize: 9.5)),
                  ]),
                ),
                IconButton(tooltip: 'Удалить разговор', visualDensity: VisualDensity.compact, icon: const Icon(Icons.close, size: 15, color: C.textFaint), onPressed: onDelete),
              ]),
            ),
          ),
        ),
      );
}

class _NotConnected extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(S.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: EmptyState(
              icon: Icons.link_off,
              title: 'Product ещё не подключён к модели',
              hint: 'Подключите DeepSeek: свой API-ключ (хранится в защищённом хранилище ОС) или сервер PROD AI. '
                  'Без AI работают все остальные разделы и локальная аналитика.',
              action: Btn('Подключить', icon: Icons.tune, onPressed: () => Nav.to(context, Section.settings)),
            ),
          ),
        ),
      );
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onPrompt});
  final void Function(String) onPrompt;
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(S.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Icon(Icons.auto_awesome_outlined, color: C.ember, size: 22),
              const SizedBox(height: S.md),
              Text('ЧЕМ ЗАЙМЁМСЯ?', style: T.h1, textAlign: TextAlign.center),
              const SizedBox(height: S.sm),
              Text('Product читает ваши задачи, календарь, привычки и статистику Focus (в пределах разрешений) и вносит изменения через проверяемые действия.',
                  style: T.bodyDim, textAlign: TextAlign.center),
              const SizedBox(height: S.xl),
              for (final (i, p) in _ProductScreenState.prompts.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: S.sm),
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
                    onTap: () => onPrompt(p),
                    child: Row(children: [
                      Text((i + 1).toString().padLeft(2, '0'), style: T.label.copyWith(color: C.ember)),
                      const SizedBox(width: S.md),
                      Expanded(child: Text(p, style: T.body)),
                      const Icon(Icons.north_east, size: 16, color: C.textDim),
                    ]),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _Messages extends StatelessWidget {
  const _Messages({required this.conv, required this.scroll, required this.compact});
  final String conv;
  final ScrollController scroll;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final msgs = s.agent.messages(conv);
    final acts = s.agent.actions(conversationId: conv);
    final byCall = <String, DbRow>{};
    // Map tool_call_id → action for inline cards.
    for (final m in msgs.where((m) => m['role'] == 'tool')) {
      try {
        final j = jsonDecode(m['content'] as String) as Map<String, dynamic>;
        final id = j['action_id'] as String?;
        if (id != null) byCall[m['tool_call_id'] as String] = acts.firstWhere((a) => a['id'] == id);
      } catch (_) {}
    }
    final items = <Widget>[];
    // One turn = a user message and everything Product did in reply:
    // header with readable tool names, the answer, then proposal cards.
    final tools = <String>[];
    final texts = <String>[];
    final cards = <DbRow>[];
    var inTurn = false;
    void flush() {
      if (!inTurn) return;
      items.add(_AgentLine(tools: [...tools]));
      for (final t in texts) {
        items.add(Padding(padding: const EdgeInsets.only(bottom: S.sm), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Md(t))));
      }
      for (final a in cards) {
        items.add(ActionCard(action: a));
      }
      tools.clear();
      texts.clear();
      cards.clear();
      inTurn = false;
    }

    for (final m in msgs) {
      final role = m['role'];
      if (role == 'user') {
        flush();
        items.add(_Bubble(child: Text(m['content'] as String, style: T.body)));
      } else if (role == 'assistant') {
        inTurn = true;
        final content = (m['content'] as String).trim();
        final calls = (m['tool_calls'] as List?) ?? const [];
        if (content.isNotEmpty) texts.add(content);
        for (final c in calls) {
          final name = '${(c as Map)['function']['name']}';
          final label = toolLabels[name] ?? name;
          if (!tools.contains(label)) tools.add(label);
          final a = byCall[c['id']];
          if (a != null) cards.add(a);
        }
      }
    }
    flush();
    // Auto-applied actions (level 4) have no proposal card; show them compactly.
    if (s.agent.settings.autonomy == Autonomy.autonomous) {
      final auto = acts.where((a) => a['status'] == 'applied' && !byCall.values.any((b) => b['id'] == a['id'])).toList();
      for (final a in auto.reversed.take(10)) {
        items.add(ActionCard(action: a));
      }
    }
    return ListView(controller: scroll, padding: compact ? const EdgeInsets.symmetric(vertical: S.md) : const EdgeInsets.fromLTRB(S.xl, S.lg, S.xl, S.lg), children: items);
  }
}

class _AgentLine extends StatelessWidget {
  const _AgentLine({required this.tools});
  final List<String> tools;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: S.md, bottom: S.md),
        child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, runSpacing: 4, children: [
          const Icon(Icons.auto_awesome_outlined, size: 15, color: C.ember),
          Text('PRODUCT', style: T.label),
          if (tools.isNotEmpty) ...[
            const Icon(Icons.subdirectory_arrow_right, size: 13, color: C.textDim),
            Text(tools.join(' / ').toUpperCase(), style: T.label.copyWith(color: C.textSoft)),
          ],
        ]),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
            decoration: BoxDecoration(color: C.raised, borderRadius: BorderRadius.circular(R.lg), border: Border.all(color: C.lineStrong)),
            child: child,
          ),
        ),
      );
}

/// A proposed/applied change with Apply · Reject · Undo.
class ActionCard extends StatelessWidget {
  const ActionCard({super.key, required this.action, this.showTime = false});
  final DbRow action;
  final bool showTime;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = action['status'] as String;
    final (color, label) = switch (st) {
      'proposed' => (C.ember, 'Ждёт подтверждения'),
      'applied' => (C.mint, 'Выполнено'),
      'rejected' => (C.textDim, 'Отклонено'),
      'undone' => (C.textDim, 'Отменено'),
      _ => (C.rose, 'Ошибка'),
    };
    final proposed = st == 'proposed';
    final details = _details(s, action);
    final narrow = MediaQuery.sizeOf(context).width < 420;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Container(
            padding: const EdgeInsets.all(S.lg),
            decoration: BoxDecoration(
              color: C.panelDeep,
              borderRadius: BorderRadius.circular(R.lg),
              border: Border.all(color: proposed ? C.ember.withValues(alpha: 0.55) : C.line),
              boxShadow: proposed ? Fx.glow(C.ember, blur: 40, spread: -18, alpha: 0.45) : null,
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                SignalDot(color: color),
                const SizedBox(width: 8),
                Expanded(child: Text(label.toUpperCase(), style: T.label.copyWith(color: color), maxLines: 1, overflow: TextOverflow.ellipsis)),
                Text(
                  showTime ? DateFormat('d MMM HH:mm', 'ru').format(DateTime.fromMillisecondsSinceEpoch(action['updated_at'] as int)).toUpperCase() : (toolLabels[action['tool']] ?? '${action['tool']}').toUpperCase(),
                  style: T.label,
                ),
              ]),
              const SizedBox(height: S.md),
              Text(humanDates(action['summary'] as String), style: T.h3),
              if (st == 'failed' && action['result'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${action['result']}', style: T.small.copyWith(color: C.rose))),
              if (details.isNotEmpty) ...[
                const SizedBox(height: S.md),
                Wrap(spacing: S.xl, runSpacing: S.sm, children: [
                  for (final d in details)
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(d.$1.toUpperCase(), style: T.label.copyWith(fontSize: 9.5)),
                      const SizedBox(height: 4),
                      Text(d.$2, style: T.body),
                    ]),
                ]),
              ],
              if (proposed) ...[
                const SizedBox(height: S.lg),
                Wrap(spacing: S.sm, runSpacing: S.sm, children: [
                  Btn('Применить', icon: Icons.check, dense: narrow, onPressed: () {
                    final r = s.agent.apply(action['id'] as String);
                    if (r['ok'] != true) toast(context, 'Не удалось: ${r['error']}');
                  }),
                  Btn('Отклонить', icon: Icons.close, dense: narrow, kind: BtnKind.ghost, onPressed: () => s.agent.reject(action['id'] as String)),
                ]),
              ],
              if (st == 'applied' && action['undo'] != null) ...[
                const SizedBox(height: S.md),
                Align(alignment: Alignment.centerLeft, child: Btn('Отменить', icon: Icons.undo, dense: true, kind: BtnKind.ghost, onPressed: () => s.agent.undo(action['id'] as String))),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  /// Key facts of the change, read from its arguments (only what exists).
  static List<(String, String)> _details(Services s, DbRow a) {
    final args = ((a['args'] as Map?) ?? const {}).cast<String, Object?>();
    String day(Object? v) {
      try {
        return DateFormat('d MMMM', 'ru').format(DateTime.parse('$v'));
      } catch (_) {
        return '$v';
      }
    }

    String? title(String table, Object? id) => id == null ? null : s.db.get(table, '$id', includeDeleted: true)?['title'] as String?;
    return [
      if (args['due_date'] != null) ('Срок', day(args['due_date'])),
      if (args['date'] != null) ('Дата', day(args['date'])),
      if (args['starts_at'] != null) ('Начало', '${args['starts_at']}'.replaceFirst('T', ' ')),
      if (args['scheduled_at'] != null) ('Время', '${args['scheduled_at']}'.replaceFirst('T', ' ')),
      if (args['estimate_minutes'] != null) ('Оценка', '${args['estimate_minutes']} мин'),
      if (args['amount'] != null) ('Сумма', '${args['amount']} ${args['currency'] ?? ''}'.trim()),
      if (title('projects', args['project_id']) case final p?) ('Проект', p),
      if (title('goals', args['goal_id']) case final g?) ('Цель', g),
    ];
  }
}

class _PendingBar extends StatelessWidget {
  const _PendingBar({required this.conv});
  final String conv;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final n = s.db.count('agent_actions', where: "conversation_id = ? AND status = 'proposed'", args: [conv]);
    if (n < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: S.xl, vertical: S.xs),
      child: Row(children: [
        Expanded(child: Text('Предложено изменений: $n'.toUpperCase(), style: T.label.copyWith(color: C.ember))),
        Btn('Применить все', dense: true, onPressed: () => toast(context, 'Применено: ${s.agent.applyAll(conv)}')),
      ]),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.enabled, required this.onSend, required this.compact});
  final TextEditingController controller;
  final bool enabled;
  final void Function([String?]) onSend;
  final bool compact;
  @override
  Widget build(BuildContext context) => Padding(
        padding: compact ? const EdgeInsets.only(top: S.sm) : const EdgeInsets.fromLTRB(S.xl, S.sm, S.xl, S.md),
        child: CallbackShortcuts(
          bindings: {const SingleActivator(LogicalKeyboardKey.enter): () => onSend()},
          child: TextField(
            controller: controller,
            enabled: enabled,
            minLines: 1,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: compact ? 'Напишите Product…' : 'Напишите Product… (Shift+Enter — новая строка)',
              contentPadding: const EdgeInsets.fromLTRB(22, 18, 8, 18),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(R.pill), borderSide: const BorderSide(color: C.lineStrong)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(R.pill), borderSide: const BorderSide(color: C.lineStrong)),
              disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(R.pill), borderSide: const BorderSide(color: C.line)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(R.pill), borderSide: const BorderSide(color: C.ember)),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Semantics(
                  button: true,
                  label: 'Отправить',
                  child: IconButton.filled(
                    tooltip: 'Отправить',
                    onPressed: enabled ? () => onSend() : null,
                    style: IconButton.styleFrom(backgroundColor: C.ember, foregroundColor: C.emberInk, disabledBackgroundColor: C.raised, minimumSize: const Size(44, 44)),
                    icon: const Icon(Icons.arrow_upward, size: 20),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Agent summaries carry ISO dates (2026-12-16); show them as «16 декабря».
String humanDates(String text) => text.replaceAllMapped(RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b'), (m) {
      final d = DateTime.tryParse(m[0]!);
      if (d == null) return m[0]!;
      return DateFormat(d.year == DateTime.now().year ? 'd MMMM' : 'd MMMM y', 'ru').format(d);
    });
