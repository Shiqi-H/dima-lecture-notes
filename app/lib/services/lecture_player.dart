import 'package:just_audio/just_audio.dart';

/// Plays one recording. An interface, so that tests don't need real audio.
abstract interface class LecturePlayer {
  /// Opens the recording and returns its length.
  Future<Duration> load(String path);
  Stream<Duration> get position;
  Stream<bool> get playing;
  void play();
  void pause();
  void seek(Duration position);
  void dispose();
}

class JustAudioLecturePlayer implements LecturePlayer {
  final _player = AudioPlayer();

  @override
  Future<Duration> load(String path) async =>
      await _player.setFilePath(path) ?? Duration.zero;

  @override
  Stream<Duration> get position => _player.positionStream;

  // just_audio still says "playing" after reaching the end
  @override
  Stream<bool> get playing => _player.playerStateStream
      .map((s) => s.playing && s.processingState != ProcessingState.completed)
      .distinct();

  @override
  Future<void> play() async {
    if (_player.processingState == ProcessingState.completed) {
      await _player.seek(Duration.zero);
    }
    await _player.play();
  }

  @override
  void pause() => _player.pause();

  @override
  void seek(Duration position) => _player.seek(position);

  @override
  void dispose() => _player.dispose();
}
