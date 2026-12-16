import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/task_repository.dart';
import '../models/task_item.dart';

typedef TaskRepositoryFactory = TaskRepository Function(String userId);

class TaskProvider extends ChangeNotifier {
  TaskProvider({
    TaskRepositoryFactory? repositoryFactory,
    FirebaseFirestore? firestore,
  }) : _repositoryFactory =
           repositoryFactory ??
           ((userId) =>
               FirestoreTaskRepository(userId: userId, firestore: firestore));

  final TaskRepositoryFactory _repositoryFactory;
  StreamSubscription<List<TaskItem>>? _subscription;
  TaskRepository? _repository;
  String? _userId;
  List<TaskItem> _tasks = const [];
  Object? _loadError;
  bool _isLoading = false;
  int _pendingWrites = 0;
  final Map<(int, String, String), int> _pendingTaskWrites = {};
  int _userGeneration = 0;
  int _subscriptionGeneration = 0;

  List<TaskItem> get tasks => List.unmodifiable(_tasks);
  bool get isLoading => _isLoading;
  bool get isMutating => _pendingWrites > 0;
  bool isTaskMutating(String taskId) {
    final userId = _userId;
    return userId != null &&
        (_pendingTaskWrites[(_userGeneration, userId, taskId)] ?? 0) > 0;
  }

  Object? get loadError => _loadError;

  String? get loadErrorMessage {
    final error = _loadError;
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' =>
          'You do not have permission to access these tasks.',
        'unavailable' || 'deadline-exceeded' =>
          'Firestore is unavailable. Check your connection and try again.',
        'failed-precondition' =>
          'Firestore needs additional configuration before loading tasks.',
        _ => 'Tasks could not be loaded. Please try again.',
      };
    }
    return error == null
        ? null
        : 'Tasks could not be loaded. Please try again.';
  }

  TaskItem? findById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  void setUserId(String? userId) {
    final normalizedUserId = userId?.trim();
    final nextUserId = normalizedUserId == null || normalizedUserId.isEmpty
        ? null
        : normalizedUserId;
    if (_userId == nextUserId) return;

    _userGeneration++;
    _userId = nextUserId;
    _repository = nextUserId == null ? null : _repositoryFactory(nextUserId);
    _tasks = const [];
    _pendingTaskWrites.clear();
    _loadError = null;
    _isLoading = nextUserId != null;
    _listenToTasks();
    notifyListeners();
  }

  void retryLoading() {
    if (_userId == null) return;
    _loadError = null;
    _isLoading = true;
    _listenToTasks();
    notifyListeners();
  }

  void _listenToTasks() {
    final generation = ++_subscriptionGeneration;
    final previousSubscription = _subscription;
    _subscription = null;
    if (previousSubscription != null) {
      unawaited(previousSubscription.cancel());
    }

    final repository = _repository;
    if (repository == null) {
      _isLoading = false;
      return;
    }

    _subscription = repository.watchTasks().listen(
      (tasks) {
        if (generation != _subscriptionGeneration) return;
        _tasks = tasks;
        _isLoading = false;
        _loadError = null;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) {
        if (generation != _subscriptionGeneration) return;
        _tasks = const [];
        _isLoading = false;
        _loadError = error;
        notifyListeners();
      },
    );
  }

  Future<void> createTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required TaskPriority priority,
  }) => _mutate(
    (repository) => repository.createTask(
      title: title,
      description: description,
      dueDate: dueDate,
      priority: priority,
    ),
  );

  Future<void> updateTask(TaskItem task) =>
      _mutate((repository) => repository.updateTask(task), taskId: task.id);

  Future<void> setCompleted(String taskId, bool completed) => _mutate(
    (repository) => repository.setCompleted(taskId, completed),
    taskId: taskId,
  );

  Future<void> setPriority(String taskId, TaskPriority priority) => _mutate(
    (repository) => repository.setPriority(taskId, priority),
    taskId: taskId,
  );

  Future<void> setDueDate(String taskId, DateTime dueDate) => _mutate(
    (repository) => repository.setDueDate(taskId, dueDate),
    taskId: taskId,
  );

  Future<void> deleteTask(String taskId) =>
      _mutate((repository) => repository.deleteTask(taskId), taskId: taskId);

  Future<void> _mutate(
    Future<void> Function(TaskRepository) operation, {
    String? taskId,
  }) async {
    final repository = _repository;
    if (repository == null || _userId == null) {
      throw StateError('Sign in before changing tasks.');
    }

    final userId = _userId!;
    final userGeneration = _userGeneration;
    final taskWriteKey = taskId == null
        ? null
        : (userGeneration, userId, taskId);
    _pendingWrites++;
    if (taskWriteKey != null) {
      _pendingTaskWrites.update(
        taskWriteKey,
        (pendingCount) => pendingCount + 1,
        ifAbsent: () => 1,
      );
    }
    notifyListeners();
    try {
      await operation(repository);
    } finally {
      _pendingWrites--;
      if (taskWriteKey != null) {
        final pendingCount = _pendingTaskWrites[taskWriteKey] ?? 0;
        if (pendingCount <= 1) {
          _pendingTaskWrites.remove(taskWriteKey);
        } else {
          _pendingTaskWrites[taskWriteKey] = pendingCount - 1;
        }
      }
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscriptionGeneration++;
    final subscription = _subscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }
}
