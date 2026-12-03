import 'package:material_ui/material_ui.dart';

import 'data/app_database.dart';
import 'screens/home_shell.dart';
import 'screens/sign_in_screen.dart';
import 'services/auth_service.dart';
import 'theme.dart';

class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({super.key, required this.auth, required this.database});

  final AuthService auth;
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: AuthGate(auth: auth, database: database),
    );
  }
}

/// Shows the sign in screen when signed out and the home screen when signed
/// in, switching automatically whenever the auth state changes.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, required this.database});

  final AuthService auth;
  final AppDatabase database;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final user = auth.currentUser;
        if (user == null) return SignInScreen(auth: auth);
        return HomeShell(
          // A new key per user gives each account a fresh task store.
          key: ValueKey(user.id),
          auth: auth,
          user: user,
          database: database,
        );
      },
    );
  }
}
