import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/focus_engine.dart';
import '../../platform/focus_platform.dart';

Future<void> showProfileEditor(BuildContext context, {DbRow? profile}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AppScope(services: context.s, child: _ProfileEditor(profile: profile)),
    );

class _ProfileEditor extends StatefulWidget {
  const _ProfileEditor({this.profile});
  final DbRow? profile;
  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  late final name = TextEditingController(text: widget.profile?['name'] as String? ?? '');
  late Set<String> blocked = {...((widget.profile?['blocked_apps'] as List?) ?? const []).cast<String>()};
  late Set<String> allowed = {...((widget.profile?['allowed_apps'] as List?) ?? const []).cast<String>()};
  late String mode = widget.profile?['mode'] as String? ?? 'pomodoro';
  late String strictness = widget.profile?['strictness'] as String? ?? 'standard';
  List<InstalledApp>? apps;
  String filter = '';
  bool editingAllowed = false;

  @override
  void initState() {
    super.initState();
    context.s.platform.installedApps().then((a) {
      if (mounted) setState(() => apps = a);
    });
  }

  void _save() {
    final s = context.s;
    if (name.text.trim().isEmpty) return;
    final v = {'name': name.text.trim(), 'blocked_apps': blocked.toList(), 'allowed_apps': allowed.toList(), 'mode': mode, 'strictness': strictness};
    if (widget.profile == null) {
      s.db.insert('focus_profiles', v);
    } else {
      s.db.update('focus_profiles', widget.profile!['id'] as String, v);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final set = editingAllowed ? allowed : blocked;
    final list = (apps ?? const <InstalledApp>[]).where((a) => filter.isEmpty || a.name.toLowerCase().contains(filter.toLowerCase())).toList();
    final known = {for (final a in apps ?? const <InstalledApp>[]) a.id};
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Padding(
          padding: EdgeInsets.fromLTRB(S.xl, 0, S.xl, S.lg + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Eyebrow(widget.profile == null ? 'Новый профиль' : 'Профиль Focus'),
            const SizedBox(height: S.sm),
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')),
            const SizedBox(height: S.md),
            Wrap(spacing: S.sm, runSpacing: S.sm, children: [
              for (final m in FocusMode.values) Tag(m.title, selected: mode == m.name, color: C.plasma, onTap: () => setState(() => mode = m.name)),
            ]),
            const SizedBox(height: S.sm),
            Wrap(spacing: S.sm, runSpacing: S.sm, children: [
              for (final x in Strictness.values) Tag(x.title, selected: strictness == x.name, color: C.solar, onTap: () => setState(() => strictness = x.name)),
            ]),
            const SizedBox(height: S.lg),
            Row(children: [
              Tag('Отвлекающие (${blocked.length})', selected: !editingAllowed, color: C.flare, onTap: () => setState(() => editingAllowed = false)),
              const SizedBox(width: S.sm),
              Tag('Разрешённые (${allowed.length})', selected: editingAllowed, color: C.aurora, onTap: () => setState(() => editingAllowed = true)),
            ]),
            const SizedBox(height: 6),
            Text(
                editingAllowed
                    ? 'Если список разрешённых не пуст, отвлечением считается любое приложение вне него.'
                    : 'Открытие этих приложений во время сессии считается отвлечением.',
                style: T.small),
            const SizedBox(height: S.sm),
            if (!s.platform.caps.foregroundApp)
              Text('На этом устройстве PROD не видит другие приложения — списки применятся на Android и Windows после импорта данных.', style: T.small.copyWith(color: C.solar)),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final id in set)
                InputChip(
                  label: Text(apps?.where((a) => a.id == id).firstOrNull?.name ?? id, style: T.small.copyWith(color: C.text)),
                  onDeleted: () => setState(() => set.remove(id)),
                  backgroundColor: C.surface2,
                  side: const BorderSide(color: C.line),
                ),
            ]),
            const SizedBox(height: S.sm),
            TextField(
              decoration: const InputDecoration(hintText: 'Найти приложение или ввести id (com.example / app.exe)', prefixIcon: Icon(Icons.search, color: C.textDim)),
              onChanged: (v) => setState(() => filter = v),
              onSubmitted: (v) {
                final t = v.trim();
                if (t.isNotEmpty && !known.contains(t)) setState(() => set.add(t));
              },
            ),
            Expanded(
              child: apps == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(children: [
                      for (final a in list)
                        CheckboxListTile(
                          dense: true,
                          value: set.contains(a.id),
                          title: Text(a.name, style: T.body),
                          subtitle: Text(a.id, style: T.small),
                          onChanged: (v) => setState(() => v == true ? set.add(a.id) : set.remove(a.id)),
                        ),
                    ]),
            ),
            Row(children: [
              if (widget.profile != null)
                Btn('Удалить', kind: BtnKind.danger, dense: true, onPressed: () {
                  s.db.delete('focus_profiles', widget.profile!['id'] as String);
                  Navigator.pop(context);
                }),
              const Spacer(),
              Btn('Новый профиль', kind: BtnKind.ghost, dense: true, onPressed: widget.profile == null ? null : () {
                Navigator.pop(context);
                showProfileEditor(context);
              }),
              const SizedBox(width: S.sm),
              Btn('Сохранить', dense: true, onPressed: _save),
            ]),
          ]),
        ),
      ),
    );
  }
}
