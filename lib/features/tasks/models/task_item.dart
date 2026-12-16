import 'package:cloud_firestore/cloud_firestore.dart';

enum TaskPriority { low, medium, high }

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.priority,
    required this.isCompleted,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final TaskPriority priority;
  final bool isCompleted;
  final DateTime createdAt;

  factory TaskItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    if (data == null) {
      throw FormatException('Task document ${document.id} has no data.');
    }

    final title = data['title'];
    final description = data['description'];
    final priorityValue = data['priority'];
    final completed = data['completed'];
    if (title is! String ||
        description is! String ||
        priorityValue is! String ||
        completed is! bool) {
      throw FormatException('Task document ${document.id} has invalid fields.');
    }

    final priorities = TaskPriority.values.where(
      (value) => value.name == priorityValue,
    );
    if (priorities.isEmpty) {
      throw FormatException(
        'Task document ${document.id} has invalid priority.',
      );
    }

    return TaskItem(
      id: document.id,
      title: title,
      description: description,
      dueDate: _readDate(data['dueDate'], 'dueDate', document.id),
      priority: priorities.first,
      isCompleted: completed,
      createdAt: _readOptionalDate(data['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, Object?> toCreateData() => {
    'title': title,
    'description': description,
    'dueDate': Timestamp.fromDate(dueDate),
    'priority': priority.name,
    'completed': isCompleted,
    'createdAt': FieldValue.serverTimestamp(),
  };

  Map<String, Object?> toUpdateData() => {
    'title': title,
    'description': description,
    'dueDate': Timestamp.fromDate(dueDate),
    'priority': priority.name,
    'completed': isCompleted,
  };

  TaskItem copyWith({
    String? title,
    String? description,
    DateTime? dueDate,
    TaskPriority? priority,
    bool? isCompleted,
  }) => TaskItem(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    dueDate: dueDate ?? this.dueDate,
    priority: priority ?? this.priority,
    isCompleted: isCompleted ?? this.isCompleted,
    createdAt: createdAt,
  );
}

DateTime _readDate(Object? value, String field, String documentId) {
  final date = _readOptionalDate(value);
  if (date == null) {
    throw FormatException('Task document $documentId has invalid $field.');
  }
  return date;
}

DateTime? _readOptionalDate(Object? value) => switch (value) {
  Timestamp timestamp => timestamp.toDate(),
  DateTime date => date,
  _ => null,
};
