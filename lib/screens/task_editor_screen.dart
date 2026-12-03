import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../theme.dart';
import '../widgets/form_widgets.dart';

/// What the editor hands back to the screen that opened it.
sealed class TaskEditorResult {
  const TaskEditorResult();
}

class TaskSaved extends TaskEditorResult {
  const TaskSaved(this.task);

  final Task task;
}

class TaskDeleted extends TaskEditorResult {
  const TaskDeleted();
}

/// Page 2: create a new task, or view and edit an existing one.
///
/// Pops with a [TaskEditorResult]; pops with null if the user backs out.
class TaskEditorScreen extends StatefulWidget {
  const TaskEditorScreen({super.key, this.task});

  /// The task to edit, or null to create a new one.
  final Task? task;

  @override
  State<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends State<TaskEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(text: widget.task?.title);
  late final _notesController = TextEditingController(text: widget.task?.notes);
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.medium;
  late DateTime? _dueDate = widget.task?.dueDate;
  late bool _isDone = widget.task?.isDone ?? false;

  bool get _isEditing => widget.task != null;

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = _dueDate;
    // Allow keeping an existing due date that is already in the past.
    final firstDate = current != null && current.isBefore(today)
        ? current
        : today;

    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today,
      firstDate: firstDate,
      lastDate: DateTime(today.year + 5),
      helpText: 'Select due date',
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();
    final existing = widget.task;
    final task = existing == null
        ? Task.create(
            title: title,
            notes: notes,
            priority: _priority,
            dueDate: _dueDate,
          )
        : existing.copyWith(
            title: title,
            notes: notes,
            priority: _priority,
            dueDate: _dueDate,
            clearDueDate: _dueDate == null,
            isDone: _isDone,
          );
    Navigator.of(context).pop(TaskSaved(task));
  }

  Future<void> _delete() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete task?',
      message: '"${widget.task!.title}" will be removed from your list.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed && mounted) Navigator.of(context).pop(const TaskDeleted());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dueDate = _dueDate;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'New Task'),
        actions: [
          if (_isEditing)
            IconButton(
              tooltip: 'Delete task',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleController,
                autofocus: !_isEditing,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Please enter a title'
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'What do you need to do?',
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                minLines: 3,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              const _SectionLabel('Priority'),
              SegmentedButton<TaskPriority>(
                segments: [
                  for (final priority in TaskPriority.values)
                    ButtonSegment(
                      value: priority,
                      label: Text(priority.label),
                      icon: Icon(
                        Icons.flag_rounded,
                        color: AppTheme.priorityColor(
                          priority,
                          theme.brightness,
                        ),
                      ),
                    ),
                ],
                selected: {_priority},
                onSelectionChanged: (selection) =>
                    setState(() => _priority = selection.first),
              ),
              const SizedBox(height: 24),
              const _SectionLabel('Due date'),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: Text(
                    dueDate == null
                        ? 'No due date'
                        : MaterialLocalizations.of(context)
                              .formatFullDate(dueDate),
                  ),
                  subtitle: Text(
                    dueDate == null ? 'Tap to choose' : 'Tap to change',
                  ),
                  trailing: dueDate == null
                      ? null
                      : IconButton(
                          tooltip: 'Remove due date',
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _dueDate = null),
                        ),
                  onTap: _pickDueDate,
                ),
              ),
              if (_isEditing) ...[
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: SwitchListTile(
                    title: const Text('Completed'),
                    secondary: const Icon(Icons.task_alt),
                    value: _isDone,
                    onChanged: (value) => setState(() => _isDone = value),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: Text(_isEditing ? 'Save Changes' : 'Create Task'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}
