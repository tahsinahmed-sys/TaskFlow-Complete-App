import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/task_item.dart';

abstract interface class TaskRepository {
  Stream<List<TaskItem>> watchTasks();

  Future<void> createTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required TaskPriority priority,
  });

  Future<void> updateTask(TaskItem task);

  Future<void> setCompleted(String taskId, bool completed);

  Future<void> setPriority(String taskId, TaskPriority priority);

  Future<void> setDueDate(String taskId, DateTime dueDate);

  Future<void> deleteTask(String taskId);
}

class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository({
    required String userId,
    FirebaseFirestore? firestore,
  }) : _userId = _validateUserId(userId),
       _firestore = firestore ?? FirebaseFirestore.instance;

  final String _userId;
  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _firestore.collection('users').doc(_userId).collection('tasks');

  @override
  Stream<List<TaskItem>> watchTasks() => _tasks
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map(TaskItem.fromFirestore).toList(growable: false),
      );

  @override
  Future<void> createTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required TaskPriority priority,
  }) {
    final task = TaskItem(
      id: '',
      title: title,
      description: description,
      dueDate: dueDate,
      priority: priority,
      isCompleted: false,
      createdAt: DateTime.now(),
    );
    return _tasks.add(task.toCreateData());
  }

  @override
  Future<void> updateTask(TaskItem task) =>
      _tasks.doc(_validateTaskId(task.id)).update(task.toUpdateData());

  @override
  Future<void> setCompleted(String taskId, bool completed) =>
      _tasks.doc(_validateTaskId(taskId)).update({'completed': completed});

  @override
  Future<void> setPriority(String taskId, TaskPriority priority) =>
      _tasks.doc(_validateTaskId(taskId)).update({'priority': priority.name});

  @override
  Future<void> setDueDate(String taskId, DateTime dueDate) => _tasks
      .doc(_validateTaskId(taskId))
      .update({'dueDate': Timestamp.fromDate(dueDate)});

  @override
  Future<void> deleteTask(String taskId) =>
      _tasks.doc(_validateTaskId(taskId)).delete();
}

String _validateUserId(String userId) {
  if (userId.trim().isEmpty || userId.contains('/')) {
    throw ArgumentError.value(userId, 'userId', 'Must be a valid UID.');
  }
  return userId;
}

String _validateTaskId(String taskId) {
  if (taskId.trim().isEmpty || taskId.contains('/')) {
    throw ArgumentError.value(taskId, 'taskId', 'Must be a valid document ID.');
  }
  return taskId;
}
