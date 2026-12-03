import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/app_database.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = await AppDatabase.open();
  final prefs = await SharedPreferences.getInstance();
  final auth = AuthService(database, prefs);
  await auth.restoreSession();

  runApp(TaskFlowApp(auth: auth, database: database));
}
