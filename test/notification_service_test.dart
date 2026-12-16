import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/notifications/services/notification_service.dart';

import 'support/fake_notification_clients.dart';

void main() {
  test(
    'foreground notification is displayed once as a local notification',
    () async {
      final messaging = FakeNotificationMessagingClient();
      final local = FakeLocalNotificationClient();
      final service = TaskFlowNotificationService(
        firestore: FakeFirebaseFirestore(),
        messaging: messaging,
        localNotifications: local,
        platform: TargetPlatform.android,
      );
      addTearDown(service.dispose);
      addTearDown(messaging.dispose);

      await service.initialize();
      messaging.foregroundController.add(
        RemoteMessage(
          messageId: 'foreground-message',
          data: const {'taskId': 'task-1'},
          notification: const RemoteNotification(
            title: 'Task update',
            body: 'A task changed',
          ),
        ),
      );
      await _waitFor(() => local.shown.length == 1);

      expect(local.shown.single.title, 'Task update');
      expect(local.shown.single.body, 'A task changed');
      expect(jsonDecode(local.shown.single.payload!)['taskId'], 'task-1');
      expect(messaging.foregroundPresentationUpdates, 1);
    },
  );

  test('background and terminated FCM taps preserve a valid task id', () async {
    final messaging = FakeNotificationMessagingClient();
    final local = FakeLocalNotificationClient();
    final service = TaskFlowNotificationService(
      firestore: FakeFirebaseFirestore(),
      messaging: messaging,
      localNotifications: local,
      platform: TargetPlatform.android,
    );
    addTearDown(service.dispose);
    addTearDown(messaging.dispose);
    await service.initialize();

    final backgroundTap = service.taps.first;
    messaging.openedController.add(
      RemoteMessage(data: const {'taskId': 'background-task'}),
    );
    expect((await backgroundTap).taskId, 'background-task');

    final taskListTap = service.taps.first;
    messaging.openedController.add(RemoteMessage(data: const {}));
    expect((await taskListTap).taskId, isNull);

    messaging.initialMessage = RemoteMessage(
      data: const {'taskId': 'terminated-task'},
    );
    // getInitialMessage is consumed during initialize, so start a new service
    // to model a cold app launch from a terminated notification.
    final terminatedService = TaskFlowNotificationService(
      firestore: FakeFirebaseFirestore(),
      messaging: messaging,
      localNotifications: local,
      platform: TargetPlatform.android,
    );
    addTearDown(terminatedService.dispose);
    final terminatedTap = terminatedService.taps.first;
    await terminatedService.initialize();
    expect((await terminatedTap).taskId, 'terminated-task');
  });

  test('FCM token is saved only beneath the authenticated user', () async {
    final firestore = FakeFirebaseFirestore();
    final messaging = FakeNotificationMessagingClient();
    final service = TaskFlowNotificationService(
      firestore: firestore,
      messaging: messaging,
      localNotifications: FakeLocalNotificationClient(),
      platform: TargetPlatform.android,
    );
    addTearDown(service.dispose);
    addTearDown(messaging.dispose);

    await service.initialize();
    await service.setUserId('notification-owner');
    final savedTokens = await firestore
        .collection('users/notification-owner/deviceTokens')
        .get();
    final otherUserTokens = await firestore
        .collection('users/other-user/deviceTokens')
        .get();

    expect(messaging.permissionRequests, 1);
    expect(savedTokens.docs, hasLength(1));
    expect(savedTokens.docs.single.data()['token'], 'fake-fcm-token');
    expect(savedTokens.docs.single.data()['platform'], 'android');
    expect(otherUserTokens.docs, isEmpty);

    await service.setUserId(null);
    expect(
      (await firestore
              .collection('users/notification-owner/deviceTokens')
              .get())
          .docs,
      isEmpty,
    );
  });

  test(
    'local notification launch and taps route with validated task ids',
    () async {
      final messaging = FakeNotificationMessagingClient();
      final local = FakeLocalNotificationClient()
        ..launchPayload = '{"taskId":"local-task"}';
      final service = TaskFlowNotificationService(
        firestore: FakeFirebaseFirestore(),
        messaging: messaging,
        localNotifications: local,
        platform: TargetPlatform.android,
      );
      addTearDown(service.dispose);
      addTearDown(messaging.dispose);

      final launchTap = service.taps.first;
      await service.initialize();
      expect((await launchTap).taskId, 'local-task');

      final localTap = service.taps.first;
      local.tap('{"taskId":"local-task-2"}');
      expect((await localTap).taskId, 'local-task-2');
    },
  );
}

Future<void> _waitFor(bool Function() condition) async {
  for (var attempt = 0; attempt < 30; attempt++) {
    if (condition()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Timed out waiting for notification handling.');
}
