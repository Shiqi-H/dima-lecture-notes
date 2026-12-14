import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  late TestApp app;

  setUp(() => app = TestApp(userId: null));

  Future<void> fill(WidgetTester tester, String email, String password) async {
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), email);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      password,
    );
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('sign in and out', (tester) async {
    await app.start(tester);
    expect(find.text('My lectures'), findsNothing);

    await fill(tester, ' ada@polimi.it ', 'correct horse');
    await tap(tester, 'Sign in');
    expect(find.text('My lectures'), findsOneWidget);

    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('My lectures'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('wrong password', (tester) async {
    await app.start(tester);
    await fill(tester, 'ada@polimi.it', 'wrong');
    await tap(tester, 'Sign in');
    expect(find.text('Wrong email or password'), findsOneWidget);
    expect(find.text('My lectures'), findsNothing);
  });

  testWidgets('create an account', (tester) async {
    await app.start(tester);
    await tap(tester, 'Create a new account');

    await fill(tester, 'not an email', 'short');
    await tap(tester, 'Create account');
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);

    await fill(tester, 'ada@polimi.it', 'long enough');
    await tap(tester, 'Create account');
    expect(
      find.text('There is already an account with this email'),
      findsOneWidget,
    );

    await fill(tester, 'alan@polimi.it', 'long enough');
    await tap(tester, 'Create account');
    expect(find.text('My lectures'), findsOneWidget);
  });

  testWidgets('forgotten password', (tester) async {
    await app.start(tester);
    await tap(tester, 'Forgot your password?');
    expect(app.auth.resets, isEmpty, reason: 'no email address yet');

    await fill(tester, 'ada@polimi.it', '');
    await tap(tester, 'Forgot your password?');
    expect(app.auth.resets, ['ada@polimi.it']);
    expect(find.textContaining('we sent it an email'), findsOneWidget);
  });

  testWidgets('users only see their own lectures', (tester) async {
    await app.repository.saveLecture(lecture('of Ada'));
    app.auth.passwords['alan@polimi.it'] = 'enigma enigma';
    await app.start(tester, size: tablet);

    await fill(tester, 'ada@polimi.it', 'correct horse');
    await tap(tester, 'Sign in');
    await tap(tester, 'Lecture of Ada');
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();

    await fill(tester, 'alan@polimi.it', 'enigma enigma');
    await tap(tester, 'Sign in');
    expect(find.text('Lecture of Ada'), findsNothing);
    expect(find.text('Select a lecture'), findsOneWidget);
  });
}
