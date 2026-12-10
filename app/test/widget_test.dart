import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lecture_notes/app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('phone: tap a lecture opens its page', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: LectureNotesApp()));
    expect(find.text('My lectures'), findsOneWidget);

    await tester.tap(find.text('Lecture 1 - Introduction'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Transcript of'), findsOneWidget);
  });

  testWidgets('tablet: shows two panes', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ProviderScope(child: LectureNotesApp()));
    expect(find.text('Select a lecture'), findsOneWidget);

    await tester.tap(find.text('Lecture 2 - Flutter basics'));
    await tester.pump();
    expect(find.textContaining('Transcript of'), findsOneWidget);
    expect(find.text('My lectures'), findsOneWidget); // still on home
  });
}
