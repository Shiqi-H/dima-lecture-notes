import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../models/transcript.dart';
import '../providers/player_providers.dart';
import '../utils/format_duration.dart';

/// The sentences of a lecture. Tapping one plays the recording from there, if
/// the recording is on this device. The list follows the recording until the
/// user scrolls it.
class TranscriptView extends ConsumerStatefulWidget {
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
  ConsumerState<TranscriptView> createState() => _TranscriptViewState();
}

class _TranscriptViewState extends ConsumerState<TranscriptView> {
  // sentences have different heights: this list can scroll to one by its index
  final _scroll = ItemScrollController();
  final _positions = ItemPositionsListener.create();
  bool _following = true;

  /// Where the current sentence goes, from 0 (top) to 1 (bottom).
  static const _alignment = 0.25;

  void _follow(int? previous, int current) {
    // playing goes on one sentence at a time, anything else is a jump of the
    // user to another point of the recording
    final jumped = previous == null || (current - previous).abs() > 1;
    if (jumped && !_following) setState(() => _following = true);
    if (!_following || current < 0 || !_scroll.isAttached) return;

    final visible = _positions.itemPositions.value.any(
      (p) =>
          p.index == current &&
          p.itemLeadingEdge >= 0 &&
          p.itemTrailingEdge <= 0.8,
    );
    if (visible) return;
    if (jumped) {
      _scroll.jumpTo(index: current, alignment: _alignment);
    } else {
      _scroll.scrollTo(
        index: current,
        alignment: _alignment,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  void _resume(int current) {
    setState(() => _following = true);
    _scroll.jumpTo(index: current, alignment: _alignment);
  }

  @override
  Widget build(BuildContext context) {
    final TranscriptView(:transcript, :audioPath, :onEdit, :onTerm) = widget;
    if (transcript.sentences.isEmpty) {
      return const Center(child: Text('No speech found in this recording'));
    }
    // rebuild only when the sentence changes, not at every position update
    var current = -1;
    if (audioPath != null) {
      final index = positionProvider(audioPath).select(
        (position) => transcript.indexAt(position.value ?? Duration.zero),
      );
      current = ref.watch(index);
      ref.listen(index, _follow);
    }

    final list = ScrollablePositionedList.builder(
      itemScrollController: _scroll,
      itemPositionsListener: _positions,
      // when coming back from another tab
      initialScrollIndex: current < 0 ? 0 : current,
      initialAlignment: current <= 0 ? 0 : _alignment,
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
                  onSelected: (v) => v == 'edit' ? onEdit(i) : onTerm?.call(i),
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

    return Stack(
      children: [
        NotificationListener<UserScrollNotification>(
          onNotification: (notification) {
            // only the fingers of the user have a direction, not our scrolling
            if (_following &&
                current >= 0 &&
                notification.direction != ScrollDirection.idle) {
              setState(() => _following = false);
            }
            return false;
          },
          child: list,
        ),
        if (!_following && current >= 0)
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: () => _resume(current),
                icon: const Icon(Icons.my_location),
                label: const Text('Follow recording'),
              ),
            ),
          ),
      ],
    );
  }
}
