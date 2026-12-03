import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/task.dart';
import '../services/task_store.dart';
import '../widgets/task_tile.dart';
import 'task_editor_screen.dart';

/// Page 1: the list of the user's tasks, with a progress summary and filters.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.store, required this.user});

  final TaskStore store;
  final AppUser user;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskFilter _filter = TaskFilter.all;

  Future<void> _openEditor([Task? existing]) async {
    final result = await Navigator.of(context).push<TaskEditorResult>(
      MaterialPageRoute(builder: (_) => TaskEditorScreen(task: existing)),
    );
    if (!mounted || result == null) return;

    switch (result) {
      case TaskSaved(:final task):
        widget.store.save(task);
        _showSnackBar(existing == null ? 'Task added' : 'Task updated');
      case TaskDeleted():
        if (existing != null) _deleteWithUndo(existing);
    }
  }

  void _deleteWithUndo(Task task) {
    widget.store.delete(task.id);
    _showSnackBar(
      'Deleted "${task.title}"',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => widget.store.save(task),
      ),
    );
  }

  void _showSnackBar(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), action: action, persist: false),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Tasks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openEditor,
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
      body: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          if (widget.store.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          final tasks = widget.store.tasksFor(_filter);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                sliver: SliverList.list(
                  children: [
                    _SummaryCard(store: widget.store, user: widget.user),
                    const SizedBox(height: 16),
                    SegmentedButton<TaskFilter>(
                      showSelectedIcon: false,
                      segments: [
                        for (final filter in TaskFilter.values)
                          ButtonSegment(
                            value: filter,
                            label: Text(
                              '${filter.label} (${widget.store.countFor(filter)})',
                            ),
                          ),
                      ],
                      selected: {_filter},
                      onSelectionChanged: (selection) =>
                          setState(() => _filter = selection.first),
                    ),
                  ],
                ),
              ),
              if (tasks.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _EmptyState(filter: _filter),
                )
              else
                SliverPadding(
                  // Extra bottom space so the last task is not hidden behind
                  // the floating action button.
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  sliver: SliverList.separated(
                    itemCount: tasks.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final task = tasks[index];
                      return TaskTile(
                        task: task,
                        onTap: () => _openEditor(task),
                        onToggle: () => widget.store.toggleDone(task.id),
                        onDelete: () => _deleteWithUndo(task),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.store, required this.user});

  final TaskStore store;
  final AppUser user;

  String get _message {
    if (store.totalCount == 0) return 'No tasks yet. Add your first one!';
    if (store.activeCount == 0) return 'All caught up. Nice work!';
    final noun = store.activeCount == 1 ? 'task' : 'tasks';
    return 'You have ${store.activeCount} $noun left to do.';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final percent = (store.completionRate * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.tertiary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, ${user.firstName}!',
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _message,
            style: textTheme.bodyLarge?.copyWith(
              color: colorScheme.onPrimary.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: store.completionRate,
              minHeight: 8,
              color: colorScheme.onPrimary,
              backgroundColor: colorScheme.onPrimary.withValues(alpha: 0.25),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${store.completedCount} of ${store.totalCount} completed · $percent%',
            style: textTheme.labelLarge?.copyWith(color: colorScheme.onPrimary),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filter});

  final TaskFilter filter;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final (icon, title, subtitle) = switch (filter) {
      TaskFilter.all => (
        Icons.inbox_outlined,
        'Nothing here yet',
        'Tap "New Task" to add something to do.',
      ),
      TaskFilter.active => (
        Icons.celebration_outlined,
        'No active tasks',
        'Everything is done. Enjoy your free time!',
      ),
      TaskFilter.done => (
        Icons.hourglass_empty_rounded,
        'No completed tasks',
        'Tick a task off and it will show up here.',
      ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 96),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: colorScheme.outline),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
