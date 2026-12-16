import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:taskflow/features/notifications/services/notification_service.dart';

class FakeNotificationMessagingClient implements NotificationMessagingClient {
  final foregroundController = StreamController<RemoteMessage>.broadcast();
  final openedController = StreamController<RemoteMessage>.broadcast();
  final tokenController = StreamController<String>.broadcast();

  RemoteMessage? initialMessage;
  String? token = 'fake-fcm-token';
  bool permissionGranted = true;
  int permissionRequests = 0;
  int foregroundPresentationUpdates = 0;

  @override
  Stream<RemoteMessage> get foregroundMessages => foregroundController.stream;

  @override
  Stream<RemoteMessage> get openedMessages => openedController.stream;

  @override
  Stream<String> get tokenRefreshes => tokenController.stream;

  @override
  Future<RemoteMessage?> getInitialMessage() async => initialMessage;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> setForegroundPresentationOptions() async {
    foregroundPresentationUpdates++;
  }

  Future<void> dispose() async {
    await foregroundController.close();
    await openedController.close();
    await tokenController.close();
  }
}

class FakeLocalNotificationClient implements LocalNotificationClient {
  final shown = <({int id, String title, String body, String? payload})>[];
  void Function(String? payload)? _onTap;
  String? launchPayload;

  @override
  Future<String?> initialize(void Function(String? payload) onTap) async {
    _onTap = onTap;
    return launchPayload;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String? payload,
  }) async {
    shown.add((id: id, title: title, body: body, payload: payload));
  }

  void tap(String? payload) => _onTap?.call(payload);
}
