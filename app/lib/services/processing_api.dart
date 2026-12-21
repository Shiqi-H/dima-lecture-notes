import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/study.dart';
import '../models/transcript.dart';
import '../models/transcription_job.dart';
import '../utils/local_host.dart';

/// Talks to our Python processing service (see ../../../backend).
class ProcessingApi {
  ProcessingApi({String? baseUrl, http.Client? client})
    : baseUrl = baseUrl ?? _defaultUrl,
      _client =
          client ??
          IOClient(
            HttpClient()..connectionTimeout = const Duration(seconds: 10),
          );

  final String baseUrl;
  final http.Client _client;

  /// On a real phone pass the address of the computer running the backend:
  /// `flutter run --dart-define=API_URL=http://192.168.1.10:8000`
  static String get _defaultUrl {
    const fromBuild = String.fromEnvironment('API_URL');
    return fromBuild.isNotEmpty ? fromBuild : 'http://$localHost:8000';
  }

  /// Uploads a recording and starts transcribing it. Returns the job id.
  ///
  /// [terms] are the glossary of the course, most important first: Whisper
  /// uses them as a hint to spell them right.
  Future<String> createJob(
    String audioPath, {
    List<String> terms = const [],
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/jobs'))
      ..files.add(await http.MultipartFile.fromPath('file', audioPath));
    if (terms.isNotEmpty) request.fields['terms'] = terms.join('\n');
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    return (await _parse(response, expectedStatus: 202)).id;
  }

  /// Null if the service does not know the job, e.g. because it was restarted.
  Future<TranscriptionJob?> getJob(String id) async {
    final response = await _client
        .get(Uri.parse('$baseUrl/jobs/$id'))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == HttpStatus.notFound) return null;
    return _parse(response, expectedStatus: 200);
  }

  Future<List<Data>> study(
    Transcript transcript,
    String language, {
    File? pdf,
  }) async {
    final lines = transcript.sentences.map((s) => s.text).toList();
    final http.Response response;
    if (pdf == null) {
      response = await _client
          .post(
            Uri.parse('$baseUrl/study'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'sentences': lines, 'language': language}),
          )
          .timeout(const Duration(seconds: 110));
    } else {
      final request =
          http.MultipartRequest('POST', Uri.parse('$baseUrl/slides'))
            ..fields['sentences'] = jsonEncode(lines)
            ..files.add(await http.MultipartFile.fromPath('file', pdf.path));
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 90));
    }
    if (response.statusCode != 200) {
      throw HttpException('Study service: ${response.statusCode}');
    }
    final raw = jsonDecode(utf8.decode(response.bodyBytes));
    final rows = pdf != null
        ? raw
        : raw is Map
        ? raw['items']
        : null;
    if (rows is! List ||
        rows.isEmpty ||
        rows.length > (pdf == null ? 15 : 200)) {
      throw const FormatException();
    }
    final seen = <int>{};
    for (final row in rows) {
      if (row is! Data) throw const FormatException();
      final i = row['index'];
      if (pdf != null && row['title'] is! String) throw const FormatException();
      if (pdf != null && i == null) continue;
      if (i is! int || i < 0 || i >= lines.length) {
        throw const FormatException();
      }
      if (pdf == null) {
        for (final key in [
          'question',
          'answer',
          'term',
          'translation',
          'definition',
        ]) {
          final v = row[key];
          if (v is! String || v.trim().isEmpty || v.length > 2000) {
            throw const FormatException();
          }
        }
        if (!lines[i].toLowerCase().contains(
          (row['term'] as String).toLowerCase(),
        )) {
          throw const FormatException();
        }
      }
    }
    return rows
        .cast<Data>()
        .where((r) => pdf != null || seen.add(r['index']))
        .toList();
  }

  Future<TranscriptionJob> _parse(
    http.Response response, {
    required int expectedStatus,
  }) {
    if (response.statusCode != expectedStatus) {
      throw HttpException('Unexpected status ${response.statusCode}');
    }
    // the transcript of a long lecture is big: decode it on another isolate,
    // so that the interface does not freeze
    return compute(_decodeJob, response.bodyBytes);
  }
}

TranscriptionJob _decodeJob(Uint8List body) {
  try {
    final job = TranscriptionJob.fromJson(
      jsonDecode(utf8.decode(body)) as Map<String, dynamic>,
    );
    if (job.id.isEmpty ||
        !job.progress.isFinite ||
        job.progress < 0 ||
        job.progress > 1 ||
        (job.status == JobStatus.done && job.transcript == null)) {
      throw const FormatException('Invalid job');
    }
    return job;
  } on TypeError {
    throw const FormatException('Malformed job');
  } on ArgumentError {
    throw const FormatException('Unknown status');
  }
}
