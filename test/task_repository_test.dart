import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/models/task_item.dart';
import 'package:taskflow/features/tasks/providers/task_provider.dart';

void main() {
  test(
    'Firestore repository performs CRUD only in the authenticated UID path',
    () async {
      final firestore = FakeFirebaseFirestore();
      final repository = FirestoreTaskRepository(
        userId: 'owner-uid',
        firestore: firestore,
      );
      final dueDate = DateTime(2026, 12, 20, 17);

      expect(await repository.watchTasks().first, isEmpty);

      await repository.createTask(
        title: 'Release checklist',
        description: 'Verify the task release',
        dueDate: dueDate,
        priority: TaskPriority.medium,
      );
      var tasks = await repository.watchTasks().first;
      expect(tasks, hasLength(1));
      var task = tasks.single;
      expect(task.title, 'Release checklist');
      expect(task.description, 'Verify the task release');
      expect(task.dueDate, dueDate);
      expect(task.priority, TaskPriority.medium);
      expect(task.isCompleted, isFalse);
      expect(task.createdAt, isA<DateTime>());

      final ownerDocuments = await firestore
          .collection('users/owner-uid/tasks')
          .get();
      final otherUserDocuments = await firestore
          .collection('users/other-uid/tasks')
          .get();
      expect(ownerDocuments.docs, hasLength(1));
      expect(otherUserDocuments.docs, isEmpty);
      expect(ownerDocuments.docs.single.data().keys.toSet(), {
        'title',
        'description',
        'dueDate',
        'priority',
        'completed',
        'createdAt',
      });

      await repository.updateTask(
        task.copyWith(
          title: 'Release checklist updated',
          description: 'Updated details',
          priority: TaskPriority.high,
          dueDate: DateTime(2026, 12, 22, 9),
        ),
      );
      task = (await repository.watchTasks().first).single;
      expect(task.title, 'Release checklist updated');
      expect(task.description, 'Updated details');
      expect(task.priority, TaskPriority.high);
      expect(task.dueDate, DateTime(2026, 12, 22, 9));

      await repository.deleteTask(task.id);
      expect(await repository.watchTasks().first, isEmpty);
    },
  );

  test(
    'completion, priority and due-date writes update live task snapshots',
    () async {
      final firestore = FakeFirebaseFirestore();
      final provider = TaskProvider(firestore: firestore)
        ..setUserId('live-uid');
      addTearDown(provider.dispose);

      await provider.createTask(
        title: 'Live task',
        description: '',
        dueDate: DateTime(2026, 12, 16),
        priority: TaskPriority.low,
      );
      await _waitForTasks(provider, 1);
      final taskId = provider.tasks.single.id;

      final receivedCounts = <int>[];
      void recordSnapshot() {
        receivedCounts.add(provider.tasks.length);
      }

      provider.addListener(recordSnapshot);
      addTearDown(() => provider.removeListener(recordSnapshot));

      await provider.setCompleted(taskId, true);
      await _waitFor(() => provider.tasks.single.isCompleted);
      await provider.setPriority(taskId, TaskPriority.high);
      await _waitFor(() => provider.tasks.single.priority == TaskPriority.high);
      final changedDueDate = DateTime(2026, 12, 25, 15, 30);
      await provider.setDueDate(taskId, changedDueDate);
      await _waitFor(() => provider.tasks.single.dueDate == changedDueDate);

      expect(provider.tasks.single.isCompleted, isTrue);
      expect(provider.tasks.single.priority, TaskPriority.high);
      expect(provider.tasks.single.dueDate, changedDueDate);
      expect(receivedCounts, isNotEmpty);
    },
  );
}

Future<void> _waitForTasks(TaskProvider provider, int count) =>
    _waitFor(() => provider.tasks.length == count);

Future<void> _waitFor(bool Function() condition) async {
  for (var attempt = 0; attempt < 20; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Timed out waiting for Firestore task snapshot update.');
}
