import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nhtk_schedule/ui/widgets/winter_decoration.dart';

void main() {
  test('Winter decorations follow the December and January boundaries', () {
    expect(showsWinterDecoration(12, 14), isFalse);
    expect(showsWinterDecoration(12, 15), isTrue);
    expect(showsWinterDecoration(1, 14), isTrue);
    expect(showsWinterDecoration(1, 15), isFalse);
  });

  testWidgets('Snow stops for reduced motion and inactive tabs',
      (tester) async {
    Future<void> show({bool reduced = false, bool active = true}) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: TickerMode(enabled: active, child: const WinterDecoration()),
        ),
      );
    }

    await show();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    await show(reduced: true);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    expect(find.byType(WinterDecoration), findsOneWidget);

    await show();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    await show(active: false);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });
}
