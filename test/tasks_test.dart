import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/pages/tasks_page.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: masarTheme(Brightness.light),
        home: LessonTasksPage(levelA1.lessons[2]),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the speaking timer counts down and stops', (tester) async {
    await open(tester);
    expect(find.text('30 ث'), findsOneWidget);
    await tester.tap(find.text('ابدأ الكلام'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('28 ث'), findsOneWidget);
    await tester.tap(find.text('وقّف'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('28 ث'), findsOneWidget, reason: 'stopped means stopped');
  });

  testWidgets('the writing task counts words and ticks the checklist', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('0 كلمة'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'Ich heiße Youssif. Ich komme aus Kairo. Ich lerne Deutsch.',
    );
    await tester.pumpAndSettle();
    expect(find.text('10 كلمة'), findsOneWidget);
    expect(find.text('اكتمل 3 من 3'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
  });
}
