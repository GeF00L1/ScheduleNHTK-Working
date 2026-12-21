import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nhtk_schedule/providers.dart';
import 'package:nhtk_schedule/storage/schedule_repository.dart';
import 'package:nhtk_schedule/ui/screens/study_assistant.dart';
import 'package:nhtk_schedule/ui/theme.dart';

class _Repo extends Fake implements ScheduleRepository {
  @override
  Future<List<String>> allGroups() async => ['221'];
}

class _Group extends GroupController {
  @override
  Future<String?> build() async => '221';
}

void main() {
  testWidgets('Compact chat: offline reply, retry, new chat and delete',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
        overrides: [
          selectedGroupProvider.overrideWith(_Group.new),
          scheduleRepoProvider.overrideWithValue(_Repo())
        ],
        child: MaterialApp(
            theme: AppTheme.dark(),
            home: Consumer(builder: (context, ref, _) {
              ref.watch(selectedGroupProvider);
              return const StudyAssistant();
            }))));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Привет');
    await tester.tap(find.byTooltip('Отправить'));
    await tester.pumpAndSettle();
    expect(find.text('На устройстве'), findsOneWidget);
    await tester.tap(find.byTooltip('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Привет'), findsOneWidget);
    await tester.tap(find.byTooltip('Новый чат'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('История'));
    await tester.pumpAndSettle();
    expect(find.text('Привет'), findsOneWidget);
    await tester.tap(find.byTooltip('Удалить чат').last);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('ai.chats.v1'), isNot(contains('Привет')));
  });
}
