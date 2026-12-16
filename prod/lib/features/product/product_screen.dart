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
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    return ListenableBuilder(
      listenable: Listenable.merge([s.agent, s.db.watch(['messages', 'agent_actions', 'conversations'])]),
      builder: (context, _) {
        final configured = s.llmConfig?.isConfigured ?? false;
        final settings = s.agent.settings;
        return SafeArea(
          child: Row(children: [
            if (wide) SizedBox(width: 260, child: _ConvList(current: conv, onSelect: (id) => setState(() => conv = id))),
            if (wide) const VerticalDivider(width: 1),
            Expanded(
              child: Column(children: [
                _Header(
                  settings: settings,
                  onNew: () => setState(() => conv = null),
                  onHistory: wide ? null : () => _historySheet(context),
                ),
                const Divider(),
                Expanded(
                  child: !configured
                      ? _NotConnected()
                      : conv == null || s.agent.messages(conv!).isEmpty
                          ? _Welcome(onPrompt: _send)
                          : _Messages(conv: conv!, scroll: scroll),
                ),
                if (s.agent.busy)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: C.nebula)),
                      const SizedBox(width: S.sm),
                      Text(s.agent.status ?? '', style: T.small.copyWith(color: C.nebula)),
                    ]),
                  ),
                if (error != null) Padding(padding: const EdgeInsets.all(S.sm), child: Text(error!, style: T.small.copyWith(color: C.flare))),
                if (conv != null) _PendingBar(conv: conv!),
                _Composer(controller: input, enabled: configured && settings.enabled && !s.agent.busy, onSend: _send),
                SizedBox(height: MediaQuery.sizeOf(context).width < BP.expanded ? 72 : 0),
              ]),
            ),
          ]),
        );
      },
    );
  }

  void _historySheet(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => AppScope(
          services: context.s,
          child: SizedBox(
            height: 420,
            child: _ConvList(current: conv, onSelect: (id) {
              Navigator.pop(ctx);
              setState(() => conv = id);
            }),
          ),
        ),
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.settings, required this.onNew, this.onHistory});
  final AgentSettings settings;
  final VoidCallback onNew;
  final VoidCallback? onHistory;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final u = s.agent.monthUsage;
    final narrow = MediaQuery.sizeOf(context).width < 520;
    return Padding(
      padding: const EdgeInsets.fromLTRB(S.xl, S.lg, S.lg, S.md),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: const SweepGradient(colors: [C.nebula, C.ion, C.plasma, C.nebula]), boxShadow: [BoxShadow(color: C.nebula.withValues(alpha: 0.4), blurRadius: 14)]),
          child: const Icon(Icons.auto_awesome, size: 17, color: C.void_),
        ),
        const SizedBox(width: S.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Product', style: T.h2, maxLines: 1, overflow: TextOverflow.clip, softWrap: false),
            Text('Уровень ${settings.autonomy.level} · ${settings.autonomy.title} · ${((u['prompt'] ?? 0) + (u['completion'] ?? 0)).toInt()} токенов в этом месяце', style: T.small, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        if (onHistory != null) IconButton(tooltip: 'Разговоры', onPressed: onHistory, icon: const Icon(Icons.history, color: C.textDim)),
        IconButton(tooltip: 'Журнал действий', onPressed: () => _actionLog(context), icon: const Icon(Icons.receipt_long_outlined, color: C.textDim)),
        IconButton(tooltip: 'Настройки Product', onPressed: () => Nav.to(context, Section.settings), icon: const Icon(Icons.tune, color: C.textDim)),
        if (narrow)
          IconButton(tooltip: 'Новый разговор', onPressed: onNew, icon: const Icon(Icons.add_comment_outlined, color: C.text))
        else
          Btn('Новый', icon: Icons.add, dense: true, kind: BtnKind.ghost, onPressed: onNew),
      ]),
    );
  }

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
                return ListView(padding: const EdgeInsets.fromLTRB(S.xl, 0, S.xl, S.xl), children: [
                  Text('Журнал действий Product', style: T.h2),
                  const SizedBox(height: 4),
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

class _ConvList extends StatelessWidget {
  const _ConvList({required this.current, required this.onSelect});
  final String? current;
  final void Function(String?) onSelect;
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final convs = s.db.query('conversations', orderBy: 'updated_at DESC', limit: 100);
    return ListView(padding: const EdgeInsets.all(S.md), children: [
      Padding(padding: const EdgeInsets.fromLTRB(S.sm, S.md, S.sm, S.md), child: const Eyebrow('Разговоры')),
      for (final c in convs)
        ListTile(
          dense: true,
          selected: c['id'] == current,
          selectedTileColor: C.surface3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.sm)),
          title: Text(c['title'] as String, style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(DateFormat('d MMM, HH:mm', 'ru').format(DateTime.fromMillisecondsSinceEpoch(c['updated_at'] as int)), style: T.small),
          onTap: () => onSelect(c['id'] as String),
          trailing: IconButton(
            icon: const Icon(Icons.close, size: 16, color: C.textFaint),
            onPressed: () {
              s.db.delete('conversations', c['id'] as String);
              if (c['id'] == current) onSelect(null);
            },
          ),
        ),
    ]);
  }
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
            child: Column(children: [
              Text('Чем займёмся?', style: T.h1, textAlign: TextAlign.center),
              const SizedBox(height: S.sm),
              Text('Product читает ваши задачи, календарь, привычки и статистику Focus (в пределах разрешений) и вносит изменения через проверяемые действия.',
                  style: T.bodyDim, textAlign: TextAlign.center),
              const SizedBox(height: S.xl),
              for (final p in _ProductScreenState.prompts)
                Padding(
                  padding: const EdgeInsets.only(bottom: S.sm),
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
                    onTap: () => onPrompt(p),
                    child: Row(children: [Expanded(child: Text(p, style: T.body)), const Icon(Icons.north_east, size: 16, color: C.textDim)]),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _Messages extends StatelessWidget {
  const _Messages({required this.conv, required this.scroll});
  final String conv;
  final ScrollController scroll;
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
    final applied = {for (final a in acts.where((a) => a['status'] == 'applied')) a['tool']: a};
    final items = <Widget>[];
    for (final m in msgs) {
      final role = m['role'];
      if (role == 'user') {
        items.add(_Bubble(user: true, child: Text(m['content'] as String, style: T.body)));
      } else if (role == 'assistant') {
        final content = (m['content'] as String).trim();
        final calls = (m['tool_calls'] as List?) ?? const [];
        if (content.isNotEmpty) items.add(_Bubble(user: false, child: Md(content)));
        if (calls.isNotEmpty) {
          items.add(Padding(
            padding: const EdgeInsets.only(left: S.sm, bottom: 4),
            child: Wrap(spacing: 6, runSpacing: 4, children: [
              for (final c in calls)
                IconLabel(Icons.build_outlined, '${(c as Map)['function']['name']}', style: T.mono.copyWith(fontSize: 11, color: C.textFaint)),
            ]),
          ));
          for (final c in calls) {
            final a = byCall[(c as Map)['id']];
            if (a != null) items.add(ActionCard(action: a));
          }
        }
      }
    }
    // Auto-applied actions (level 4) have no proposal card; show them compactly.
    if (applied.isNotEmpty && s.agent.settings.autonomy == Autonomy.autonomous) {
      final auto = acts.where((a) => a['status'] == 'applied' && !byCall.values.any((b) => b['id'] == a['id'])).toList();
      for (final a in auto.reversed.take(10)) {
        items.add(ActionCard(action: a));
      }
    }
    return ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(S.xl, S.lg, S.xl, S.lg), children: items);
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.user, required this.child});
  final bool user;
  final Widget child;
  @override
  Widget build(BuildContext context) => Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
            decoration: BoxDecoration(
              color: user ? C.surface3 : C.surface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(R.lg).copyWith(bottomRight: user ? const Radius.circular(4) : null, bottomLeft: user ? null : const Radius.circular(4)),
              border: Border.all(color: user ? C.lineStrong : C.nebula.withValues(alpha: 0.18)),
            ),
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
      'proposed' => (C.solar, 'Ждёт подтверждения'),
      'applied' => (C.aurora, 'Выполнено'),
      'rejected' => (C.textFaint, 'Отклонено'),
      'undone' => (C.textFaint, 'Отменено'),
      _ => (C.flare, 'Ошибка'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(S.md),
        decoration: BoxDecoration(color: C.surface2, borderRadius: BorderRadius.circular(R.md), border: Border.all(color: color.withValues(alpha: 0.35))),
        child: Row(children: [
          Container(width: 3, height: 36, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: S.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(action['summary'] as String, style: T.body),
              Text(
                  '$label${showTime ? ' · ${DateFormat('d MMM HH:mm', 'ru').format(DateTime.fromMillisecondsSinceEpoch(action['updated_at'] as int))}' : ''}'
                  '${st == 'failed' && action['result'] != null ? ' · ${action['result']}' : ''}',
                  style: T.small.copyWith(color: color)),
            ]),
          ),
          if (st == 'proposed') ...[
            IconButton(tooltip: 'Отклонить', onPressed: () => s.agent.reject(action['id'] as String), icon: const Icon(Icons.close, color: C.textDim, size: 20)),
            Btn('Применить', dense: true, onPressed: () {
              final r = s.agent.apply(action['id'] as String);
              if (r['ok'] != true) toast(context, 'Не удалось: ${r['error']}');
            }),
          ],
          if (st == 'applied' && action['undo'] != null)
            TextButton(onPressed: () => s.agent.undo(action['id'] as String), child: Text('Отменить', style: T.small.copyWith(color: C.text))),
        ]),
      ),
    );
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
        Expanded(child: Text('Предложено изменений: $n', style: T.small.copyWith(color: C.solar))),
        Btn('Применить все', dense: true, onPressed: () => toast(context, 'Применено: ${s.agent.applyAll(conv)}')),
      ]),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.enabled, required this.onSend});
  final TextEditingController controller;
  final bool enabled;
  final void Function([String?]) onSend;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(S.xl, S.sm, S.xl, S.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Row(children: [
            Expanded(
              child: CallbackShortcuts(
                bindings: {const SingleActivator(LogicalKeyboardKey.enter): () => onSend()},
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  minLines: 1,
                  maxLines: 6,
                  decoration: const InputDecoration(hintText: 'Напишите Product… (Shift+Enter — новая строка)'),
                ),
              ),
            ),
            const SizedBox(width: S.sm),
            IconButton.filled(
              onPressed: enabled ? () => onSend() : null,
              style: IconButton.styleFrom(backgroundColor: C.text, foregroundColor: C.void_, disabledBackgroundColor: C.surface3),
              icon: const Icon(Icons.arrow_upward),
            ),
          ]),
        ),
      );
}
