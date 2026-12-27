import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/services/recording_storage.dart';

void main() {
  late Directory folder;
  late RecordingStorage storage;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('recordings');
    storage = RecordingStorage(appFolder: () async => folder);
  });
  tearDown(() => folder.delete(recursive: true));

  PickedRecording recording(String fileName, Stream<List<int>> content) =>
      PickedRecording(fileName: fileName, read: () => content);

  test('keeps the extension, which iOS needs to play the file', () async {
    expect(await storage.find('1'), isNull);

    await storage.save(
      '1',
      recording(
        'Lecture 3.final.m4a',
        Stream.fromIterable([
          [1, 2],
          [3],
        ]),
      ),
    );
    final path = (await storage.find('1'))!;
    expect(path, endsWith('/1.m4a'));
    expect(await File(path).readAsBytes(), [1, 2, 3]);
  });

  test('lecture videos can be chosen', () {
    expect(RecordingStorage.extensions, contains('mp4'));
  });

  test('a file without extension can be saved too', () async {
    await storage.save('1', recording('recording', Stream.value([1])));
    expect(await storage.find('1'), endsWith('/1'));
  });

  test('deletes only the recording of the lecture', () async {
    await storage.save('1', recording('a.m4a', Stream.value([1])));
    await storage.save('12', recording('b.m4a', Stream.value([2])));
    await storage.delete('1');
    await storage.delete('1'); // nothing to do
    expect(await storage.find('1'), isNull);
    expect(await storage.find('12'), isNotNull);
  });

  test('an interrupted copy leaves nothing behind', () async {
    await expectLater(
      storage.save(
        '1',
        recording('a.m4a', Stream.error(const FileSystemException('gone'))),
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(await storage.find('1'), isNull);
  });
}
