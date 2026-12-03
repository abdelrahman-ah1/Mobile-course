import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/services/auth_service.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('sign up creates an account and signs the user in', () async {
    final auth = AuthService(prefs);

    await auth.signUp(
      name: '  Jane Doe ',
      email: 'Jane@Example.com',
      password: 'secret1',
    );

    expect(auth.isSignedIn, isTrue);
    expect(auth.currentUser!.name, 'Jane Doe');
    expect(auth.currentUser!.email, 'jane@example.com');
    expect(auth.currentUser!.initials, 'JD');
  });

  test('passwords are not stored in plain text', () async {
    await AuthService(prefs)
        .signUp(name: 'Jane', email: 'jane@example.com', password: 'secret1');

    final stored = prefs.getString('auth.accounts')!;
    expect(stored, isNot(contains('secret1')));
  });

  test('cannot sign up twice with the same email', () async {
    final auth = AuthService(prefs);
    await auth.signUp(
      name: 'Jane',
      email: 'jane@example.com',
      password: 'secret1',
    );

    expect(
      () => auth.signUp(
        name: 'Other',
        email: ' JANE@example.com',
        password: 'secret2',
      ),
      throwsA(isA<AuthException>()),
    );
  });

  test(
    'sign in succeeds with the right password, case-insensitive email',
    () async {
      final auth = AuthService(prefs);
      await auth.signUp(
        name: 'Jane',
        email: 'jane@example.com',
        password: 'secret1',
      );
      await auth.signOut();
      expect(auth.isSignedIn, isFalse);

      await auth.signIn(email: 'JANE@example.com ', password: 'secret1');

      expect(auth.currentUser!.email, 'jane@example.com');
    },
  );

  test('sign in fails with a wrong password or unknown email', () async {
    final auth = AuthService(prefs);
    await auth.signUp(
      name: 'Jane',
      email: 'jane@example.com',
      password: 'secret1',
    );
    await auth.signOut();

    await expectLater(
      auth.signIn(email: 'jane@example.com', password: 'wrong'),
      throwsA(isA<AuthException>()),
    );
    await expectLater(
      auth.signIn(email: 'nobody@example.com', password: 'secret1'),
      throwsA(isA<AuthException>()),
    );
    expect(auth.isSignedIn, isFalse);
  });

  test('the session survives an app restart until sign out', () async {
    await AuthService(prefs)
        .signUp(name: 'Jane', email: 'jane@example.com', password: 'secret1');

    final restarted = AuthService(prefs);
    expect(restarted.currentUser?.email, 'jane@example.com');

    await restarted.signOut();
    expect(AuthService(prefs).isSignedIn, isFalse);
  });

  test('notifies listeners when the auth state changes', () async {
    final auth = AuthService(prefs);
    var notifications = 0;
    auth.addListener(() => notifications++);

    await auth.signUp(
      name: 'Jane',
      email: 'jane@example.com',
      password: 'secret1',
    );
    await auth.signOut();

    expect(notifications, 2);
  });
}
