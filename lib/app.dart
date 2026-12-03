import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/home_shell.dart';
import 'screens/sign_in_screen.dart';
import 'services/auth_service.dart';
import 'theme.dart';

class TaskFlowApp extends StatefulWidget {
  const TaskFlowApp({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final AuthService _auth = AuthService(widget.prefs);

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskFlow',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: AuthGate(auth: _auth, prefs: widget.prefs),
    );
  }
}

/// Shows the sign in screen when signed out and the home screen when signed
/// in, switching automatically whenever the auth state changes.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, required this.prefs});

  final AuthService auth;
  final SharedPreferences prefs;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (context, _) {
        final user = auth.currentUser;
        if (user == null) return SignInScreen(auth: auth);
        return HomeShell(
          // A new key per user gives each account a fresh task store.
          key: ValueKey(user.email),
          auth: auth,
          user: user,
          prefs: prefs,
        );
      },
    );
  }
}
