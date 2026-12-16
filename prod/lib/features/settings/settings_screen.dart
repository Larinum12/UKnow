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
      builder: (context, _) => PageFrame(
        eyebrow: 'PROD $appVersion',
        title: 'Настройки',
        maxWidth: 860,
        children: const [
          _DataSection(),
          _ProductSection(),
          _FocusSection(),
          _AboutSection(),
        ],
      ),
    );
  }
}

class _DataSection extends StatelessWidget {
  const _DataSection();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Мои данные'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(s.db.encrypted ? Icons.lock : Icons.lock_open, size: 18, color: s.db.encrypted ? C.aurora : C.solar),
            const SizedBox(width: S.sm),
            Expanded(child: Text(s.db.encrypted ? 'База зашифрована на устройстве. Ключ — в защищённом хранилище ОС.' : 'База не зашифрована', style: T.body)),
          ]),
          const SizedBox(height: S.sm),
          SelectableText('Папка данных: ${s.dataDir}', style: T.small),
          const SizedBox(height: S.lg),
          Text('Экспорт создаёт файл .prodbackup со всеми данными. Его можно перенести любым способом (USB, Telegram, облако, AirDrop) и импортировать на Android, Windows или iPhone. Функция бесплатна и всегда доступна.', style: T.bodyDim),
          const SizedBox(height: S.lg),
          Wrap(spacing: S.md, runSpacing: S.md, children: [
            Btn('Экспортировать мои данные', icon: Icons.upload_file, onPressed: () => exportFlow(context)),
            Btn('Импортировать данные', icon: Icons.download, kind: BtnKind.ghost, onPressed: () => importFlow(context)),
          ]),
        ]),
      ),
    ]);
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
              Tag('Объединить', selected: mode == ImportMode.merge, color: C.ion, onTap: () => setState(() => mode = ImportMode.merge)),
              Tag('Полное восстановление', selected: mode == ImportMode.fullRestore, color: C.flare, onTap: () => setState(() => mode = ImportMode.fullRestore)),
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
                Tag('Более новая', selected: policy == ConflictPolicy.newer, color: C.ion, onTap: () => setState(() => policy = ConflictPolicy.newer)),
                Tag('Оставить мои', selected: policy == ConflictPolicy.local, color: C.ion, onTap: () => setState(() => policy = ConflictPolicy.local)),
                Tag('Взять из архива', selected: policy == ConflictPolicy.incoming, color: C.ion, onTap: () => setState(() => policy = ConflictPolicy.incoming)),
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
            Text('Перед импортом PROD автоматически сохранит резервную копию текущих данных.', style: T.small.copyWith(color: C.aurora)),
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
      const SectionTitle('Product — AI-агент'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: st.enabled,
            title: Text('Product включён', style: T.body),
            subtitle: Text('Выключите, чтобы PROD никогда не обращался к AI.', style: T.small),
            onChanged: (v) => s.agent.settings = st..enabled = v,
          ),
          const Divider(),
          const SizedBox(height: S.md),
          const Eyebrow('Уровень самостоятельности'),
          const SizedBox(height: S.sm),
          RadioGroup<Autonomy>(
            groupValue: st.autonomy,
            onChanged: (v) => s.agent.settings = st..autonomy = v!,
            child: Column(children: [
          for (final a in Autonomy.values)
            RadioListTile<Autonomy>(
              contentPadding: EdgeInsets.zero,
              value: a,
              title: Text('${a.level}. ${a.title}', style: T.body),
              subtitle: Text(a.hint, style: T.small),
            ),
          ]),
          ),
          const Divider(),
          const SizedBox(height: S.md),
          const Eyebrow('Какие данные доступны Product'),
          const SizedBox(height: S.sm),
          Wrap(spacing: S.sm, runSpacing: S.sm, children: [
            for (final d in DataScope.values)
              Tag(scopeLabels[d]!, selected: st.scopes.contains(d), color: C.nebula, onTap: () {
                final n = {...st.scopes};
                n.contains(d) ? n.remove(d) : n.add(d);
                s.agent.settings = st..scopes = n;
              }),
          ]),
          const SizedBox(height: 6),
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
          Text('Подключение модели', style: T.h3),
          const SizedBox(height: S.sm),
          Wrap(spacing: S.sm, children: [
            Tag('Свой ключ DeepSeek', selected: mode == 'direct', color: C.ion, onTap: () => setState(() {
                  mode = 'direct';
                  url.text = LlmConfig.defaultDirectUrl;
                })),
            Tag('Сервер PROD AI', selected: mode == 'proxy', color: C.ion, onTap: () => setState(() {
                  mode = 'proxy';
                  if (url.text == LlmConfig.defaultDirectUrl) url.text = '';
                })),
          ]),
          const SizedBox(height: 6),
          Text(
              mode == 'direct'
                  ? 'Ключ хранится только в защищённом хранилище ОС этого устройства и не попадает в экспорт. Ключ получают на platform.deepseek.com.'
                  : 'Ключ провайдера хранится на сервере (prod/backend), приложение получает только токен установки. Сервер ограничивает расходы.',
              style: T.small),
          const SizedBox(height: S.md),
          TextField(controller: url, decoration: const InputDecoration(labelText: 'Адрес API')),
          const SizedBox(height: S.sm),
          TextField(controller: model, decoration: const InputDecoration(labelText: 'Модель', helperText: 'Сверьте актуальное название в документации DeepSeek')),
          const SizedBox(height: S.sm),
          TextField(controller: token, obscureText: true, decoration: InputDecoration(labelText: mode == 'direct' ? 'API-ключ' : 'Токен установки', hintText: (cfg?.token?.isNotEmpty ?? false) ? '•••••• сохранён — оставьте пустым, чтобы не менять' : null)),
          const SizedBox(height: S.sm),
          Row(children: [
            Expanded(child: TextField(controller: inPrice, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: r'$ за 1М входных'))),
            const SizedBox(width: S.sm),
            Expanded(child: TextField(controller: outPrice, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: r'$ за 1М выходных'))),
            const SizedBox(width: S.sm),
            Expanded(child: TextField(controller: budget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Лимит токенов/мес'))),
          ]),
          const SizedBox(height: S.md),
          Text('В этом месяце: запросов ${(u['requests'] ?? 0).toInt()}, токенов ${((u['prompt'] ?? 0) + (u['completion'] ?? 0)).toInt()} (из кэша ${(u['cache_hit'] ?? 0).toInt()}), оценка стоимости \$${(u['cost_usd'] ?? 0).toStringAsFixed(4)}', style: T.small),
          const SizedBox(height: S.md),
          Row(children: [
            if (cfg?.token?.isNotEmpty ?? false)
              Btn('Удалить ключ', kind: BtnKind.danger, dense: true, onPressed: () async {
                await s.saveLlmConfig(mode: mode, baseUrl: url.text.trim(), model: model.text.trim(), token: '', inPrice: 0.15, outPrice: 0.6, budget: 2000000);
                if (context.mounted) toast(context, 'Ключ удалён');
                setState(() {});
              }),
            const Spacer(),
            Btn('Сохранить', dense: true, onPressed: () async {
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

class _FocusSection extends StatelessWidget {
  const _FocusSection();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('Focus и уведомления'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.platform.caps.limitations, style: T.small),
          const SizedBox(height: S.md),
          Wrap(spacing: S.md, runSpacing: S.md, children: [
            if (s.platform.caps.usageStats && s.platform.caps.platform == 'android') Btn('Доступ к статистике', dense: true, kind: BtnKind.ghost, onPressed: s.platform.requestPermission),
            Btn('Разрешить уведомления', dense: true, kind: BtnKind.ghost, onPressed: () async {
              final ok = await s.notifier.requestPermission();
              if (context.mounted) toast(context, ok ? 'Уведомления разрешены' : 'Разрешение не выдано');
            }),
            Btn('Тестовое уведомление', dense: true, kind: BtnKind.ghost, onPressed: () => s.notifier.focusAlert('PROD Focus', 'Так выглядит предупреждение об отвлечении.')),
          ]),
        ]),
      ),
    ]);
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();
  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionTitle('О приложении'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('PROD $appVersion · ${kIsWeb ? 'web' : Platform.operatingSystem} · устройство ${s.db.deviceId.substring(0, 8)}', style: T.body),
          const SizedBox(height: S.sm),
          Text('Local-first: все данные хранятся на этом устройстве. Сетевые запросы: AI (только по вашему запросу к Product) и курсы ЦБ Узбекистана (cbu.uz). Телеметрии нет.', style: T.small),
          const SizedBox(height: S.lg),
          Btn('Удалить все данные', kind: BtnKind.danger, dense: true, onPressed: () async {
            if (!await confirm(context, 'Удалить все данные PROD?', 'Перед удалением будет сохранена резервная копия в папку Backups. Действие нельзя отменить из приложения.', danger: true, ok: 'Удалить всё')) return;
            await s.safetyBackup();
            s.db.transaction(() {
              for (final t in const ['goals', 'projects', 'tasks', 'habits', 'habit_logs', 'notes', 'note_revisions', 'events', 'focus_sessions', 'app_usage', 'app_categories', 'finance_entries', 'conversations', 'messages', 'agent_actions']) {
                s.db.raw.execute('DELETE FROM $t');
              }
            });
            s.db.notifyAll();
            if (context.mounted) toast(context, 'Данные удалены. Копия сохранена в ${s.backupsDir}');
          }),
        ]),
      ),
    ]);
  }
}
