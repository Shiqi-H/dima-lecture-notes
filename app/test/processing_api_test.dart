import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lecture_notes/models/transcription_job.dart';
import 'package:lecture_notes/services/processing_api.dart';

void main() {
  http.Response json(Object body, int status) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json'},
  );

  ProcessingApi api(Future<http.Response> Function(http.Request) handler) =>
      ProcessingApi(baseUrl: 'http://test', client: MockClient(handler));

  test('createJob uploads the recording', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/lecture.m4a')
      ..writeAsStringSync('audio data');

    late http.Request sent;
    final id = await api((request) async {
      sent = request;
      return json({'id': 'abc', 'status': 'queued', 'progress': 0}, 202);
    }).createJob(file.path);

    expect(id, 'abc');
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://test/jobs');
    expect(sent.body, contains('name="file"'));
    expect(sent.body, contains('audio data'));
    expect(sent.body, isNot(contains('name="terms"')));
  });

  test('createJob sends the glossary terms, one per line', () async {
    final folder = await Directory.systemTemp.createTemp();
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/lecture.m4a')..writeAsStringSync('a');

    late http.Request sent;
    await api((request) async {
      sent = request;
      return json({'id': 'abc', 'status': 'queued', 'progress': 0}, 202);
    }).createJob(file.path, terms: ['Riverpod', 'setState']);

    expect(sent.body, contains('name="terms"\r\n\r\nRiverpod\nsetState'));
  });

  test('getJob reads the transcript', () async {
    final job = await api((request) async {
      expect(request.url.toString(), 'http://test/jobs/abc');
      return json({
        'id': 'abc',
        'status': 'done',
        'progress': 1,
        'error': null,
        'transcript': {
          'language': 'it',
          'duration': 3.5,
          'sentences': [
            {'start': 0, 'end': 1.25, 'text': 'Perché?', 'words': []},
            {'start': 1.5, 'end': 3.5, 'text': '大家好。', 'words': []},
          ],
        },
      }, 200);
    }).getJob('abc');

    expect(job!.status, JobStatus.done);
    expect(job.transcript!.language, 'it');
    final sentences = job.transcript!.sentences;
    expect(sentences.map((s) => s.text), ['Perché?', '大家好。']);
    expect(sentences.first.end, const Duration(milliseconds: 1250));
  });

  test('an unknown job is null', () async {
    final job = await api((_) async => http.Response('', 404)).getJob('abc');
    expect(job, isNull);
  });

  test('a server error becomes an exception', () {
    expect(
      api((_) async => http.Response('', 500)).getJob('abc'),
      throwsA(isA<HttpException>()),
    );
  });

  test('malformed jobs fail before a broken player can open', () async {
    for (final job in [
      {'id': 'a', 'status': 'done', 'progress': 1},
      {'id': 'a', 'status': 'queued', 'progress': -1},
      {'id': 'a', 'status': 'unknown', 'progress': 0},
      {'id': 42},
    ]) {
      await expectLater(
        api((_) async => json(job, 200)).getJob('a'),
        throwsFormatException,
      );
    }
  });
}
