import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/ai_settings.dart';
import '../models/language.dart';
import '../models/outline.dart';
import '../models/study.dart';
import '../models/transcript.dart';
import '../models/transcription_job.dart';
import '../utils/local_host.dart';

// 后端给出了原因的错误 (error)，可以直接显示给用户
class ServiceException implements Exception {
  const ServiceException(this.message);
  final String message;
}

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

  /// The pages of [pdf], each with the sentence where it starts or null.
  Future<List<Data>> alignSlides(Transcript transcript, File pdf) async {
    final lines = transcript.sentences.map((s) => s.text).toList();
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/slides'))
      ..fields['sentences'] = jsonEncode(lines)
      ..files.add(await http.MultipartFile.fromPath('file', pdf.path));
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 90));
    final rows = _json(response);
    if (rows is! List || rows.isEmpty || rows.length > 200) {
      throw const FormatException();
    }
    for (final row in rows) {
      if (row is! Data || row['title'] is! String) {
        throw const FormatException();
      }
      final i = row['index'];
      if (i != null && (i is! int || i < 0 || i >= lines.length)) {
        throw const FormatException();
      }
    }
    return rows.cast<Data>();
  }

  Future<List<String>> models(AiProvider provider, String key) async {
    final response = await _client
        .get(
          Uri.parse('$baseUrl/providers/${provider.id}/models'),
          headers: _keyHeader(key),
        )
        .timeout(const Duration(seconds: 30));
    return List<String>.from(_json(response));
  }

  Future<(Outline, List<Data>)> outline(
    Transcript transcript,
    Language language,
    AiSettings settings,
    List<String> terms,
  ) async {
    final lines = transcript.sentences.map((s) => s.text).toList();
    final response = await _client
        .post(
          Uri.parse('$baseUrl/outline'),
          headers: {
            'Content-Type': 'application/json',
            ..._keyHeader(settings.key),
          },
          body: jsonEncode({
            'sentences': lines,
            'language': language.code,
            'provider': settings.provider.id,
            'model': settings.model,
            'terms': terms,
          }),
        )
        .timeout(const Duration(minutes: 16));
    final data = _json(response);
    return (Outline.fromJson(data), List<Data>.from(data['terms']));
  }

  Map<String, String> _keyHeader(String key) => {
    if (key.isNotEmpty) 'X-Provider-Key': key,
  };

  dynamic _json(http.Response response) {
    final text = utf8.decode(response.bodyBytes);
    if (response.statusCode == 200) return jsonDecode(text);
    // 500 错误不是 JSON，不能解析
    if (response.statusCode != 500) {
      final detail = jsonDecode(text)['detail'];
      if (detail is String) throw ServiceException(detail);
    }
    throw HttpException('Unexpected status ${response.statusCode}');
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
