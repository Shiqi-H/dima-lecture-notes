import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/study.dart';
import '../models/transcript.dart';
import '../providers/user_providers.dart';
import '../services/reminders.dart';
import '../utils/format_duration.dart';

class ReviewQueue extends ConsumerStatefulWidget {
  const ReviewQueue({
    super.key,
    required this.id,
    required this.data,
    required this.lines,
    required this.play,
    required this.generate,
    required this.local,
  });
  final String id;
  final Data data;
  final List<Sentence> lines;
  final List<Question> local;
  final ValueChanged<int> play;
  final VoidCallback? generate;
  @override
  ConsumerState<ReviewQueue> createState() => _ReviewQueueState();
}

class _ReviewQueueState extends ConsumerState<ReviewQueue> {
  String? revealed;
  DateTime? get exam =>
      DateTime.tryParse(widget.data['exam']?.toString() ?? '');
  String date(DateTime d) => '${d.day}/${d.month}/${d.year}';
  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> save(Data patch) async {
    try {
      await ref.read(userRepositoryProvider)!.saveStudy(widget.id, patch);
    } catch (_) {
      message('Could not save your review');
    }
  }

  Future<void> remind(DateTime? due) async {
    try {
      if (due == null) {
        await Reminders.cancel(widget.id);
        message('Reminder cancelled');
        return;
      }
      if (!await Reminders.enable()) {
        message('Enable notifications in Settings to get reminders');
        return;
      }
      await Reminders.schedule(widget.id, due);
      message('Reminder set for ${due.toString().substring(0, 16)}');
    } catch (_) {
      message('Could not schedule a reminder on this device');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final item in (widget.data['cards'] as List? ?? []))
        if (item case {'index': int i, 'question': String q, 'answer': String a}
            when i >= 0 && i < widget.lines.length)
          Question(i, q, a),
    ];
    final questions = cards.isEmpty ? widget.local : cards;
    final now = DateTime.now();
    String key(Question q) => '${cards.isEmpty ? "local" : "model"}_${q.key}';
    Review? progress(Question q) => Review.read(widget.data[key(q)]);
    final future =
        questions
            .map(progress)
            .whereType<Review>()
            .map((r) => r.due)
            .where((d) => d.isAfter(now))
            .toList()
          ..sort();
    final pending = questions
        .where((q) => !(progress(q)?.due.isAfter(now) ?? false))
        .toList();
    final next = pending.firstOrNull;
    final due = future.firstOrNull ?? now.add(const Duration(minutes: 10));
    final last = exam?.subtract(const Duration(days: 1));
    void grade(bool known) {
      if (next == null) return;
      setState(() => revealed = null);
      save({
        key(next): Review.grade(progress(next), known, now, exam).toJson(),
      });
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Text(
          '${pending.length} due · ${questions.length} cards',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (next == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              future.isEmpty
                  ? 'No questions available'
                  : 'Next review · ${due.toString().substring(0, 16)}',
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    next.prompt,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  TextButton.icon(
                    onPressed: () => widget.play(next.index),
                    icon: const Icon(Icons.headphones),
                    label: Text(
                      'Source · ${formatDuration(widget.lines[next.index].start)}',
                    ),
                  ),
                  if (revealed != key(next))
                    FilledButton(
                      onPressed: () => setState(() => revealed = key(next)),
                      child: const Text('Show answer'),
                    )
                  else ...[
                    Text(next.answer),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: () => grade(false),
                          child: const Text('Again'),
                        ),
                        FilledButton(
                          onPressed: () => grade(true),
                          child: const Text('Got it'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ListTile(
          leading: const Icon(Icons.event),
          title: Text(exam == null ? 'Set exam date' : 'Exam · ${date(exam!)}'),
          onTap: () async {
            final chosen = await showDatePicker(
              context: context,
              firstDate: now.add(const Duration(days: 1)),
              lastDate: DateTime(now.year + 5),
            );
            if (chosen != null && mounted) {
              await save({
                'exam': chosen.add(const Duration(hours: 9)).toIso8601String(),
              });
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: const Text('Remind me once'),
          subtitle: Text(
            (last != null && last.isAfter(now) && last.isBefore(due)
                    ? last
                    : due)
                .toString()
                .substring(0, 16),
          ),
          onTap: () => remind(
            last != null && last.isAfter(now) && last.isBefore(due)
                ? last
                : due,
          ),
          trailing: IconButton(
            tooltip: 'Cancel reminder',
            icon: const Icon(Icons.notifications_off_outlined),
            onPressed: () => remind(null),
          ),
        ),
        if (widget.generate == null) const LinearProgressIndicator(),
        ListTile(
          leading: const Icon(Icons.auto_awesome_outlined),
          title: const Text('Generate questions and terms'),
          subtitle: const Text(
            'Send transcript to the configured local model. Check answers against the source.',
          ),
          onTap: widget.generate,
        ),
        if (cards.isNotEmpty)
          TextButton(
            onPressed: () => save({'cards': []}),
            child: const Text('Use local questions'),
          ),
      ],
    );
  }
}
