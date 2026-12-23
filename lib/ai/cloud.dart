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
          followRedirects: false,
          headers: {'Accept': 'application/x-ndjson', 'X-AI-Client': id},
          responseType: ResponseType.stream,
          validateStatus: (s) => s != null && s >= 200 && s < 600));
  var bytes = 0;
  var characters = 0;
  final lines = response.data!.stream
      .cast<List<int>>()
      .map((chunk) {
        bytes += chunk.length;
        if (bytes > 512 * 1024) throw AiError('Ответ слишком большой.');
        return chunk;
      })
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .timeout(const Duration(seconds: 52));
  await for (final line in lines) {
    if (line.trim().isEmpty) continue;
    final event = jsonDecode(line) as Map<String, dynamic>;
    final error = event['error'];
    if (error is String) {
      throw AiError(error.length > 250 ? 'Не удалось получить ответ.' : error);
    }
    final text = event['answer'] ?? event['delta'];
    if (text is String && text.isNotEmpty) {
      characters += text.length;
      if (characters > 12000) throw AiError('Ответ слишком большой.');
      yield text;
    }
    if (event['done'] == true || event['answer'] != null) {
      if (characters == 0) {
        throw AiError('Получен пустой ответ. Повтори запрос.');
      }
      return;
    }
  }
  throw AiError('Ответ прерван. Повтори запрос.');
}
