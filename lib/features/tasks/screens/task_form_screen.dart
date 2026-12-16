import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/taskflow_theme.dart';
import '../../../shared/widgets/taskflow_widgets.dart';
import '../models/task_item.dart';
import '../providers/task_provider.dart';

class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({this.task, super.key});

  final TaskItem? task;

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late DateTime _dueDate;
  late TaskPriority _priority;
  bool _saving = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    _dueDate = task?.dueDate ?? _defaultDueDate();
    _priority = task?.priority ?? TaskPriority.medium;
  }

  DateTime _defaultDueDate() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 17);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _selectDueDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueDate),
    );
    if (!mounted) return;
    setState(() {
      _dueDate = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _dueDate.hour,
        time?.minute ?? _dueDate.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<TaskProvider>();
    setState(() => _saving = true);
    try {
      if (_isEditing) {
        await provider.updateTask(
          widget.task!.copyWith(
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            dueDate: _dueDate,
            priority: _priority,
          ),
        );
      } else {
        await provider.createTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          dueDate: _dueDate,
          priority: _priority,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) showTaskMutationError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_isEditing ? 'Edit Task' : 'Add New Task')),
    body: SafeArea(
      top: false,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.fromLTRB(
            TaskFlowSpacing.pageHorizontal,
            16,
            TaskFlowSpacing.pageHorizontal,
            24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _FieldLabel('Task Title'),
              TextFormField(
                controller: _titleController,
                enabled: !_saving,
                maxLength: 500,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'Enter task title',
                  counterText: '',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Task title is required'
                    : null,
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Description'),
              TextFormField(
                controller: _descriptionController,
                enabled: !_saving,
                minLines: 3,
                maxLines: 4,
                maxLength: 10000,
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  hintText: 'Description',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Due Date'),
              Semantics(
                button: true,
                label: 'Due date ${formatTaskDate(_dueDate)}',
                child: InkWell(
                  onTap: _saving ? null : _selectDueDate,
                  borderRadius: BorderRadius.circular(
                    TaskFlowSpacing.fieldRadius,
                  ),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      suffixIcon: Icon(Icons.calendar_month_outlined),
                    ),
                    child: Text(formatTaskDate(_dueDate)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const _FieldLabel('Priority'),
              _PrioritySelector(
                selected: _priority,
                onSelected: _saving
                    ? null
                    : (value) => setState(() => _priority = value),
              ),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TaskFlowSpacing.pageHorizontal,
              8,
              TaskFlowSpacing.pageHorizontal,
              12,
            ),
            child: PrimaryButton(
              label: _isEditing ? 'Update Task' : 'Save Task',
              onPressed: _saving ? null : _save,
              isBusy: _saving,
            ),
          ),
        ),
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      label,
      style: const TextStyle(
        color: TaskFlowColors.text,
        fontSize: TaskFlowTypography.formLabel,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}

class _PrioritySelector extends StatelessWidget {
  const _PrioritySelector({required this.selected, required this.onSelected});

  final TaskPriority selected;
  final ValueChanged<TaskPriority>? onSelected;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(TaskFlowSpacing.fieldRadius),
    child: Row(
      children: [
        for (final priority in TaskPriority.values)
          Expanded(
            child: InkWell(
              onTap: onSelected == null ? null : () => onSelected!(priority),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected == priority
                      ? _priorityColor(priority)
                      : TaskFlowColors.surface,
                  border: Border.all(color: TaskFlowColors.border, width: .8),
                ),
                child: Text(
                  priority.name[0].toUpperCase() + priority.name.substring(1),
                  style: TextStyle(
                    color: selected == priority
                        ? (priority == TaskPriority.high
                              ? Colors.white
                              : _priorityTextColor(priority))
                        : TaskFlowColors.text,
                    fontSize: TaskFlowTypography.formLabel,
                    fontWeight: selected == priority
                        ? FontWeight.w600
                        : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Color _priorityColor(TaskPriority priority) => switch (priority) {
    TaskPriority.low => TaskFlowColors.lowBackground,
    TaskPriority.medium => TaskFlowColors.mediumBackground,
    TaskPriority.high => TaskFlowColors.high,
  };

  Color _priorityTextColor(TaskPriority priority) => switch (priority) {
    TaskPriority.low => TaskFlowColors.lowText,
    TaskPriority.medium => TaskFlowColors.mediumText,
    TaskPriority.high => Colors.white,
  };
}
