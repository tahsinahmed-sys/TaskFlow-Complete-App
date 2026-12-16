import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/taskflow_theme.dart';
import '../../features/tasks/models/task_item.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isBusy = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 46,
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: isBusy
          ? const SizedBox.square(
              dimension: 17,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : icon == null
          ? const SizedBox.shrink()
          : Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: TaskFlowColors.primary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TaskFlowSpacing.fieldRadius),
        ),
      ),
    ),
  );
}

class PriorityBadge extends StatelessWidget {
  const PriorityBadge(this.priority, {super.key});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (priority) {
      TaskPriority.low => (
        TaskFlowColors.lowBackground,
        TaskFlowColors.lowText,
      ),
      TaskPriority.medium => (
        TaskFlowColors.mediumBackground,
        TaskFlowColors.mediumText,
      ),
      TaskPriority.high => (TaskFlowColors.high, Colors.white),
    };
    return _Badge(
      label: priority.name[0].toUpperCase() + priority.name.substring(1),
      background: background,
      foreground: foreground,
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({required this.isCompleted, super.key});

  final bool isCompleted;

  @override
  Widget build(BuildContext context) => _Badge(
    label: isCompleted ? 'Completed' : 'Pending',
    background: isCompleted
        ? TaskFlowColors.completedBackground
        : TaskFlowColors.pendingBackground,
    foreground: isCompleted
        ? TaskFlowColors.completedText
        : TaskFlowColors.pendingText,
    icon: isCompleted ? Icons.check_circle_outline : Icons.schedule,
  );
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.background,
    required this.foreground,
    this.icon,
  });

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(TaskFlowSpacing.badgeRadius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: foreground),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            color: foreground,
            fontSize: TaskFlowTypography.badgeLabel,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

String formatTaskDate(DateTime date, {bool includeTime = false}) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final dateText = '${months[date.month - 1]} ${date.day}, ${date.year}';
  if (!includeTime) return dateText;
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final period = date.hour >= 12 ? 'PM' : 'AM';
  return '$dateText, $hour:$minute $period';
}

void showTaskMutationError(BuildContext context, Object error) {
  final message = error is FirebaseException
      ? switch (error.code) {
          'unauthenticated' => 'Sign in again before changing this task.',
          'permission-denied' =>
            'You do not have permission to change this task.',
          'not-found' => 'This task no longer exists.',
          'unavailable' || 'deadline-exceeded' =>
            'Firestore is unavailable. Check your connection and try again.',
          'failed-precondition' =>
            'Firestore needs additional setup before this task can be changed.',
          'invalid-argument' => 'Check the task details and try again.',
          _ => 'The task could not be saved. Please try again.',
        }
      : 'The task could not be saved. Please try again.';
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> runTaskMutation(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    if (context.mounted) showTaskMutationError(context, error);
  }
}
