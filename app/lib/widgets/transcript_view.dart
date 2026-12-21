import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/transcript.dart';
import '../providers/player_providers.dart';
import '../utils/format_duration.dart';

/// The sentences of a lecture. Tapping one plays the recording from there, if
/// the recording is on this device.
class TranscriptView extends ConsumerWidget {
  const TranscriptView({
    super.key,
    required this.transcript,
    required this.audioPath,
    this.onEdit,
    this.onTerm,
  });

  final ValueChanged<int>? onEdit, onTerm;
  final Transcript transcript;
  final String? audioPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (transcript.sentences.isEmpty) {
      return const Center(child: Text('No speech found in this recording'));
    }
    final audioPath = this.audioPath;
    // rebuild only when the sentence changes, not at every position update
    final current = audioPath == null
        ? -1
        : ref.watch(
            positionProvider(audioPath).select(
              (position) => transcript.indexAt(position.value ?? Duration.zero),
            ),
          );

    return ListView.builder(
      // leave room for the button of the home page on tablets
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: transcript.sentences.length,
      itemBuilder: (context, i) {
        final sentence = transcript.sentences[i];
        return ListTile(
          leading: Text(formatDuration(sentence.start)),
          title: Text(sentence.text),
          trailing: onEdit == null
              ? null
              : PopupMenuButton<String>(
                  tooltip: 'Sentence actions',
                  onSelected: (v) => v == 'edit' ? onEdit!(i) : onTerm?.call(i),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text('Correct sentence'),
                    ),
                    PopupMenuItem(value: 'term', child: Text('Add term')),
                  ],
                ),
          selected: i == current,
          selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
          selectedColor: Theme.of(context).colorScheme.onPrimaryContainer,
          onTap: audioPath == null
              ? null
              : () {
                  final player = ref.read(playerProvider(audioPath));
                  player.seek(sentence.start);
                  player.play();
                },
        );
      },
    );
  }
}
