import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../firebase_options.dart';

class NotificationTap {
  const NotificationTap({this.taskId});

  final String? taskId;
}

abstract interface class NotificationMessagingClient {
  Stream<RemoteMessage> get foregroundMessages;
  Stream<RemoteMessage> get openedMessages;
  Stream<String> get tokenRefreshes;
  Future<RemoteMessage?> getInitialMessage();
  Future<bool> requestPermission();
  Future<String?> getToken();
  Future<void> setForegroundPresentationOptions();
}

class FirebaseMessagingClient implements NotificationMessagingClient {
  FirebaseMessagingClient([FirebaseMessaging? messaging])
    : _providedMessaging = messaging;

  final FirebaseMessaging? _providedMessaging;
  FirebaseMessaging get _messaging =>
      _providedMessaging ?? FirebaseMessaging.instance;

  @override
  Stream<RemoteMessage> get foregroundMessages => FirebaseMessaging.onMessage;

  @override
  Stream<RemoteMessage> get openedMessages =>
      FirebaseMessaging.onMessageOpenedApp;

  @override
  Stream<String> get tokenRefreshes {
    // FCM registration tokens are still required by Firebase Console's
    // notification composer and server-side FCM send APIs.
    // ignore: deprecated_member_use
    return _messaging.onTokenRefresh;
  }

  @override
  Future<RemoteMessage?> getInitialMessage() => _messaging.getInitialMessage();

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> getToken() {
    // Keep the registration token API: the newer FID registration flow is a
    // separate targeting mode and is not an FCM registration token.
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  @override
  Future<void> setForegroundPresentationOptions() =>
      _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );
}

abstract interface class LocalNotificationClient {
  Future<String?> initialize(void Function(String? payload) onTap);

  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String? payload,
  });
}

class FlutterLocalNotificationClient implements LocalNotificationClient {
  FlutterLocalNotificationClient([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  static const _channel = AndroidNotificationChannel(
    'taskflow_notifications',
    'TaskFlow notifications',
    description: 'Task updates and reminders',
    importance: Importance.high,
  );

  @override
  Future<String?> initialize(void Function(String? payload) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) => onTap(response.payload),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      return launchDetails?.notificationResponse?.payload;
    }
    return null;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String? payload,
  }) => _plugin.show(
    id: id,
    title: title,
    body: body,
    payload: payload,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'taskflow_notifications',
        'TaskFlow notifications',
        channelDescription: 'Task updates and reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    ),
  );
}

class TaskFlowNotificationService {
  TaskFlowNotificationService({
    FirebaseFirestore? firestore,
    NotificationMessagingClient? messaging,
    LocalNotificationClient? localNotifications,
    TargetPlatform? platform,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _messaging = messaging ?? FirebaseMessagingClient(),
       _localNotifications =
           localNotifications ?? FlutterLocalNotificationClient(),
       _platform = platform ?? defaultTargetPlatform;

  final FirebaseFirestore _firestore;
  final NotificationMessagingClient _messaging;
  final LocalNotificationClient _localNotifications;
  final TargetPlatform _platform;
  final StreamController<NotificationTap> _taps =
      StreamController<NotificationTap>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  Future<void>? _initialization;
  String? _userId;
  String? _savedTokenDocumentId;
  String? _lastErrorMessage;
  bool? _permissionGranted;
  int _userGeneration = 0;
  bool _initialized = false;

  Stream<NotificationTap> get taps => _taps.stream;
  bool get supportsFcm => _supportsFcm;
  bool? get permissionGranted => _permissionGranted;
  String? get lastErrorMessage => _lastErrorMessage;

  Future<void> initialize() {
    if (_initialized) return Future<void>.value();
    return _initialization ??= _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _messaging.setForegroundPresentationOptions();
      final launchPayload = await _localNotifications.initialize(
        _handleLocalTap,
      );
      if (launchPayload != null) _handleLocalTap(launchPayload);
      _subscriptions.add(
        _messaging.foregroundMessages.listen(_handleForegroundMessage),
      );
      _subscriptions.add(_messaging.openedMessages.listen(_handleRemoteTap));
      _subscriptions.add(
        _messaging.tokenRefreshes.listen((token) {
          final userId = _userId;
          if (userId != null) unawaited(_saveToken(userId, token));
        }),
      );
      _handleRemoteTap(await _messaging.getInitialMessage());
      _initialized = true;
      _lastErrorMessage = null;
      final userId = _userId;
      if (userId != null) {
        unawaited(_requestAndSaveToken(userId, _userGeneration));
      }
    } catch (_) {
      for (final subscription in _subscriptions) {
        await subscription.cancel();
      }
      _subscriptions.clear();
      _initialization = null;
      _lastErrorMessage =
          'Notifications could not be initialized on this device.';
      rethrow;
    }
  }

  Future<void> setUserId(String? userId) async {
    final nextUserId = userId?.trim().isNotEmpty == true
        ? userId!.trim()
        : null;
    if (_userId == nextUserId) return;
    final generation = ++_userGeneration;
    final oldUserId = _userId;
    final oldTokenDocumentId = _savedTokenDocumentId;
    _userId = nextUserId;
    _savedTokenDocumentId = null;
    if (oldUserId != null && oldTokenDocumentId != null) {
      await _deleteToken(oldUserId, oldTokenDocumentId);
    }
    if (nextUserId == null || !_initialized || !_supportsFcm) return;

    await _requestAndSaveToken(nextUserId, generation);
  }

  Future<void> prepareForSignOut() => setUserId(null);

  Future<void> requestPermissionForCurrentUser() async {
    final userId = _userId;
    if (userId == null) {
      _lastErrorMessage = 'Sign in to enable notifications for this account.';
      return;
    }
    if (!_supportsFcm) {
      _lastErrorMessage =
          'Push notifications are not available on this device.';
      return;
    }
    try {
      await initialize();
      await _requestAndSaveToken(userId, _userGeneration);
    } catch (_) {
      _lastErrorMessage = 'Notifications could not be enabled. Check your connection and try again.';
    }
  }

  Future<void> _requestAndSaveToken(String userId, int generation) async {
    try {
      final isGranted = await _messaging.requestPermission();
      if (generation != _userGeneration || userId != _userId) {
        return;
      }
      _permissionGranted = isGranted;
      if (!isGranted) {
        _lastErrorMessage = null;
        return;
      }
      final token = await _messaging.getToken();
      if (generation == _userGeneration &&
          userId == _userId &&
          token != null &&
          token.isNotEmpty) {
        await _saveToken(userId, token);
      } else if (generation == _userGeneration && userId == _userId) {
        _lastErrorMessage = 'Notifications are enabled, but this device could not be registered.';
      }
    } catch (_) {
      _lastErrorMessage = 'Notifications could not be enabled. Check your connection and try again.';
    }
  }

  bool get _supportsFcm =>
      _platform == TargetPlatform.android ||
      _platform == TargetPlatform.iOS ||
      _platform == TargetPlatform.macOS;

  Future<void> _saveToken(String userId, String token) async {
    if (userId != _userId || !_supportsFcm) return;
    final tokenDocumentId = base64Url.encode(utf8.encode(token));
    final oldDocumentId = _savedTokenDocumentId;
    if (oldDocumentId != null && oldDocumentId != tokenDocumentId) {
      await _deleteToken(userId, oldDocumentId);
    }
    _savedTokenDocumentId = tokenDocumentId;
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('deviceTokens')
          .doc(tokenDocumentId)
          .set({
            'token': token,
            'platform': _platform.name,
            'updatedAt': FieldValue.serverTimestamp(),
          });
      _lastErrorMessage = null;
    } catch (_) {
      _lastErrorMessage =
          'Notifications are enabled, but this device could not be registered.';
    }
  }

  Future<void> _deleteToken(String userId, String tokenDocumentId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('deviceTokens')
          .doc(tokenDocumentId)
          .delete();
    } catch (_) {
      // Deleting a stale token is best effort; Firestore rules remain enforced.
    }
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? _nonEmpty(message.data['title']);
    final body = notification?.body ?? _nonEmpty(message.data['body']);
    if (title == null && body == null) return;

    final taskId = _validTaskId(message.data['taskId']);
    await _localNotifications.show(
      id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
      title: title ?? 'TaskFlow',
      body: body ?? 'You have a new notification.',
      payload: jsonEncode({'taskId': taskId}),
    );
  }

  void _handleRemoteTap(RemoteMessage? message) {
    if (message == null) return;
    _taps.add(NotificationTap(taskId: _validTaskId(message.data['taskId'])));
  }

  void _handleLocalTap(String? payload) {
    if (payload == null || payload.isEmpty) {
      _taps.add(const NotificationTap());
      return;
    }
    try {
      final decoded = jsonDecode(payload);
      final taskId = decoded is Map<String, dynamic>
          ? _validTaskId(decoded['taskId'])
          : null;
      _taps.add(NotificationTap(taskId: taskId));
    } on FormatException {
      _taps.add(const NotificationTap());
    }
  }

  static String? _nonEmpty(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;

  static String? _validTaskId(Object? value) =>
      value is String &&
          value.trim().isNotEmpty &&
          value.trim() == value &&
          value.length <= 1500 &&
          !value.contains('/')
      ? value
      : null;

  Future<void> dispose() async {
    ++_userGeneration;
    await Future.wait(
      _subscriptions.map((subscription) => subscription.cancel()),
    );
    await setUserId(null);
    await _taps.close();
  }
}

@pragma('vm:entry-point')
Future<void> taskflowFirebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Notification payloads are displayed by Android/iOS in the background.
  if (message.notification != null) return;
  final title = TaskFlowNotificationService._nonEmpty(message.data['title']);
  final body = TaskFlowNotificationService._nonEmpty(message.data['body']);
  if (title == null && body == null) return;

  final localNotifications = FlutterLocalNotificationClient();
  await localNotifications.initialize((_) {});
  await localNotifications.show(
    id: message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch,
    title: title ?? 'TaskFlow',
    body: body ?? 'You have a new notification.',
    payload: jsonEncode({
      'taskId': TaskFlowNotificationService._validTaskId(
        message.data['taskId'],
      ),
    }),
  );
}
