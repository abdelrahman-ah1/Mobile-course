import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/task_store.dart';
import 'profile_screen.dart';
import 'tasks_screen.dart';

/// The signed-in part of the app: a bottom navigation bar that switches
/// between the Tasks and Profile pages.
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.auth,
    required this.user,
    required this.database,
  });

  final AuthService auth;
  final AppUser user;
  final AppDatabase database;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final TaskStore _store;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _store = TaskStore(widget.database, widget.user.id);
    _store.load();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Each page gets its own ScaffoldMessenger so its snack bars appear
      // inside that page and push its floating action button up.
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ScaffoldMessenger(
            child: TasksScreen(store: _store, user: widget.user),
          ),
          ScaffoldMessenger(
            child: ProfileScreen(
              store: _store,
              user: widget.user,
              auth: widget.auth,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist_rounded),
            selectedIcon: Icon(Icons.checklist_rounded),
            label: 'Tasks',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
