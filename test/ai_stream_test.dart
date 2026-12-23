import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhtk_schedule/ai/cloud.dart';

void main() {
  Stream<String> simulate(String wire, {int status = 200}) {
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (req, handler) {
      expect(
          req.uri.toString(), 'https://schedulenhtk.vercel.app/api/assistant');
      expect(req.headers['Accept'], 'application/x-ndjson');
      expect(req.followRedirects, isFalse);
      expect(req.data, {
        'question': 'Что такое молярная масса?',
        'history': [],
        'retry': false
      });
      final pieces = Stream.fromIterable(
          utf8.encode(wire).map((b) => Uint8List.fromList([b])));
      handler.resolve(Response<ResponseBody>(
          requestOptions: req,
          statusCode: status,
          data: ResponseBody(pieces, status)));
    }));
    return cloudAnswer(dio, CancelToken(), 'integration',
        'Что такое молярная масса?', [], false);
  }

  test('UTF-8 over arbitrarily split frames including no final newline',
      () async {
    expect(
        await simulate(
                '{"delta":"Молярная масса "}\n{"delta":"воды — 18 г/моль"}\n{"done":true}')
            .join(),
        'Молярная масса воды — 18 г/моль');
  });
  test('Server rate-limit explanation is displayed', () async {
    await expectLater(
        simulate('{"error":"Лимит исчерпан"}', status: 429),
        emitsError(isA<AiError>()
            .having((e) => e.message, 'message', 'Лимит исчерпан')));
  });
  test('An incomplete stream does not look like a successful message',
      () async {
    await expectLater(simulate('{"delta":"Часть"}\n'),
        emitsInOrder(['Часть', emitsError(isA<AiError>())]));
  });
  test('An empty response does not look like a successful message', () async {
    await expectLater(simulate('{"done":true}\n'), emitsError(isA<AiError>()));
  });
}
