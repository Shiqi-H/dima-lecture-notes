// Talks to our Python processing service (see ../../backend).
// TODO: upload recording, poll job status, fetch transcript with word timestamps.
class ProcessingApi {
  ProcessingApi({this.baseUrl = 'http://localhost:8000'});

  final String baseUrl;
}
