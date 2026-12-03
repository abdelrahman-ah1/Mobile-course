import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/data/app_database.dart';
import 'package:taskflow/services/auth_service.dart';

import '../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    db = await openTestDatabase();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  tearDown(() => db.close());

  test('sign up creates an account and signs the user in', () async {
    final auth = AuthService(db, prefs);

    await auth.signUp(
      name: '  Jane Doe ',
      email: 'Jane@Example.com',
      password: 'secret1',
    );

    expect(auth.isSignedIn, isTrue);
    expect(auth.currentUser!.name, 'Jane Doe');
    expect(auth.currentUser!.email, 'jane@example.com');
    expect(auth.currentUser!.initials, 'JD');
    expect(await db.findUserById(auth.currentUser!.id), isNotNull);
  });

  test('passwords are not stored in plain text', () async {
    await AuthService(
      db,
      prefs,
    ).signUp(name: 'Jane', email: 'jane@example.com', password: 'secret1');

    final account = await db.findAccountByEmail('jane@example.com');
    expect(account!.passwordHash, isNot(contains('secret1')));
    expect(account.salt, isNotEmpty);
  });

  test('cannot sign up twice with the same email', () async {
    final auth = AuthService(db, prefs);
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
      final auth = AuthService(db, prefs);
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
    final auth = AuthService(db, prefs);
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
    await AuthService(
      db,
      prefs,
    ).signUp(name: 'Jane', email: 'jane@example.com', password: 'secret1');

    final restarted = AuthService(db, prefs);
    await restarted.restoreSession();
    expect(restarted.currentUser?.email, 'jane@example.com');

    await restarted.signOut();
    final afterSignOut = AuthService(db, prefs);
    await afterSignOut.restoreSession();
    expect(afterSignOut.isSignedIn, isFalse);
  });

  test('notifies listeners when the auth state changes', () async {
    final auth = AuthService(db, prefs);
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
