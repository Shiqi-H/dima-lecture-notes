import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/ai_settings.dart';
import '../models/outline.dart';
import '../models/study.dart';
import '../models/transcript.dart';
import '../providers/ai_providers.dart';
import '../utils/format_duration.dart';
import 'exam_reminder.dart';
import 'mind_map.dart';

class OutlineView extends ConsumerWidget {
  const OutlineView({
    super.key,
    required this.id,
    required this.course,
    required this.data,
    required this.transcript,
    required this.play,
  });
  final String id, course;
  final Data data;
  final Transcript transcript;
  final ValueChanged<int> play;

  Future<bool> _confirm(BuildContext context, AiProvider provider) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Send to ${provider.label}?'),
          content: Text(
            'The whole transcript and the course glossary will be sent to '
            '${provider.label}. Do this only if the professor allows it. '
            'The recording stays here.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Send'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(aiSettingsProvider).value;
    final progress = ref.watch(outlineProvider(id));
    Outline? outline;
    if (data['outline'] != null) outline = Outline.fromJson(data['outline']);
    final theme = Theme.of(context).textTheme;
    String time(int i) => formatDuration(transcript.sentences[i].start);

    Future<void> generate() async {
      if (settings?.model == null) {
        context.push('/settings');
        return;
      }
      // 用云端 (cloud) 之前先问一下用户
      final provider = settings!.provider;
      if (provider.isCloud && !await _confirm(context, provider)) return;
      if (!context.mounted) return;
      await ref.read(outlineProvider(id).notifier).generate(transcript, course);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 96),
      children: [
        if (outline != null) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(outline.title, style: theme.titleLarge),
          ),
          ListTile(
            leading: const Icon(Icons.account_tree_outlined),
            title: const Text('Mind map'),
            onTap: () async {
              final index = await Navigator.push(
                context,
                MaterialPageRoute<int>(
                  builder: (_) => MindMapScreen(outline: outline!),
                ),
              );
              if (index != null && context.mounted) play(index);
            },
          ),
          for (final (n, section) in outline.sections.indexed) ...[
            ListTile(
              title: Text(
                '${n + 1}. ${section.title}',
                style: theme.titleMedium,
              ),
              trailing: Text(time(section.index)),
              onTap: () => play(section.index),
            ),
            for (final point in section.points)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.only(left: 32, right: 16),
                title: Text(point.text, style: theme.bodyMedium),
                trailing: Text(time(point.index)),
                onTap: () => play(point.index),
              ),
          ],
          const Divider(),
        ],
        if (progress.isLoading) const LinearProgressIndicator(),
        ListTile(
          enabled: !progress.isLoading,
          leading: const Icon(Icons.auto_awesome_outlined),
          title: Text(
            progress.isLoading
                ? 'Writing the outline…'
                : outline == null
                ? 'Write the outline'
                : 'Write it again',
          ),
          subtitle: Text(
            progress.isLoading
                ? 'This can take a few minutes. You can leave this page.'
                : settings?.model == null
                ? 'Choose an AI model first'
                : '${settings!.provider.label} · ${settings.model}',
          ),
          onTap: generate,
        ),
        if (progress.hasError)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${progress.error}',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ExamReminder(
          id: id,
          exam: DateTime.tryParse(data['exam']?.toString() ?? ''),
        ),
      ],
    );
  }
}
