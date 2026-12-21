import 'dart:convert';
import 'package:dio/dio.dart';

class AiError implements Exception {
  final String message;
  AiError(this.message);
}

Stream<String> cloudAnswer(Dio client, CancelToken token, String id,
    String question, List<Map<String, String>> history, bool retry) async* {
  final response = await client.post<ResponseBody>(
      'https://schedulenhtk.vercel.app/api/assistant',
      cancelToken: token,
      data: {'question': question, 'history': history, 'retry': retry},
      options: Options(
          headers: {'Accept': 'application/x-ndjson', 'X-AI-Client': id},
          responseType: ResponseType.stream,
          validateStatus: (s) => s != null && s >= 200 && s < 600));
  final lines = response.data!.stream
      .cast<List<int>>()
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  await for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final event = jsonDecode(line) as Map<String, dynamic>;
    if (event['error'] is String) throw AiError(event['error'] as String);
    if (event['done'] == true) return;
    if (event['answer'] is String) {
      yield event['answer'] as String;
      return;
    }
    if (event['delta'] is String) yield event['delta'] as String;
  }
  throw AiError('Ответ прерван. Повтори запрос.');
}
