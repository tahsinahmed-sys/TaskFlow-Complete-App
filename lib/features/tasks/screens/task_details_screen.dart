import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/taskflow_theme.dart';
import '../../../shared/widgets/taskflow_widgets.dart';
import '../providers/task_provider.dart';
import 'task_form_screen.dart';

class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({required this.taskId, super.key});

  final String taskId;

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  bool _isDeleting = false;

  Future<void> _confirmDelete(BuildContext context) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: const Text('This task will be removed from your list.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: TaskFlowColors.high),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (delete != true || !context.mounted || _isDeleting) return;

    setState(() => _isDeleting = true);
    try {
      await context.read<TaskProvider>().deleteTask(widget.taskId);
      if (context.mounted) Navigator.of(context).pop();
    } catch (error) {
      if (context.mounted) showTaskMutationError(context, error);
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<TaskProvider>(
    builder: (context, provider, _) {
      final task = provider.findById(widget.taskId);
      return Scaffold(
        appBar: AppBar(
          title: const Text('Task Details'),
          actions: [
            if (_isDeleting)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox.square(
                  dimension: 19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            if (task != null)
              IconButton(
                tooltip: 'Edit task',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _isDeleting || provider.isTaskMutating(task.id)
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TaskFormScreen(task: task),
                        ),
                      ),
              ),
            if (task != null)
              IconButton(
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline),
                onPressed: _isDeleting || provider.isTaskMutating(task.id)
                    ? null
                    : () => _confirmDelete(context),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: task == null
            ? _buildUnavailableState(provider)
            : SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TaskFlowSpacing.pageHorizontal,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.only(
                                top: 18,
                                bottom: 16,
                              ),
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    StatusBadge(isCompleted: task.isCompleted),
                                    PriorityBadge(task.priority),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  task.title,
                                  style: const TextStyle(
                                    color: TaskFlowColors.text,
                                    fontSize:
                                        TaskFlowTypography.taskDetailsTitle,
                                    height: 1.25,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (task.description.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  Text(
                                    task.description,
                                    style: const TextStyle(
                                      color: TaskFlowColors.text,
                                      fontSize:
                                          TaskFlowTypography.taskDetailsBody,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 22),
                                _DateRow(
                                  label:
                                      'Due: ${formatTaskDate(task.dueDate, includeTime: true)}',
                                ),
                                const SizedBox(height: 13),
                                _DateRow(
                                  label:
                                      'Created: ${formatTaskDate(task.createdAt)}',
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: PrimaryButton(
                              label: _isDeleting
                                  ? 'Deleting Task...'
                                  : task.isCompleted
                                  ? 'Mark as Pending'
                                  : 'Mark as Completed',
                              onPressed:
                                  _isDeleting ||
                                      provider.isTaskMutating(task.id)
                                  ? null
                                  : () => runTaskMutation(
                                      context,
                                      () => provider.setCompleted(
                                        task.id,
                                        !task.isCompleted,
                                      ),
                                    ),
                              isBusy:
                                  _isDeleting ||
                                  provider.isTaskMutating(task.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      );
    },
  );

  Widget _buildUnavailableState(TaskProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final errorMessage = provider.loadErrorMessage;
    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TaskFlowSpacing.pageHorizontal,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: TaskFlowColors.secondaryText),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: provider.retryLoading,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('This task is no longer available.'),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Back to tasks'),
          ),
        ],
      ),
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(
        Icons.calendar_today_outlined,
        size: 17,
        color: TaskFlowColors.secondaryText,
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          label,
          style: const TextStyle(
            color: TaskFlowColors.text,
            fontSize: TaskFlowTypography.taskDetailsMeta,
          ),
        ),
      ),
    ],
  );
}
