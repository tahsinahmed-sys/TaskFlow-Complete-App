import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/taskflow_theme.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/sign_in_screen.dart';
import 'features/notifications/providers/notification_provider.dart';
import 'features/notifications/services/notification_service.dart';
import 'features/tasks/providers/task_provider.dart';
import 'features/tasks/screens/task_list_screen.dart';

final taskFlowNavigatorKey = GlobalKey<NavigatorState>();

class TaskFlowApp extends StatelessWidget {
  const TaskFlowApp({
    super.key,
    this.firebaseAuth,
    this.firestore,
    this.notificationService,
  });

  final FirebaseAuth? firebaseAuth;
  final FirebaseFirestore? firestore;
  final TaskFlowNotificationService? notificationService;

  @override
  Widget build(BuildContext context) {
    final service =
        notificationService ??
        TaskFlowNotificationService(firestore: firestore);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthStateProvider(
            firebaseAuth: firebaseAuth,
            onBeforeSignOut: service.prepareForSignOut,
          ),
        ),
        ChangeNotifierProxyProvider<AuthStateProvider, TaskProvider>(
          create: (_) => TaskProvider(firestore: firestore),
          update: (_, auth, tasks) {
            final provider = tasks ?? TaskProvider(firestore: firestore);
            if (auth.isInitialized) provider.setUserId(auth.user?.uid);
            return provider;
          },
        ),
        ChangeNotifierProxyProvider<AuthStateProvider, NotificationProvider>(
          create: (_) => NotificationProvider(
            navigatorKey: taskFlowNavigatorKey,
            service: service,
            firestore: firestore,
          )..initialize(),
          update: (_, auth, notifications) {
            final provider =
                notifications ??
                      NotificationProvider(
                        navigatorKey: taskFlowNavigatorKey,
                        service: service,
                        firestore: firestore,
                      )
                  ..initialize();
            if (auth.isInitialized) provider.setUserId(auth.user?.uid);
            return provider;
          },
        ),
      ],
      child: Consumer<NotificationProvider>(
        builder: (context, _, _) => MaterialApp(
          title: 'TaskFlow',
          debugShowCheckedModeBanner: false,
          theme: TaskFlowTheme.light,
          navigatorKey: taskFlowNavigatorKey,
          home: const _AuthenticationGate(),
        ),
      ),
    );
  }
}

class _AuthenticationGate extends StatelessWidget {
  const _AuthenticationGate();

  @override
  Widget build(BuildContext context) => Consumer<AuthStateProvider>(
    builder: (context, auth, _) {
      if (!auth.isInitialized) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return auth.user == null ? const SignInScreen() : const TaskListScreen();
    },
  );
}
