import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/lecture_player.dart';

/// Creates players. Replaced in tests.
final playerFactoryProvider = Provider<LecturePlayer Function()>(
  (ref) => JustAudioLecturePlayer.new,
);

/// The player of the recording at a given path, closed when leaving the page.
final playerProvider = Provider.autoDispose.family<LecturePlayer, String>((
  ref,
  audioPath,
) {
  final player = ref.watch(playerFactoryProvider)();
  ref.onDispose(player.dispose);
  return player;
});

/// Opens the recording and gives its length.
final durationProvider = FutureProvider.autoDispose.family<Duration, String>(
  (ref, audioPath) => ref.watch(playerProvider(audioPath)).load(audioPath),
  retry: (_, _) => null, // a broken file will not get better
);

final positionProvider = StreamProvider.autoDispose.family<Duration, String>(
  (ref, audioPath) => ref.watch(playerProvider(audioPath)).position,
);

final playingProvider = StreamProvider.autoDispose.family<bool, String>(
  (ref, audioPath) => ref.watch(playerProvider(audioPath)).playing,
);
