import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../models/transcription_job.dart';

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
    if (fromBuild.isNotEmpty) return fromBuild;
    // inside the Android emulator, localhost is the emulator itself
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8000'
        : 'http://localhost:8000';
  }

  /// Uploads a recording and starts transcribing it. Returns the job id.
  Future<String> createJob(String audioPath) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/jobs'))
      ..files.add(await http.MultipartFile.fromPath('file', audioPath));
    final response = await http.Response.fromStream(
      await _client.send(request),
    );
    return (await _parse(response, expectedStatus: 202)).id;
  }

  Future<TranscriptionJob> getJob(String id) async {
    final response = await _client
        .get(Uri.parse('$baseUrl/jobs/$id'))
        .timeout(const Duration(seconds: 20));
    return _parse(response, expectedStatus: 200);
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

TranscriptionJob _decodeJob(Uint8List body) => TranscriptionJob.fromJson(
  jsonDecode(utf8.decode(body)) as Map<String, dynamic>,
);
