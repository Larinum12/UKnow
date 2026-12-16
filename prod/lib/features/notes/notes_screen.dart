import 'dart:async';
import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../data/db.dart';
import '../../design/components.dart';
import '../../design/markdown.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../domain/workspace.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String? selected;
  String query = '';
  String? folder;
  String? tag;
  bool graph = false;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    return ListenableBuilder(
      listenable: s.db.watch(['notes']),
      builder: (context, _) {
        var notes = query.isEmpty ? s.db.query('notes', orderBy: 'pinned DESC, updated_at DESC') : s.ws.searchNotes(query, limit: 500);
        final folders = notes.map((n) => n['folder'] as String).where((f) => f.isNotEmpty).toSet().toList()..sort();
        final tags = notes.expand((n) => (n['tags'] as List).cast<String>()).toSet().toList()..sort();
        if (folder != null) notes = notes.where((n) => n['folder'] == folder).toList();
        if (tag != null) notes = notes.where((n) => (n['tags'] as List).contains(tag)).toList();
        final list = _NoteList(
          notes: notes,
          selected: selected,
          onSelect: (id) {
            if (wide) {
              setState(() => selected = id);
            } else {
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppScope(services: s, child: Scaffold(appBar: AppBar(backgroundColor: C.ground), body: SignalBackground(child: NoteEditor(id: id))))));
            }
          },
        );
        void newNote() {
          final n = s.ws.createNote(title: 'Новая заметка', folder: folder ?? '');
          if (wide) {
            setState(() => selected = n['id'] as String);
          } else {
            Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppScope(services: s, child: Scaffold(appBar: AppBar(backgroundColor: C.ground), body: SignalBackground(child: NoteEditor(id: n['id'] as String))))));
          }
        }

        final w = MediaQuery.sizeOf(context).width;
        final compact = w < BP.compact;
        final pad = compact ? 18.0 : (w < BP.expanded ? S.xxl : S.page);
        final filters = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(decoration: const InputDecoration(hintText: 'Поиск по заметкам', prefixIcon: Icon(Icons.search, color: C.textDim, size: 20)), onChanged: (v) => setState(() => query = v)),
          if (folders.isNotEmpty || tags.isNotEmpty) ...[
            const SizedBox(height: S.md),
            SizedBox(
              height: 34,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final f in folders) Padding(padding: const EdgeInsets.only(right: 6), child: Tag(f, icon: Icons.folder_outlined, selected: folder == f, onTap: () => setState(() => folder = folder == f ? null : f))),
                for (final t in tags) Padding(padding: const EdgeInsets.only(right: 6), child: Tag('#$t', selected: tag == t, onTap: () => setState(() => tag = tag == t ? null : t))),
              ]),
            ),
          ],
          const SizedBox(height: S.md),
        ]);
        final left = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          filters,
          Expanded(child: graph ? _Graph(notes: notes, onSelect: (id) => setState(() => selected = id)) : list),
        ]);
        final heading = Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: S.lg,
          runSpacing: S.lg,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Eyebrow('Личная база', idx: '06', size: compact ? 9.5 : null),
              SizedBox(height: compact ? 10 : 14),
              Text('ЗАМЕТКИ', style: compact ? T.displayM : T.display),
            ]),
            Wrap(spacing: S.sm, runSpacing: S.sm, children: [
              if (compact)
                RoundIconBtn(graph ? Icons.list : Icons.hub_outlined, tooltip: graph ? 'Список' : 'Граф связей', onTap: () => setState(() => graph = !graph))
              else
                Btn(graph ? 'Список' : 'Связи', icon: graph ? Icons.list : Icons.hub_outlined, dense: true, kind: BtnKind.ghost, onPressed: () => setState(() => graph = !graph)),
              if (compact) RoundIconBtn(Icons.add, tooltip: 'Новая заметка', onTap: newNote) else Btn('Заметка', icon: Icons.add, dense: true, onPressed: newNote),
            ]),
          ],
        );
        return SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, compact ? 20 : 8, pad, w < BP.expanded ? 96 : S.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  heading,
                  SizedBox(height: compact ? S.lg : 28),
                  Expanded(
                    child: !wide
                        ? left
                        : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            SizedBox(width: graph ? 520 : 320, child: Panel(padding: const EdgeInsets.all(S.lg), child: left)),
                            const SizedBox(width: S.lg),
                            Expanded(
                              child: Panel(
                                padding: EdgeInsets.zero,
                                child: selected == null || s.db.get('notes', selected!) == null
                                    ? Center(
                                        child: SingleChildScrollView(
                                          child: EmptyState(icon: Icons.notes, title: 'Выберите заметку', hint: 'Markdown, [[ссылки]] между заметками, теги и папки. Всё хранится локально.', action: Btn('Новая заметка', icon: Icons.add, dense: true, kind: BtnKind.ghost, onPressed: newNote)),
                                        ),
                                      )
                                    : NoteEditor(key: ValueKey(selected), id: selected!, onOpen: (id) => setState(() => selected = id)),
                              ),
                            ),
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
}

class _NoteList extends StatelessWidget {
  const _NoteList({required this.notes, required this.selected, required this.onSelect});
  final List<DbRow> notes;
  final String? selected;
  final void Function(String) onSelect;
  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const EmptyState(icon: Icons.note_add_outlined, title: 'Заметок нет');
    return ListView.builder(
      itemCount: notes.length,
      itemBuilder: (_, i) {
        final n = notes[i];
        final body = (n['body'] as String).replaceAll(RegExp(r'[#*`>\[\]]'), '').trim();
        return Material(
          color: n['id'] == selected ? C.raised : Colors.transparent,
          borderRadius: BorderRadius.circular(R.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(R.md),
            onTap: () => onSelect(n['id'] as String),
            child: Padding(
              padding: const EdgeInsets.all(S.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (n['pinned'] == 1) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.push_pin, size: 13, color: C.ember)),
                  if (n['favorite'] == 1) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.star, size: 13, color: C.ember)),
                  Expanded(child: Text(n['title'] as String, style: T.h3, maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                if (body.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(body, style: T.small, maxLines: 2, overflow: TextOverflow.ellipsis)),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('${DateFormat('d MMM', 'ru').format(DateTime.fromMillisecondsSinceEpoch(n['updated_at'] as int))}${(n['folder'] as String).isEmpty ? '' : ' · ${n['folder']}'}'.toUpperCase(), style: T.label.copyWith(fontSize: 9.5)),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}

class NoteEditor extends StatefulWidget {
  const NoteEditor({super.key, required this.id, this.onOpen});
  final String id;
  final void Function(String id)? onOpen;
  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late DbRow note = context.s.db.get('notes', widget.id)!;
  late final title = TextEditingController(text: note['title'] as String);
  late final body = TextEditingController(text: note['body'] as String);
  late final folder = TextEditingController(text: note['folder'] as String);
  late final tags = TextEditingController(text: (note['tags'] as List).join(', '));
  bool preview = false;
  Timer? _debounce;

  void _changed() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), _save);
  }

  void _save() {
    final s = context.s;
    if (s.db.get('notes', widget.id) == null) return;
    note = s.ws.saveNote(widget.id,
        title: title.text.trim().isEmpty ? 'Без названия' : title.text.trim(),
        body: body.text,
        folder: folder.text.trim(),
        tags: tags.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList())!;
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      _save();
    }
    super.dispose();
  }

  void _openLink(String t) {
    final s = context.s;
    final found = s.db.query('notes', where: 'title = ?', args: [t], limit: 1).firstOrNull ?? s.ws.createNote(title: t);
    if (widget.onOpen != null) {
      widget.onOpen!(found['id'] as String);
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AppScope(services: s, child: Scaffold(appBar: AppBar(backgroundColor: C.void_), body: NoteEditor(id: found['id'] as String)))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final back = s.ws.backlinks(note);
    final revs = s.db.query('note_revisions', where: 'note_id = ?', args: [widget.id], orderBy: 'created_at DESC', limit: 20);
    return ListView(padding: const EdgeInsets.fromLTRB(S.xxl, S.xl, S.xxl, 120), children: [
      Row(children: [
        Expanded(child: TextField(controller: title, style: T.h1, onChanged: (_) => _changed(), decoration: const InputDecoration(filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, hintText: 'Название'))),
        IconButton(tooltip: preview ? 'Редактировать' : 'Просмотр', onPressed: () => setState(() => preview = !preview), icon: Icon(preview ? Icons.edit_outlined : Icons.visibility_outlined, color: C.textDim)),
        IconButton(tooltip: 'Закрепить', onPressed: () => setState(() => note = s.ws.saveNote(widget.id, pinned: note['pinned'] != 1)!), icon: Icon(note['pinned'] == 1 ? Icons.push_pin : Icons.push_pin_outlined, color: note['pinned'] == 1 ? C.ember : C.textDim)),
        IconButton(tooltip: 'Избранное', onPressed: () => setState(() => note = s.ws.saveNote(widget.id, favorite: note['favorite'] != 1)!), icon: Icon(note['favorite'] == 1 ? Icons.star : Icons.star_outline, color: note['favorite'] == 1 ? C.ember : C.textDim)),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz, color: C.textDim),
          onSelected: (v) async {
            if (v == 'delete' && await confirm(context, 'Удалить заметку?', 'Её можно будет восстановить только из резервной копии.', danger: true, ok: 'Удалить')) {
              s.db.delete('notes', widget.id);
              if (context.mounted && widget.onOpen == null) Navigator.of(context).maybePop();
            }
          },
          itemBuilder: (_) => const [PopupMenuItem(value: 'delete', child: Text('Удалить'))],
        ),
      ]),
      Row(children: [
        SizedBox(width: 180, child: TextField(controller: folder, onChanged: (_) => _changed(), decoration: const InputDecoration(hintText: 'Папка', isDense: true, prefixIcon: Icon(Icons.folder_outlined, size: 16, color: C.textDim)))),
        const SizedBox(width: S.sm),
        Expanded(child: TextField(controller: tags, onChanged: (_) => _changed(), decoration: const InputDecoration(hintText: 'Теги через запятую', isDense: true, prefixIcon: Icon(Icons.tag, size: 16, color: C.textDim)))),
      ]),
      const SizedBox(height: S.lg),
      if (preview)
        Md(body.text, onLink: _openLink)
      else
        TextField(
          controller: body,
          onChanged: (_) => _changed(),
          maxLines: null,
          minLines: 18,
          style: T.body.copyWith(height: 1.65),
          decoration: const InputDecoration(hintText: 'Пишите в Markdown. [[Название]] — ссылка на другую заметку.', filled: false, border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none),
        ),
      const SizedBox(height: S.xl),
      if (Workspace.linksIn(body.text).isNotEmpty) ...[
        const Eyebrow('Ссылки'),
        const SizedBox(height: S.sm),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final l in Workspace.linksIn(body.text)) Tag(l, icon: Icons.link, onTap: () => _openLink(l))]),
        const SizedBox(height: S.lg),
      ],
      if (back.isNotEmpty) ...[
        const Eyebrow('Обратные ссылки'),
        const SizedBox(height: S.sm),
        Wrap(spacing: 6, runSpacing: 6, children: [for (final b in back) Tag(b['title'] as String, icon: Icons.subdirectory_arrow_left, onTap: () => _openLink(b['title'] as String))]),
        const SizedBox(height: S.lg),
      ],
      if (revs.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          title: Text('История изменений (${revs.length})', style: T.small),
          children: [
            for (final r in revs)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(DateFormat('d MMM yyyy, HH:mm', 'ru').format(DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int)), style: T.body),
                subtitle: Text((r['body'] as String).replaceAll('\n', ' '), style: T.small, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: TextButton(
                  onPressed: () {
                    body.text = r['body'] as String;
                    title.text = r['title'] as String;
                    _save();
                    setState(() {});
                  },
                  child: const Text('Восстановить'),
                ),
              ),
          ],
        ),
    ]);
  }
}

/// Force-directed graph of [[links]] between notes (Obsidian-style).
class _Graph extends StatefulWidget {
  const _Graph({required this.notes, required this.onSelect});
  final List<DbRow> notes;
  final void Function(String) onSelect;
  @override
  State<_Graph> createState() => _GraphState();
}

class _GraphState extends State<_Graph> {
  late List<Offset> pos;
  late List<(int, int)> edges;

  @override
  void initState() {
    super.initState();
    _layout();
  }

  @override
  void didUpdateWidget(_Graph old) {
    super.didUpdateWidget(old);
    if (old.notes.length != widget.notes.length) _layout();
  }

  void _layout() {
    final n = widget.notes.length;
    final idx = {for (var i = 0; i < n; i++) (widget.notes[i]['title'] as String): i};
    edges = [
      for (var i = 0; i < n; i++)
        for (final l in Workspace.linksIn(widget.notes[i]['body'] as String))
          if (idx[l] != null && idx[l] != i) (i, idx[l]!),
    ];
    final r = math.Random(7);
    pos = List.generate(n, (_) => Offset(r.nextDouble(), r.nextDouble()));
    // Fruchterman–Reingold, fixed iterations (n is small for personal vaults).
    final k = math.sqrt(1 / math.max(1, n));
    for (var it = 0; it < 200; it++) {
      final disp = List.filled(n, Offset.zero);
      for (var i = 0; i < n; i++) {
        for (var j = i + 1; j < n; j++) {
          final d = pos[i] - pos[j];
          final dist = math.max(0.01, d.distance);
          final f = d / dist * (k * k / dist);
          disp[i] += f;
          disp[j] -= f;
        }
      }
      for (final (a, b) in edges) {
        final d = pos[a] - pos[b];
        final dist = math.max(0.01, d.distance);
        final f = d / dist * (dist * dist / k);
        disp[a] -= f;
        disp[b] += f;
      }
      final t = 0.1 * (1 - it / 200);
      for (var i = 0; i < n; i++) {
        final d = disp[i];
        final len = math.max(0.0001, d.distance);
        final p = pos[i] + d / len * math.min(len, t);
        pos[i] = Offset(p.dx.clamp(0.02, 0.98), p.dy.clamp(0.02, 0.98));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.notes.isEmpty) return const EmptyState(icon: Icons.hub_outlined, title: 'Граф пуст');
    final degree = List.filled(widget.notes.length, 0);
    for (final (a, b) in edges) {
      degree[a]++;
      degree[b]++;
    }
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, math.max(300, c.maxHeight));
      Offset at(int i) => Offset(pos[i].dx * size.width, pos[i].dy * size.height);
      return InteractiveViewer(
        minScale: 0.5,
        maxScale: 3,
        child: SizedBox.fromSize(
          size: size,
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _EdgePainter([for (final (a, b) in edges) (at(a), at(b))]))),
            for (var i = 0; i < widget.notes.length; i++)
              Positioned(
                left: at(i).dx - 60,
                top: at(i).dy - 8,
                width: 120,
                child: GestureDetector(
                  onTap: () => widget.onSelect(widget.notes[i]['id'] as String),
                  child: Column(children: [
                    Container(
                      width: 8.0 + degree[i] * 2,
                      height: 8.0 + degree[i] * 2,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: degree[i] > 0 ? C.ion : C.textFaint, boxShadow: [BoxShadow(color: C.ion.withValues(alpha: 0.4), blurRadius: 8)]),
                    ),
                    const SizedBox(height: 4),
                    Text(widget.notes[i]['title'] as String, style: T.small.copyWith(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                  ]),
                ),
              ),
          ]),
        ),
      );
    });
  }
}

class _EdgePainter extends CustomPainter {
  _EdgePainter(this.lines);
  final List<(Offset, Offset)> lines;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = C.ion.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (final (a, b) in lines) {
      canvas.drawLine(a + const Offset(0, 4), b + const Offset(0, 4), p);
    }
  }

  @override
  bool shouldRepaint(_EdgePainter o) => true;
}
