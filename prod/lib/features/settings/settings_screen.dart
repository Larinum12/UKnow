import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../agent/llm_client.dart';
import '../../agent/product_agent.dart';
import '../../agent/tools.dart';
import '../../app/services.dart';
import '../../backup/backup_service.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ListenableBuilder(
      listenable: Listenable.merge([s.agent, s.db.watch(['kv'])]),
      builder: (context, _) {
        final wide = MediaQuery.sizeOf(context).width >= 1100;
        const left = [_DataSection(), _FocusSection(), _AboutSection()];
        const right = [_ProductSection()];
        Widget col(List<Widget> items) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, w) in items.indexed) ...[if (i > 0) const SizedBox(height: S.lg), w],
            ]);
        return PageFrame(
          idx: '11',
          eyebrow: 'PROD $appVersion',
          title: 'Настройки',
          children: [
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: col(left)), const SizedBox(width: S.lg), Expanded(child: col(right))])
            else
              col([left[0], ...right, left[1], left[2]]),
          ],
        );
      },
    );
  }
}

class _DataSection extends StatelessWidget {
  const _DataSection();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final enc = s.db.encrypted;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const CardHeader('Мои данные', idx: '01'),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R.md),
            color: (enc ? C.mint : C.ember).withValues(alpha: 0.06),
            border: Border.all(color: (enc ? C.mint : C.ember).withValues(alpha: 0.35)),
          ),
          child: Row(children: [
            Icon(enc ? Icons.lock_outline : Icons.lock_open_outlined, size: 17, color: enc ? C.mint : C.ember),
            const SizedBox(width: S.md),
            Expanded(child: Text(enc ? 'База зашифрована на устройстве. Ключ — в защищённом хранилище ОС.' : 'База не зашифрована', style: T.body)),
          ]),
        ),
        const SizedBox(height: S.md),
        SelectableText('Папка данных: ${s.dataDir}', style: T.small),
        const SizedBox(height: S.md),
        Text('Экспорт создаёт файл .prodbackup со всеми данными. Его можно перенести любым способом (USB, Telegram, облако, AirDrop) и импортировать на Android, Windows или iPhone. Функция бесплатна и всегда доступна.', style: T.small),
        const SizedBox(height: S.lg),
        Wrap(spacing: S.md, runSpacing: S.md, children: [
          Btn('Экспортировать мои данные', icon: Icons.arrow_downward, onPressed: () => exportFlow(context)),
          Btn('Импортировать данные', icon: Icons.arrow_upward, kind: BtnKind.ghost, onPressed: () => importFlow(context)),
        ]),
        const SizedBox(height: S.lg),
        const Hairline(),
        const SizedBox(height: S.md),
        Align(alignment: Alignment.centerLeft, child: _WipeButton()),
      ]),
    );
  }
}

class _WipeButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: C.rose, padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12)),
      icon: const Icon(Icons.delete_outline, size: 18),
      label: Text('Удалить все данные', style: T.body.copyWith(color: C.rose)),
      onPressed: () async {
        if (!await confirm(context, 'Удалить все данные PROD?', 'Перед удалением будет сохранена резервная копия в папку Backups. Действие нельзя отменить из приложения.', danger: true, ok: 'Удалить всё')) return;
        await s.safetyBackup();
        s.db.transaction(() {
          for (final t in const ['goals', 'projects', 'tasks', 'habits', 'habit_logs', 'notes', 'note_revisions', 'events', 'focus_sessions', 'app_usage', 'app_categories', 'finance_entries', 'conversations', 'messages', 'agent_actions']) {
            s.db.raw.execute('DELETE FROM $t');
          }
        });
        s.db.notifyAll();
        if (context.mounted) toast(context, 'Данные удалены. Копия сохранена в ${s.backupsDir}');
      },
    );
  }
}

Future<void> exportFlow(BuildContext context) async {
  final s = context.s;
  final pass = TextEditingController();
  final pass2 = TextEditingController();
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Экспорт данных', style: T.h2),
      content: SizedBox(
        width: 420,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Рекомендуем задать пароль: архив будет зашифрован AES-256-GCM. Без пароля его нельзя будет открыть — PROD не хранит пароли архивов.', style: T.small),
          const SizedBox(height: S.md),
          TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'Пароль (необязательно)')),
          const SizedBox(height: S.sm),
          TextField(controller: pass2, obscureText: true, decoration: const InputDecoration(labelText: 'Повторите пароль')),
        ]),
      ),
      actions: [
        Btn('Отмена', kind: BtnKind.ghost, dense: true, onPressed: () => Navigator.pop(ctx, false)),
        Btn('Создать архив', dense: true, onPressed: () {
          if (pass.text != pass2.text) return toast(ctx, 'Пароли не совпадают');
          if (pass.text.isNotEmpty && pass.text.length < 8) return toast(ctx, 'Пароль — минимум 8 символов');
          Navigator.pop(ctx, true);
        }),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  _busy(context, 'Готовлю архив…');
  try {
    final bytes = await s.backup.export(password: pass.text.isEmpty ? null : pass.text);
    // Integrity self-check before handing the file to the user.
    await s.backup.preview(bytes, password: pass.text.isEmpty ? null : pass.text);
    if (context.mounted) Navigator.pop(context);
    final name = 'PROD_Backup_${DateFormat('yyyy-MM-dd_HH-mm').format(DateTime.now())}.prodbackup';
    final uri = await FilePicker.saveFile(fileName: name, bytes: bytes, dialogTitle: 'Сохранить архив PROD');
    if (uri != null && context.mounted) toast(context, 'Архив сохранён: $name');
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context).popUntil((r) => r is! DialogRoute);
      toast(context, 'Ошибка экспорта: $e');
    }
  }
}

Future<void> importFlow(BuildContext context) async {
  final s = context.s;
  final f = await FilePicker.pickFile(dialogTitle: 'Выберите файл .prodbackup');
  if (f == null || !context.mounted) return;
  final bytes = await f.readAsBytes();
  String? pass;
  if (BackupService.isEncrypted(bytes)) {
    if (!context.mounted) return;
    pass = await promptText(context, title: 'Пароль архива', hint: 'Архив зашифрован');
    if (pass == null) return;
  }
  if (!context.mounted) return;
  _busy(context, 'Проверяю архив…');
  ImportPreview p;
  try {
    p = await s.backup.preview(bytes, password: pass);
  } catch (e) {
    if (context.mounted) {
      Navigator.pop(context);
      toast(context, '$e');
    }
    return;
  }
  if (!context.mounted) return;
  Navigator.pop(context);
  await showDialog<void>(context: context, builder: (_) => AppScope(services: s, child: _ImportDialog(preview: p)));
}

void _busy(BuildContext context, String text) => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(content: Row(children: [const CircularProgressIndicator(), const SizedBox(width: S.lg), Text(text, style: T.body)])),
    );

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({required this.preview});
  final ImportPreview preview;
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  ImportMode mode = ImportMode.merge;
  ConflictPolicy policy = ConflictPolicy.newer;
  final overrides = <String, ConflictPolicy>{};
  bool working = false;

  static const labels = {
    'tasks': 'Задачи', 'projects': 'Проекты', 'goals': 'Цели', 'habits': 'Привычки', 'habit_logs': 'Отметки привычек', 'notes': 'Заметки',
    'events': 'События', 'focus_sessions': 'Focus-сессии', 'app_usage': 'Экранное время', 'finance_entries': 'Финансы', 'conversations': 'Разговоры Product',
  };

  @override
  Widget build(BuildContext context) {
    final p = widget.preview;
    final m = p.manifest;
    final created = DateTime.tryParse(m['created_at'] as String? ?? '');
    return AlertDialog(
      title: Text('Импорт архива', style: T.h2),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Создан: ${created == null ? '—' : DateFormat('d MMMM yyyy, HH:mm', 'ru').format(created.toLocal())} · PROD ${m['app_version']} · формат v${m['format_version']}', style: T.small),
            const SizedBox(height: S.md),
            Wrap(spacing: S.sm, runSpacing: S.sm, children: [
              for (final e in p.counts.entries)
                if (e.value > 0 && labels.containsKey(e.key)) Tag('${labels[e.key]}: ${e.value}'),
            ]),
            const SizedBox(height: S.lg),
            Text('Новых записей: ${p.newRows.values.fold(0, (a, b) => a + b)} · совпадают: ${p.identical} · различаются: ${p.conflicts.length}', style: T.body),
            const SizedBox(height: S.lg),
            Wrap(spacing: S.sm, children: [
              Tag('Объединить', selected: mode == ImportMode.merge, onTap: () => setState(() => mode = ImportMode.merge)),
              Tag('Полное восстановление', selected: mode == ImportMode.fullRestore, onTap: () => setState(() => mode = ImportMode.fullRestore)),
            ]),
            const SizedBox(height: 6),
            Text(
                mode == ImportMode.merge
                    ? 'Данные архива добавятся к текущим. Записи сравниваются по уникальным ID, а не по названиям — разные задачи с одинаковым названием сохранятся обе.'
                    : 'Все текущие данные будут заменены содержимым архива. Подходит для переноса на новое устройство.',
                style: T.small),
            if (mode == ImportMode.merge && p.conflicts.isNotEmpty) ...[
              const SizedBox(height: S.lg),
              const Eyebrow('Если версии различаются'),
              const SizedBox(height: S.sm),
              Wrap(spacing: S.sm, children: [
                Tag('Более новая', selected: policy == ConflictPolicy.newer, onTap: () => setState(() => policy = ConflictPolicy.newer)),
                Tag('Оставить мои', selected: policy == ConflictPolicy.local, onTap: () => setState(() => policy = ConflictPolicy.local)),
                Tag('Взять из архива', selected: policy == ConflictPolicy.incoming, onTap: () => setState(() => policy = ConflictPolicy.incoming)),
              ]),
              const SizedBox(height: S.sm),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                title: Text('Выбрать для каждой записи (${p.conflicts.length})', style: T.small.copyWith(color: C.text)),
                children: [
                  for (final c in p.conflicts.take(200))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${labels[c.table] ?? c.table}: ${c.title}', style: T.body, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(
                          'здесь: ${DateFormat('d.MM HH:mm').format(DateTime.fromMillisecondsSinceEpoch(c.local['updated_at'] as int))} · в архиве: ${DateFormat('d.MM HH:mm').format(DateTime.fromMillisecondsSinceEpoch(c.incoming['updated_at'] as int))}',
                          style: T.small),
                      trailing: SegmentedButton<ConflictPolicy>(
                        showSelectedIcon: false,
                        segments: const [ButtonSegment(value: ConflictPolicy.local, label: Text('Моя')), ButtonSegment(value: ConflictPolicy.incoming, label: Text('Архив'))],
                        emptySelectionAllowed: true,
                        selected: {?overrides[c.key]},
                        onSelectionChanged: (v) => setState(() => v.isEmpty ? overrides.remove(c.key) : overrides[c.key] = v.first),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: S.md),
            Text('Перед импортом PROD автоматически сохранит резервную копию текущих данных.', style: T.small.copyWith(color: C.mint)),
          ]),
        ),
      ),
      actions: [
        Btn('Отмена', kind: BtnKind.ghost, dense: true, onPressed: working ? null : () => Navigator.pop(context)),
        Btn(mode == ImportMode.merge ? 'Объединить' : 'Восстановить', kind: mode == ImportMode.fullRestore ? BtnKind.danger : BtnKind.primary, dense: true, onPressed: working ? null : _apply),
      ],
    );
  }

  Future<void> _apply() async {
    final s = context.s;
    if (mode == ImportMode.fullRestore && !await confirm(context, 'Заменить все данные?', 'Текущие данные будут заменены. Резервная копия сохранится в папке Backups.', danger: true, ok: 'Заменить')) return;
    setState(() => working = true);
    try {
      final safety = await s.safetyBackup();
      final r = s.backup.apply(widget.preview, mode: mode, policy: policy, overrides: overrides);
      await s.loadLlmConfig();
      await s.notifier.syncReminders(s.db);
      if (!mounted) return;
      Navigator.pop(context);
      toast(context, 'Готово: добавлено ${r.inserted}, обновлено ${r.updated}, пропущено ${r.skipped}. Копия до импорта: ${safety.split(Platform.pathSeparator).last}');
    } catch (e) {
      setState(() => working = false);
      if (mounted) toast(context, 'Импорт не выполнен, данные не изменены: $e');
    }
  }
}

class _ProductSection extends StatefulWidget {
  const _ProductSection();
  @override
  State<_ProductSection> createState() => _ProductSectionState();
}

class _ProductSectionState extends State<_ProductSection> {
  late final cfg = context.s.llmConfig;
  late String mode = cfg?.mode ?? 'direct';
  late final url = TextEditingController(text: cfg?.baseUrl ?? LlmConfig.defaultDirectUrl);
  late final model = TextEditingController(text: cfg?.model ?? LlmConfig.defaultModel);
  final token = TextEditingController();
  late final inPrice = TextEditingController(text: '${cfg?.inputPricePerM ?? 0.15}');
  late final outPrice = TextEditingController(text: '${cfg?.outputPricePerM ?? 0.6}');
  late final budget = TextEditingController(text: '${cfg?.monthlyTokenBudget ?? 2000000}');
  late final about = TextEditingController(text: context.s.db.getKv<String>('profile.about') ?? '');

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final st = s.agent.settings;
    final u = s.agent.monthUsage;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const CardHeader('Product — AI-агент', idx: '02'),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Product включён', style: T.body),
                Text('Выключите, чтобы PROD никогда не обращался к AI.', style: T.small),
              ]),
            ),
            Switch(value: st.enabled, onChanged: (v) => s.agent.settings = st..enabled = v),
          ]),
          const SizedBox(height: S.md),
          const Hairline(),
          const SizedBox(height: S.lg),
          Text('УРОВЕНЬ САМОСТОЯТЕЛЬНОСТИ', style: T.label),
          const SizedBox(height: S.sm),
          for (final a in Autonomy.values) _LevelOption(a: a, selected: st.autonomy == a, onTap: () => s.agent.settings = st..autonomy = a),
          const SizedBox(height: S.lg),
          Text('КАКИЕ ДАННЫЕ ДОСТУПНЫ PRODUCT', style: T.label),
          const SizedBox(height: S.md),
          Wrap(spacing: S.sm, runSpacing: S.sm, children: [
            for (final d in DataScope.values)
              Tag(scopeLabels[d]!, icon: st.scopes.contains(d) ? Icons.check : null, selected: st.scopes.contains(d), onTap: () {
                final n = {...st.scopes};
                n.contains(d) ? n.remove(d) : n.add(d);
                s.agent.settings = st..scopes = n;
              }),
          ]),
          const SizedBox(height: S.sm),
          Text('В модель уходят только данные, нужные для конкретного запроса, и только из разрешённых категорий. Расчёты выполняются на устройстве.', style: T.small),
          const SizedBox(height: S.lg),
          TextField(
            controller: about,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'О себе для Product (необязательно)', hintText: 'Например: студент, работаю до 18:00, тренировки пн/ср/пт'),
            onChanged: (v) => s.db.setKv('profile.about', v),
          ),
        ]),
      ),
      const SizedBox(height: S.lg),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const CardHeader('Подключение модели', idx: '03'),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Segmented<String>(
              items: const [('proxy', 'Сервер PROD AI'), ('direct', 'Свой ключ DeepSeek')],
              value: mode,
              onChanged: (v) => setState(() {
                mode = v;
                if (v == 'direct') {
                  url.text = LlmConfig.defaultDirectUrl;
                } else if (url.text == LlmConfig.defaultDirectUrl) {
                  url.text = '';
                }
              }),
            ),
            ),
          ),
          const SizedBox(height: S.sm),
          Text(
              mode == 'direct'
                  ? 'Ключ хранится только в защищённом хранилище ОС этого устройства и не попадает в экспорт. Ключ получают на platform.deepseek.com.'
                  : 'Ключ провайдера хранится на сервере (prod/backend), приложение получает только токен установки. Сервер ограничивает расходы.',
              style: T.small),
          const SizedBox(height: S.lg),
          TextField(controller: url, decoration: const InputDecoration(labelText: 'Адрес API')),
          const SizedBox(height: S.md),
          TextField(controller: model, style: T.mono.copyWith(color: C.text, fontSize: 13), decoration: const InputDecoration(labelText: 'Модель', helperText: 'Сверьте актуальное название в документации DeepSeek')),
          const SizedBox(height: S.md),
          TextField(controller: token, obscureText: true, decoration: InputDecoration(labelText: mode == 'direct' ? 'API-ключ' : 'Токен установки', hintText: (cfg?.token?.isNotEmpty ?? false) ? '•••••• сохранён — оставьте пустым, чтобы не менять' : null)),
          const SizedBox(height: S.md),
          LayoutBuilder(builder: (context, c) {
            final fields = [
              TextField(controller: inPrice, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: r'$ за 1М входных')),
              TextField(controller: outPrice, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: r'$ за 1М выходных')),
              TextField(controller: budget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Лимит токенов/мес')),
            ];
            if (c.maxWidth < 420) return Column(children: [for (final (i, f) in fields.indexed) ...[if (i > 0) const SizedBox(height: S.md), f]]);
            return Row(children: [for (final (i, f) in fields.indexed) ...[if (i > 0) const SizedBox(width: S.sm), Expanded(child: f)]]);
          }),
          const SizedBox(height: S.md),
          Text('В этом месяце: запросов ${(u['requests'] ?? 0).toInt()}, токенов ${((u['prompt'] ?? 0) + (u['completion'] ?? 0)).toInt()} (из кэша ${(u['cache_hit'] ?? 0).toInt()}), оценка стоимости \$${(u['cost_usd'] ?? 0).toStringAsFixed(4)}', style: T.small),
          const SizedBox(height: S.lg),
          Wrap(alignment: WrapAlignment.spaceBetween, spacing: S.md, runSpacing: S.md, children: [
            if (cfg?.token?.isNotEmpty ?? false)
              Btn('Удалить ключ', kind: BtnKind.danger, dense: true, onPressed: () async {
                await s.saveLlmConfig(mode: mode, baseUrl: url.text.trim(), model: model.text.trim(), token: '', inPrice: 0.15, outPrice: 0.6, budget: 2000000);
                if (context.mounted) toast(context, 'Ключ удалён');
                setState(() {});
              }),
            Btn('Сохранить', icon: Icons.check, dense: true, onPressed: () async {
              final u = Uri.tryParse(url.text.trim());
              if (u == null || (u.scheme != 'https' && u.host != 'localhost')) return toast(context, 'Нужен адрес https://');
              await s.saveLlmConfig(
                mode: mode,
                baseUrl: url.text.trim(),
                model: model.text.trim(),
                token: token.text.isEmpty ? null : token.text.trim(),
                inPrice: double.tryParse(inPrice.text) ?? 0.15,
                outPrice: double.tryParse(outPrice.text) ?? 0.6,
                budget: int.tryParse(budget.text) ?? 2000000,
              );
              token.clear();
              if (context.mounted) toast(context, s.llmConfig!.isConfigured ? 'Product подключён' : 'Сохранено. Добавьте ключ, чтобы включить Product.');
            }),
          ]),
        ]),
      ),
    ]);
  }
}

class _LevelOption extends StatelessWidget {
  const _LevelOption({required this.a, required this.selected, required this.onTap});
  final Autonomy a;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: selected,
          button: true,
          label: 'Уровень ${a.level}: ${a.title}. ${a.hint}',
          excludeSemantics: true,
          child: Material(
            color: selected ? C.ember.withValues(alpha: 0.07) : Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: BorderSide(color: selected ? C.ember.withValues(alpha: 0.5) : Colors.transparent)),
            child: InkWell(
              borderRadius: BorderRadius.circular(R.md),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(S.md),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 20,
                    height: 20,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? C.ember : C.textFaint, width: 1.5)),
                    child: selected ? Center(child: Container(width: 10, height: 10, decoration: const BoxDecoration(shape: BoxShape.circle, color: C.ember))) : null,
                  ),
                  const SizedBox(width: S.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text.rich(TextSpan(children: [
                        TextSpan(text: '0${a.level}  ', style: T.label.copyWith(color: C.ember)),
                        TextSpan(text: a.title, style: T.body),
                      ])),
                      const SizedBox(height: 3),
                      Text(a.hint, style: T.small),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _FocusSection extends StatelessWidget {
  const _FocusSection();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const CardHeader('Focus и уведомления', idx: '04'),
        Text(s.platform.caps.limitations, style: T.small),
        const SizedBox(height: S.lg),
        Wrap(spacing: S.md, runSpacing: S.md, children: [
          if (s.platform.caps.usageStats && s.platform.caps.platform == 'android') Btn('Доступ к статистике', dense: true, kind: BtnKind.ghost, onPressed: s.platform.requestPermission),
          Btn('Разрешить уведомления', icon: Icons.notifications_none, dense: true, kind: BtnKind.ghost, onPressed: () async {
            final ok = await s.notifier.requestPermission();
            if (context.mounted) toast(context, ok ? 'Уведомления разрешены' : 'Разрешение не выдано');
          }),
          Btn('Тестовое уведомление', dense: true, kind: BtnKind.ghost, onPressed: () => s.notifier.focusAlert('PROD Focus', 'Так выглядит предупреждение об отвлечении.')),
        ]),
      ]),
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const CardHeader('О приложении', idx: '05'),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 2), child: ProdMark(size: 22)),
          const SizedBox(width: S.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PROD $appVersion · ${kIsWeb ? 'web' : Platform.operatingSystem} · устройство ${s.db.deviceId.length > 8 ? s.db.deviceId.substring(0, 8) : s.db.deviceId}', style: T.body),
              const SizedBox(height: S.sm),
              Text('Local-first: все данные хранятся на этом устройстве. Сетевые запросы: AI (только по вашему запросу к Product) и курсы ЦБ Узбекистана (cbu.uz). Телеметрии нет.', style: T.small),
              const SizedBox(height: S.sm),
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, foregroundColor: C.textSoft),
                onPressed: () => showLicensePage(context: context, applicationName: 'PROD', applicationVersion: appVersion),
                child: Text('Лицензии открытого ПО и шрифтов', style: T.small.copyWith(color: C.textSoft, decoration: TextDecoration.underline, decorationColor: C.textDim)),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }
}
