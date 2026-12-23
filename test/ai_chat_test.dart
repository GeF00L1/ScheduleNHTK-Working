import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nhtk_schedule/providers.dart';
import 'package:nhtk_schedule/storage/schedule_repository.dart';
import 'package:nhtk_schedule/ui/screens/study_assistant.dart';
import 'package:nhtk_schedule/ui/theme.dart';
import 'package:nhtk_schedule/ui/widgets/atom.dart';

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
              return MediaQuery(
                  data:
                      MediaQuery.of(context).copyWith(disableAnimations: true),
                  child: const StudyAssistant());
            }))));
    await tester.pumpAndSettle();
    expect(find.text('Чем помочь?'), findsOneWidget);
    expect(find.byType(NhtkAtom), findsOneWidget);
    await tester.tap(find.byType(NhtkAtom));
    await tester.pumpAndSettle();
    expect(find.text('Быстрые запросы'), findsOneWidget);
    expect(find.text('Где проходит английский?'), findsOneWidget);
    await tester.tap(find.byTooltip('Назад'));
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

  testWidgets('The atom animates, pauses offstage and respects reduced motion',
      (tester) async {
    Future<void> show(bool visible, bool reduce) => tester.pumpWidget(
        MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: TickerMode(
                enabled: visible,
                child:
                    const Center(child: NhtkAtom(size: 140, active: true)))));
    await show(true, false);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await show(false, false);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(true, true);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await show(true, false);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);
  });
}
