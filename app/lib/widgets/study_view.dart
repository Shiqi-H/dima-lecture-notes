import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfx/pdfx.dart';

import '../models/glossary_term.dart';
import '../models/language.dart';
import '../models/study.dart';
import '../models/transcript.dart';
import '../models/term_index.dart';
import '../providers/glossary_providers.dart';
import '../providers/lecture_providers.dart';
import '../providers/player_providers.dart';
import '../providers/study_providers.dart';
import '../providers/transcription_providers.dart';
import '../providers/user_providers.dart';
import '../services/slides.dart';
import '../utils/format_duration.dart';
import 'review_queue.dart';
import 'term_editor.dart';
import 'transcript_view.dart';

class StudyView extends ConsumerStatefulWidget {
  const StudyView({
    super.key,
    required this.id,
    required this.transcript,
    required this.audioPath,
  });
  final String id;
  final Transcript transcript;
  final String? audioPath;
  @override
  ConsumerState<StudyView> createState() => _StudyViewState();
}

class _StudyViewState extends ConsumerState<StudyView> {
  bool busy = false;
  String get id => widget.id;
  List<Sentence> get lines => widget.transcript.sentences;
  String get course => ref.read(lectureByIdProvider(id))!.course;
  Language get source => Language.fromCode(widget.transcript.language);
  void notice(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  /// Not awaited: the write is visible at once, but without internet its future
  /// would never complete.
  void store(Future<void> write) => write
      .catchError((Object _) => notice('Could not save your study material'))
      .ignore();

  void play(int i) {
    final path = widget.audioPath;
    if (path == null) {
      notice(lines[i].text);
      return;
    }
    ref.read(playerProvider(path))
      ..seek(lines[i].start)
      ..play();
  }

  Future<void> correct(int i) async {
    final old = lines[i];
    var value = old.text;
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text('Check · ${formatDuration(old.start)}'),
        content: TextFormField(
          initialValue: value,
          onChanged: (v) => value = v.trim(),
          maxLines: null,
          maxLength: 2000,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (value.isNotEmpty) Navigator.pop(ctx, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return;
    final updated = [...lines]
      ..[i] = Sentence(start: old.start, end: old.end, text: result);
    try {
      await ref
          .read(userRepositoryProvider)!
          .saveTranscript(
            id,
            Transcript(
              language: widget.transcript.language,
              sentences: updated,
            ),
          );
    } catch (_) {
      notice('Could not save your correction');
    }
  }

  Future<void> process(bool slides) async {
    final api = ref.read(processingApiProvider);
    final repo = ref.read(userRepositoryProvider)!;
    final target = ref.read(translationLanguageProvider);
    final language = target == source
        ? Language.values.firstWhere((l) => l != source)
        : target;
    final currentCourse = course;
    final original = source;
    setState(() => busy = true);
    try {
      final picked = slides ? await ref.read(slidePickerProvider)(id) : null;
      if (slides && picked == null) return;
      try {
        List<Data> rows;
        var dictionary = false;
        try {
          rows = await api.study(
            widget.transcript,
            language.code,
            pdf: picked?.file,
          );
        } on Exception {
          if (slides || !mounted) rethrow;
          dictionary = true;
          rows = dictionaryCards(widget.transcript, [
            ...ref.read(courseGlossaryProvider(currentCourse)),
            ...ref.read(glossaryTermsProvider),
          ], language);
          if (rows.isEmpty) {
            notice(
              'No matching bilingual terms. Add a translated term or use the fill-in questions.',
            );
            return;
          }
        }
        if (!mounted) return;
        if (picked != null) {
          await picked.file.rename((await Slides.file(id)).path);
          store(repo.saveStudy(id, {'pages': rows, 'filename': picked.name}));
        } else {
          final existing = ref
              .read(courseGlossaryProvider(currentCourse))
              .map((t) => t.original.term.toLowerCase())
              .toSet();
          for (final row in rows) {
            if (!existing.add((row['term'] as String).toLowerCase())) continue;
            store(
              repo.saveTerm(
                currentCourse,
                TermText(row['term'], lines[row['index']].text),
                original,
                language,
                TermText(row['translation'], row['definition']),
              ),
            );
          }
          final before = ref.read(studyProvider(id)).value ?? {};
          store(
            repo.saveStudy(id, {...staleProgress(before, rows), 'cards': rows}),
          );
          notice(
            dictionary
                ? 'Created ${rows.length} cards from matching bilingual terms.'
                : 'Review the generated answers against the recording.',
          );
        }
      } finally {
        if (picked != null && await picked.file.exists()) {
          await picked.file.delete();
        }
      }
    } catch (_) {
      notice(
        slides
            ? 'Check the service and use an unlocked PDF up to 25 MB and 200 pages.'
            : 'Could not save your study cards. Check your connection.',
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> preview(int page) async {
    try {
      final file = await Slides.file(id);
      if (!await file.exists()) {
        notice('Import the PDF on this device to preview it.');
        return;
      }
      final document = await PdfDocument.openFile(file.path);
      if (!mounted) {
        await document.close();
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => _Preview(document, page)),
      );
    } catch (_) {
      notice('Could not open this PDF');
    }
  }

  Widget notes(Data data, List<GlossaryTerm> terms) {
    final lecture = ref.watch(lectureByIdProvider(id))!;
    final d = lecture.date;
    final language = ref.watch(translationLanguageProvider);
    final labels = RegExp(
      r'\b(important|exam|announcement|deadline|later|esame|importante)\b|重要|考试',
      caseSensitive: false,
    );
    final pages = (data['pages'] as List? ?? []).whereType<Data>().toList();
    final occurrences = <GlossaryTerm, int>{};
    for (final t in terms) {
      final match = termPattern(t.original.term);
      final index = lines.indexWhere((s) => match.hasMatch(s.text));
      if (index >= 0) occurrences[t] = index;
    }
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
    Widget quote(int i, String label) => ListTile(
      title: Text(label),
      subtitle: Text(lines[i].text),
      onTap: () => play(i),
      trailing: IconButton(
        tooltip: 'Correct sentence',
        icon: const Icon(Icons.edit_outlined),
        onPressed: () => correct(i),
      ),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        heading(
          '${lecture.course} · ${d.day}/${d.month}/${d.year} · ${formatDuration(lines.last.end)}',
        ),
        ListTile(
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: Text(data['filename'] ?? 'Align PDF slides'),
          subtitle: Text(
            pages.isEmpty
                ? 'Send slides and transcript to the processing service'
                : '${pages.length} pages · Tap to replace',
          ),
          onTap: busy ? null : () => process(true),
        ),
        if (busy) const LinearProgressIndicator(),
        for (final (p, page) in pages.indexed)
          if (page['index'] case final int i when i >= 0 && i < lines.length)
            ExpansionTile(
              title: Text('p${p + 1} · ${page['title']}'),
              subtitle: Text(formatDuration(lines[i].start)),
              leading: IconButton(
                tooltip: 'Preview page',
                icon: const Icon(Icons.visibility_outlined),
                onPressed: () => preview(p + 1),
              ),
              children: [
                for (
                  var n = i;
                  n <
                      (pages
                                  .skip(p + 1)
                                  .map((r) => r['index'])
                                  .whereType<int>()
                                  .firstOrNull ??
                              lines.length)
                          .clamp(i, lines.length);
                  n++
                )
                  ListTile(
                    title: Text(lines[n].text),
                    subtitle: Text(formatDuration(lines[n].start)),
                    onTap: () => play(n),
                  ),
              ],
              onExpansionChanged: (open) {
                if (open && widget.audioPath != null) play(i);
              },
            ),
        if (pages.any((p) => p['index'] == null)) heading('Unmatched slides'),
        for (final (p, page) in pages.indexed)
          if (page['index'] == null)
            ListTile(
              title: Text('p${p + 1} · ${page['title']}'),
              onTap: () => preview(p + 1),
            ),
        heading('To check'),
        if (!lines.any((s) => s.checks.isNotEmpty))
          const ListTile(title: Text('No flagged sentences')),
        for (final (i, s) in lines.indexed)
          if (s.checks.isNotEmpty)
            quote(i, '${formatDuration(s.start)} · ${s.checks.join(', ')}'),
        if (lines.any((s) => labels.hasMatch(s.text))) heading('Lecture cues'),
        for (final (i, s) in lines.indexed)
          if (labels.hasMatch(s.text))
            quote(
              i,
              '${formatDuration(s.start)} · ${labels.firstMatch(s.text)![0]}',
            ),
        heading('Term index'),
        if (occurrences.isEmpty)
          const ListTile(
            title: Text('Use a sentence menu to add a course term.'),
          ),
        for (final MapEntry(key: t, value: i) in occurrences.entries)
          ListTile(
            title: Text(t.original.term),
            subtitle: Text(
              '${formatDuration(lines[i].start)} · ${t.translations[language]?.term ?? t.original.definition}',
            ),
            onTap: () => play(i),
            onLongPress: () => editTerm(context, ref, course, term: t),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(studyProvider(id)).value ?? {};
    final terms = ref.watch(courseGlossaryProvider(course));
    final transcript = TranscriptView(
      transcript: widget.transcript,
      audioPath: widget.audioPath,
      onEdit: correct,
      onTerm: (i) =>
          editTerm(context, ref, course, quote: lines[i].text, source: source),
    );
    if (lines.isEmpty) return transcript;
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Transcript'),
              Tab(text: 'Notes'),
              Tab(text: 'Review'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                transcript,
                notes(data, terms),
                ReviewQueue(
                  id: id,
                  data: data,
                  lines: lines,
                  play: play,
                  generate: busy ? null : () => process(false),
                  local: Question.generate(
                    widget.transcript,
                    terms.map((t) => t.original.term),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatefulWidget {
  const _Preview(this.document, this.page);
  final PdfDocument document;
  final int page;
  @override
  State<_Preview> createState() => _PreviewState();
}

class _PreviewState extends State<_Preview> {
  late final controller = PdfControllerPinch(
    document: Future.value(widget.document),
    initialPage: widget.page,
  );
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Slides')),
    body: SafeArea(child: PdfViewPinch(controller: controller)),
  );
}
