import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/core/theme/taskflow_theme.dart';
import 'package:taskflow/features/auth/screens/sign_in_screen.dart';
import 'package:taskflow/features/tasks/providers/task_provider.dart';
import 'package:taskflow/features/tasks/screens/task_list_screen.dart';
import 'package:taskflow/features/tasks/models/task_item.dart';

void main() {
  testWidgets('sign in validates fields and navigates to sign up', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SignInScreen()));

    expect(find.text('TaskFlow'), findsOneWidget);
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign Up'));
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    expect(find.text('Confirm Password'), findsOneWidget);
  });

  testWidgets('task can be created, edited, completed and deleted', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firestore = FakeFirebaseFirestore();
    final taskProvider = TaskProvider(firestore: firestore)
      ..setUserId('widget-user');
    await tester.pumpWidget(
      ChangeNotifierProvider<TaskProvider>.value(
        value: taskProvider,
        child: MaterialApp(
          theme: TaskFlowTheme.light,
          home: const TaskListScreen(),
        ),
      ),
    );

    await tester.tap(find.text('New Task'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Task'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Review release');
    await tester.ensureVisible(find.byType(TextFormField).at(1));
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Check release notes',
    );
    await tester.tap(find.text('Save Task'));
    await tester.pumpAndSettle();
    expect(find.text('Review release'), findsOneWidget);

    await tester.tap(find.text('Review release'));
    await tester.pumpAndSettle();
    expect(find.text('Task Details'), findsOneWidget);
    await tester.tap(find.text('Mark as Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Mark as Pending'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit task'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Release reviewed',
    );
    await tester.tap(find.text('Update Task'));
    await tester.pumpAndSettle();
    expect(find.text('Release reviewed'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Release reviewed'), findsNothing);
    expect(find.text('My Tasks'), findsOneWidget);
  });

  testWidgets('search and completion filters narrow the task list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firestore = FakeFirebaseFirestore();
    final taskProvider = TaskProvider(firestore: firestore)
      ..setUserId('widget-user');
    await taskProvider.createTask(
      title: 'Update Project Documentation',
      description: 'Review project docs',
      dueDate: DateTime(2026, 12, 15),
      priority: TaskPriority.low,
    );
    await taskProvider.setCompleted(
      (await firestore.collection('users/widget-user/tasks').get())
          .docs
          .single
          .id,
      true,
    );
    await taskProvider.createTask(
      title: 'Complete Flutter Assignment',
      description: 'Implement Firebase Auth',
      dueDate: DateTime(2026, 12, 16),
      priority: TaskPriority.high,
    );
    await taskProvider.createTask(
      title: 'Design Push Notification Flow',
      description: 'Map task notification navigation',
      dueDate: DateTime(2026, 12, 17),
      priority: TaskPriority.medium,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<TaskProvider>.value(
        value: taskProvider,
        child: MaterialApp(
          theme: TaskFlowTheme.light,
          home: const TaskListScreen(),
        ),
      ),
    );

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Update Project Documentation'), findsOneWidget);
    expect(find.text('Complete Flutter Assignment'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Flutter Assignment');
    await tester.pumpAndSettle();
    expect(find.text('Complete Flutter Assignment'), findsOneWidget);
    expect(find.text('Design Push Notification Flow'), findsNothing);
  });
}
