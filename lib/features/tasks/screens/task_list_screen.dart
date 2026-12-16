import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/taskflow_theme.dart';
import '../../../shared/widgets/taskflow_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../notifications/providers/notification_provider.dart';
import '../models/task_item.dart';
import '../providers/task_provider.dart';
import 'task_details_screen.dart';
import 'task_form_screen.dart';

enum _TaskFilter { all, pending, completed }

class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _TaskFilter _filter = _TaskFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    try {
      await context.read<AuthStateProvider>().signOut();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final tasks = taskProvider.tasks.where((task) {
      final matchesFilter = switch (_filter) {
        _TaskFilter.all => true,
        _TaskFilter.pending => !task.isCompleted,
        _TaskFilter.completed => task.isCompleted,
      };
      final needle = _query.trim().toLowerCase();
      final matchesQuery =
          needle.isEmpty ||
          task.title.toLowerCase().contains(needle) ||
          task.description.toLowerCase().contains(needle);
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          IconButton(
            tooltip: 'Notification settings',
            icon: const Icon(Icons.notifications_none),
            onPressed: _showNotificationStatus,
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: SizedBox(
                height: constraints.maxHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TaskFlowSpacing.pageHorizontal,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search, size: 21),
                          hintText: 'Search tasks...',
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          children: [
                            for (final filter in _TaskFilter.values)
                              _FilterChip(
                                label: switch (filter) {
                                  _TaskFilter.all => 'All',
                                  _TaskFilter.pending => 'Pending',
                                  _TaskFilter.completed => 'Completed',
                                },
                                selected: _filter == filter,
                                onTap: () => setState(() => _filter = filter),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: taskProvider.isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : taskProvider.loadErrorMessage != null
                            ? _TaskLoadError(
                                message: taskProvider.loadErrorMessage!,
                                onRetry: taskProvider.retryLoading,
                              )
                            : tasks.isEmpty
                            ? Center(
                                child: Text(
                                  _query.isNotEmpty
                                      ? 'No tasks match your search.'
                                      : _filter == _TaskFilter.all
                                      ? 'No tasks yet.'
                                      : 'No ${_filter.name} tasks.',
                                  style: const TextStyle(
                                    color: TaskFlowColors.secondaryText,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.only(
                                  bottom: 88,
                                  top: 2,
                                ),
                                itemCount: tasks.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (context, index) => _TaskCard(
                                  task: tasks[index],
                                  isBusy: taskProvider.isTaskMutating(
                                    tasks[index].id,
                                  ),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => TaskDetailsScreen(
                                        taskId: tasks[index].id,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const TaskFormScreen())),
        backgroundColor: TaskFlowColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('New Task'),
      ),
    );
  }

  Future<void> _showNotificationStatus() async {
    final notifications = context.read<NotificationProvider>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Notifications'),
          content: Text(notifications.statusMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            if (notifications.canRequestPermission)
              TextButton(
                onPressed: notifications.isRequestingPermission
                    ? null
                    : () async {
                        await notifications.requestPermission();
                        if (dialogContext.mounted) setDialogState(() {});
                      },
                child: notifications.isRequestingPermission
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        notifications.isPermissionDenied
                            ? 'Check Permission'
                            : 'Enable Notifications',
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(TaskFlowSpacing.filterRadius),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? TaskFlowColors.primary : TaskFlowColors.surface,
        border: Border.all(
          color: selected ? TaskFlowColors.primary : TaskFlowColors.border,
        ),
        borderRadius: BorderRadius.circular(TaskFlowSpacing.filterRadius),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : TaskFlowColors.text,
          fontSize: TaskFlowTypography.smallLabel,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    ),
  );
}

class _TaskLoadError extends StatelessWidget {
  const _TaskLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: TaskFlowColors.secondaryText),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onTap,
    this.isBusy = false,
  });

  final TaskItem task;
  final VoidCallback onTap;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => Material(
    color: TaskFlowColors.surface,
    elevation: TaskFlowSpacing.cardElevation,
    shadowColor: TaskFlowColors.cardShadow,
    borderRadius: BorderRadius.circular(TaskFlowSpacing.cardRadius),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TaskFlowSpacing.cardRadius),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 9, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              height: 29,
              child: isBusy
                  ? const Center(
                      child: SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : Checkbox(
                      value: task.isCompleted,
                      visualDensity: VisualDensity.compact,
                      onChanged: (_) => runTaskMutation(
                        context,
                        () => context.read<TaskProvider>().setCompleted(
                          task.id,
                          !task.isCompleted,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          style: TextStyle(
                            color: task.isCompleted
                                ? TaskFlowColors.secondaryText
                                : TaskFlowColors.text,
                            fontSize: TaskFlowTypography.cardTitle,
                            fontWeight: FontWeight.w500,
                            decoration: task.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PriorityBadge(task.priority),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: TaskFlowColors.secondaryText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          formatTaskDate(task.dueDate, includeTime: true),
                          style: const TextStyle(
                            color: TaskFlowColors.secondaryText,
                            fontSize: TaskFlowTypography.smallLabel,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
