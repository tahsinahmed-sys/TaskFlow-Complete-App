import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taskflow/app.dart';
import 'package:taskflow/features/auth/providers/auth_provider.dart';
import 'package:taskflow/features/notifications/services/notification_service.dart';

import 'support/fake_notification_clients.dart';

void main() {
  test(
    'email sign in updates authentication state and sign out clears it',
    () async {
      final firebaseAuth = _FakeFirebaseAuth();
      final provider = AuthStateProvider(firebaseAuth: firebaseAuth);
      addTearDown(provider.dispose);
      addTearDown(firebaseAuth.dispose);

      await Future<void>.delayed(Duration.zero);
      expect(provider.isInitialized, isTrue);
      expect(provider.user, isNull);

      await provider.signIn('  user@example.com ', 'secret-password');
      await Future<void>.delayed(Duration.zero);
      expect(firebaseAuth.lastEmail, 'user@example.com');
      expect(firebaseAuth.lastPassword, 'secret-password');
      expect(provider.user, isNotNull);

      await provider.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(provider.user, isNull);
    },
  );

  test('email registration creates an authenticated user', () async {
    final firebaseAuth = _FakeFirebaseAuth();
    final provider = AuthStateProvider(firebaseAuth: firebaseAuth);
    addTearDown(provider.dispose);
    addTearDown(firebaseAuth.dispose);

    await provider.signUp('new@example.com', 'secret-password');
    await Future<void>.delayed(Duration.zero);

    expect(firebaseAuth.registrationCount, 1);
    expect(provider.user, isNotNull);
  });

  testWidgets('authentication gate routes between sign in and task list', (
    tester,
  ) async {
    final firebaseAuth = _FakeFirebaseAuth();
    final firestore = FakeFirebaseFirestore();
    final messaging = FakeNotificationMessagingClient();
    final notificationService = TaskFlowNotificationService(
      firestore: firestore,
      messaging: messaging,
      localNotifications: FakeLocalNotificationClient(),
      platform: TargetPlatform.android,
    );
    await tester.pumpWidget(
      TaskFlowApp(
        firebaseAuth: firebaseAuth,
        firestore: firestore,
        notificationService: notificationService,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('TaskFlow'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret-password');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(find.text('My Tasks'), findsOneWidget);
    await _waitFor(
      () async =>
          (await firestore.collection('users/test-user-uid/deviceTokens').get())
              .docs
              .isNotEmpty,
    );

    await firestore.collection('users/test-user-uid/tasks').doc('tap-task').set(
      {
        'title': 'Task from notification',
        'description': 'Open from an FCM tap',
        'dueDate': Timestamp.fromDate(DateTime(2026, 12, 20)),
        'priority': 'medium',
        'completed': false,
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, 16)),
      },
    );
    messaging.openedController.add(
      RemoteMessage(data: const {'taskId': 'tap-task'}),
    );
    await tester.pumpAndSettle();
    expect(find.text('Task Details'), findsOneWidget);
    expect(find.text('Task from notification'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('TaskFlow'), findsOneWidget);
    expect(
      (await firestore.collection('users/test-user-uid/deviceTokens').get())
          .docs,
      isEmpty,
    );

    await firebaseAuth.dispose();
    await messaging.dispose();
  });
}

Future<void> _waitFor(Future<bool> Function() condition) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    if (await condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Timed out waiting for authenticated device-token setup.');
}

class _FakeFirebaseAuth extends Fake implements firebase.FirebaseAuth {
  final StreamController<firebase.User?> _users =
      StreamController<firebase.User?>.broadcast(sync: true);

  firebase.User? _currentUser;
  String? lastEmail;
  String? lastPassword;
  int registrationCount = 0;

  @override
  firebase.User? get currentUser => _currentUser;

  @override
  Stream<firebase.User?> authStateChanges() async* {
    yield _currentUser;
    yield* _users.stream;
  }

  @override
  Future<firebase.UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    lastEmail = email;
    lastPassword = password;
    _setSignedIn();
    return _FakeUserCredential();
  }

  @override
  Future<firebase.UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    registrationCount++;
    lastEmail = email;
    lastPassword = password;
    _setSignedIn();
    return _FakeUserCredential();
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _users.add(null);
  }

  void _setSignedIn() {
    _currentUser = _FakeUser();
    _users.add(_currentUser);
  }

  Future<void> dispose() => _users.close();
}

class _FakeUser extends Fake implements firebase.User {
  @override
  String get uid => 'test-user-uid';
}

class _FakeUserCredential extends Fake implements firebase.UserCredential {}
