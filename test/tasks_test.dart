import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/pages/tasks_page.dart';
import 'package:masar_german/voice.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Stands in for the microphone, which a widget test does not have.
class FakeVoice extends VoiceRecorder {
  FakeVoice({this.works = true});

  final bool works;
  bool started = false;
  int played = 0;

  @override
  Future<bool> start() async {
    started = works;
    return works;
  }

  @override
  Future<String?> stop() async => works ? '/tmp/fake-say.m4a' : null;

  @override
  Future<bool> playLast() async {
    played++;
    return works;
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  Future<void> open(WidgetTester tester, {VoiceRecorder? voice}) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: masarTheme(Brightness.light),
        home: LessonTasksPage(levelA1.lessons[2], voice: voice ?? FakeVoice()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('recording counts down, stops and offers playback', (
    tester,
  ) async {
    final voice = FakeVoice();
    await open(tester, voice: voice);
    expect(find.text('30 ث'), findsOneWidget);

    await tester.tap(find.text('سجّل نفسك'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(voice.started, isTrue);
    expect(find.text('بيسجّل · 28 ث'), findsOneWidget);

    await tester.tap(find.text('وقّف التسجيل'));
    await tester.pumpAndSettle();
    expect(find.text('التسجيل جاهز'), findsOneWidget);
    expect(find.text('اسمع تسجيلك'), findsOneWidget);

    await tester.tap(find.text('اسمع تسجيلك'));
    await tester.pumpAndSettle();
    expect(voice.played, 1);
    expect(find.text('سجّل تاني'), findsOneWidget);
  });

  testWidgets('a refused microphone says so instead of failing silently', (
    tester,
  ) async {
    await open(tester, voice: FakeVoice(works: false));
    await tester.tap(find.text('سجّل نفسك'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('مقدرناش نفتح الميكروفون'),
      findsOneWidget,
    );
    expect(find.text('اسمع تسجيلك'), findsNothing);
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
    expect(find.text('10 كلمات'), findsOneWidget);
    expect(find.text('اكتمل 3 من 3'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(3));
    // One clean sentence per condition.
    expect(find.text('كتبت 3 جمل على الأقل'), findsOneWidget);
    expect(find.text('أول جملة بتبدأ بحرف كبير'), findsOneWidget);
    expect(find.text('الجمل فيها 5 كلمات على الأقل'), findsOneWidget);
  });
}
