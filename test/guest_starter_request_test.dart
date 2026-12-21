import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/features/onboarding/data/starter_plan_repository.dart';

class PreviewAdapter implements HttpClientAdapter {
  final int failureStatus;
  int calls = 0;
  PreviewAdapter(this.failureStatus);
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls++;
    expect(options.receiveTimeout, const Duration(seconds: 60));
    return ResponseBody.fromString(
        calls == 1
            ? 'upstream unavailable'
            : '{"data":{"token":"preview","preview":{}}}',
        calls == 1 ? failureStatus : 200,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('Interrupted tunnel preview retries and returns the plan', () async {
    final adapter = PreviewAdapter(502);
    final client = Dio()..httpClientAdapter = adapter;
    final result = await StarterPlanRepository.previewGuest(
        profile: {}, timezone: 'UTC', client: client);
    expect(result['token'], 'preview');
    expect(adapter.calls, 2);
    client.close();
  });
  test('Invalid preferences and rate limits are not replayed', () async {
    for (final status in [400, 429, 503]) {
      final adapter = PreviewAdapter(status);
      final client = Dio()..httpClientAdapter = adapter;
      await expectLater(
          StarterPlanRepository.previewGuest(
              profile: {}, timezone: 'UTC', client: client),
          throwsA(isA<DioException>()));
      expect(adapter.calls, 1);
      client.close();
    }
  });
}
