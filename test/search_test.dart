import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/pages/search_page.dart';
import 'package:masar_german/store.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  Future<void> open(WidgetTester tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: masarTheme(Brightness.light),
        home: SearchPage(store),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('search finds a German word and where it is taught', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'helfen');
    await tester.pumpAndSettle();
    // Every hit shows the lesson it came from, as plain text.
    expect(find.textContaining('A1-L'), findsWidgets);
  });

  testWidgets('search finds a grammar note from its Arabic text', (
    tester,
  ) async {
    await open(tester);
    final note = levelA1.lessons[2].notes.first;
    final needle = note.title.split(' ').first;
    await tester.enterText(find.byType(TextField), needle);
    await tester.pumpAndSettle();
    expect(find.textContaining('A1-L'), findsWidgets);
  });

  testWidgets('an empty search shows the prompt, a miss says so', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('اكتب كلمة'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzzzzz');
    await tester.pumpAndSettle();
    expect(find.text('مفيش نتيجة'), findsOneWidget);
  });
}
