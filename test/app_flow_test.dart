import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/app.dart';
import 'package:taskflow/services/auth_service.dart';

import 'helpers/test_database.dart';

Future<void> pumpApp(WidgetTester tester) async {
  // Use a typical phone screen (411 x 891 logical pixels).
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  final database = await openTestDatabase();
  addTearDown(database.close);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthService(database, prefs);
  await auth.restoreSession();

  await tester.pumpWidget(TaskFlowApp(auth: auth, database: database));
  await tester.pumpAndSettle();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> signUp(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
  await tester.pumpAndSettle();
  await tester.enterText(field('Full name'), 'Jane Doe');
  await tester.enterText(field('Email'), 'jane@example.com');
  await tester.enterText(field('Password'), 'secret1');
  await tester.enterText(field('Confirm password'), 'secret1');
  await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
  await tester.pumpAndSettle();
}

Future<void> addTask(WidgetTester tester, String title) async {
  await tester.tap(find.widgetWithText(FloatingActionButton, 'New Task'));
  await tester.pumpAndSettle();
  await tester.enterText(field('Title'), title);
  await tester.tap(find.widgetWithText(FilledButton, 'Create Task'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts on the sign in screen', (tester) async {
    await pumpApp(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign In'), findsOneWidget);
  });

  testWidgets('sign in validates the form', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pump();
    expect(find.text('Please enter your email'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);

    await tester.enterText(field('Email'), 'not-an-email');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pump();
    expect(find.text('Please enter a valid email address'), findsOneWidget);
  });

  testWidgets('sign in shows an error for an unknown account', (tester) async {
    await pumpApp(tester);

    await tester.enterText(field('Email'), 'nobody@example.com');
    await tester.enterText(field('Password'), 'whatever');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Incorrect email or password.'), findsOneWidget);
  });

  testWidgets('sign up validates matching passwords', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Sign Up'));
    await tester.pumpAndSettle();

    await tester.enterText(field('Full name'), 'Jane Doe');
    await tester.enterText(field('Email'), 'jane@example.com');
    await tester.enterText(field('Password'), 'secret1');
    await tester.enterText(field('Confirm password'), 'different');
    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('full flow: sign up, manage tasks, profile, sign out, sign in', (
    tester,
  ) async {
    await pumpApp(tester);

    // Sign up lands on the tasks page.
    await signUp(tester);
    expect(find.text('My Tasks'), findsOneWidget);
    expect(find.text('Hello, Jane!'), findsOneWidget);
    expect(find.text('Nothing here yet'), findsOneWidget);

    // Add two tasks.
    await addTask(tester, 'Finish Flutter project');
    await addTask(tester, 'Buy groceries');
    expect(find.text('Finish Flutter project'), findsOneWidget);
    expect(find.text('Buy groceries'), findsOneWidget);
    expect(find.text('You have 2 tasks left to do.'), findsOneWidget);

    // Complete one, then check the filters.
    await tester.tap(find.bySemanticsLabel('Mark "Buy groceries" as done'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 completed · 50%'), findsOneWidget);

    await tester.tap(find.text('Done (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Buy groceries'), findsOneWidget);
    expect(find.text('Finish Flutter project'), findsNothing);
    await tester.tap(find.text('All (2)'));
    await tester.pumpAndSettle();

    // Edit a task.
    await tester.tap(find.text('Finish Flutter project'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Task'), findsOneWidget);
    await tester.enterText(field('Title'), 'Submit Flutter project');
    await tester.tap(find.text('High'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pumpAndSettle();
    expect(find.text('Submit Flutter project'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);

    // Delete a task from the editor, then undo.
    await tester.tap(find.text('Buy groceries'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Buy groceries'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Buy groceries'), findsOneWidget);

    // The profile page shows the user and their stats.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Jane Doe'), findsOneWidget);
    expect(find.text('jane@example.com'), findsOneWidget);
    expect(find.text('JD'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);

    // Sign out returns to the sign in screen.
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);

    // Signing back in restores the saved tasks.
    await tester.enterText(field('Email'), 'jane@example.com');
    await tester.enterText(field('Password'), 'secret1');
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Submit Flutter project'), findsOneWidget);
    expect(find.text('Buy groceries'), findsOneWidget);
  });

  testWidgets('swipe to delete removes a task', (tester) async {
    await pumpApp(tester);
    await signUp(tester);
    await addTask(tester, 'Swipe me');

    await tester.drag(find.text('Swipe me'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Swipe me'), findsNothing);
    expect(find.text('Deleted "Swipe me"'), findsOneWidget);
  });
}
