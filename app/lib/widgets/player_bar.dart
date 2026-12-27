import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/player_providers.dart';
import '../utils/format_duration.dart';

/// Play button, slider and times for one recording.
class PlayerBar extends ConsumerWidget {
  const PlayerBar({super.key, required this.audioPath});

  final String audioPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final duration = ref.watch(durationProvider(audioPath));
    if (duration.hasError) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('This recording cannot be played'),
      );
    }

    final total = duration.value ?? Duration.zero;
    final current = ref.watch(positionProvider(audioPath)).value;
    final position = (current ?? Duration.zero) > total
        ? total
        : current ?? Duration.zero;
    final playing = ref.watch(playingProvider(audioPath)).value ?? false;
    final player = ref.watch(playerProvider(audioPath));
    final ready = duration.hasValue;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton.filled(
            onPressed: !ready
                ? null
                : playing
                ? player.pause
                : player.play,
            tooltip: playing ? 'Pause' : 'Play',
            icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          ),
          Expanded(
            child: Slider(
              max: total.inMilliseconds.toDouble(),
              value: position.inMilliseconds.toDouble(),
              semanticFormatterCallback: (ms) =>
                  formatDuration(Duration(milliseconds: ms.round())),
              onChanged: ready
                  ? (ms) => player.seek(Duration(milliseconds: ms.round()))
                  : null,
            ),
          ),
          // 字体太大时手机上放不下 (overflow)
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.5,
            child: Text(
              '${formatDuration(position)} / ${formatDuration(total)}',
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}
