import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhtk_schedule/ui/theme.dart';
import 'package:nhtk_schedule/ui/screens/study_assistant.dart';

void main() {
  testWidgets('Cloud Markdown follows the chat palette when themes change',
      (tester) async {
    for (final dark in [true, false, true]) {
      final palette = dark ? LinearPalette.dark : LinearPalette.light;
      await tester.pumpWidget(MaterialApp(
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          home: Scaffold(
              body: ColoredBox(
                  color: palette.surface,
                  child: const AiMarkdown(
                      'Привет! Я учебный помощник.\n\n## Заголовок\n\n- **Задание**\n\n> Цитата\n\n`формула`\n\n```\nprint(1)\n```')))));
      await tester.pumpAndSettle();
      final fields = tester.widgetList<EditableText>(find.byType(EditableText));
      expect(fields.length, greaterThanOrEqualTo(6));
      for (final field in fields) {
        final span = field.controller.buildTextSpan(
            context: tester.element(find.byType(AiMarkdown)),
            style: field.style,
            withComposing: false);
        final text = span.toPlainText();
        final color = span
                .getSpanForPosition(const TextPosition(offset: 0))
                ?.style
                ?.color ??
            field.style.color;
        expect(color, palette.textPrimary, reason: text);
      }
    }
  });
}
