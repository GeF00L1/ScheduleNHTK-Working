import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class StudyAssistant extends StatefulWidget {
  const StudyAssistant({super.key});

  @override
  State<StudyAssistant> createState() => _StudyAssistantState();
}

class _StudyAssistantState extends State<StudyAssistant> {
  final input = TextEditingController();
  final client = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 25),
    followRedirects: false,
  ));
  bool busy = false;
  String result = '';

  @override
  void dispose() {
    input.dispose();
    client.close(force: true);
    super.dispose();
  }

  Future<void> ask() async {
    final question = input.text.trim();
    if (busy || question.isEmpty) return;
    setState(() {
      busy = true;
      result = 'Думаю…';
    });
    var answer = 'Не удалось получить ответ. Проверьте соединение.';
    try {
      final response = await client.post<Map<String, dynamic>>(
        'https://schedulenhtk.vercel.app/api/assistant',
        data: {'question': question},
        options: Options(validateStatus: (s) => s != null && s >= 200 && s < 600),
      );
      final value = response.data?['answer'] ?? response.data?['error'];
      if (value is String) answer = value;
    } catch (_) {
      // Keep the question available for retry.
    }
    if (mounted) {
      setState(() {
        busy = false;
        result = answer;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('НХТК AI · Бета')),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Задай вопрос по учёбе. Каждый вопрос отправляется отдельно в Groq. Не указывай личные данные. ИИ может ошибаться и не видит расписание.'),
        const SizedBox(height: 16),
        TextField(controller: input, enabled: !busy, maxLength: 600, maxLines: 4,
          decoration: const InputDecoration(hintText: 'Объясни интегралы простыми словами')),
        FilledButton(onPressed: busy ? null : ask, child: const Text('Спросить')),
        const SizedBox(height: 16),
        SelectableText(result),
      ],
    )),
  );
}
