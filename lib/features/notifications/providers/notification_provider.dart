import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../../tasks/screens/task_details_screen.dart';
import '../../tasks/screens/task_list_screen.dart';
import '../services/notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  NotificationProvider({
    required this.navigatorKey,
    required this.service,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final GlobalKey<NavigatorState> navigatorKey;
  final TaskFlowNotificationService service;
  final FirebaseFirestore _firestore;
  StreamSubscription<NotificationTap>? _tapSubscription;
  String? _userId;
  NotificationTap? _pendingTap;
  bool _routing = false;
  bool _isRequestingPermission = false;

  bool get isRequestingPermission => _isRequestingPermission;
  bool get canRequestPermission => _userId != null && service.supportsFcm;
  bool get isPermissionDenied => service.permissionGranted == false;

  String get statusMessage {
    if (_userId == null) {
      return 'Sign in to enable notifications for your account.';
    }
    if (!service.supportsFcm) {
      return 'Push notifications are not available on this device.';
    }
    if (_isRequestingPermission) return 'Checking notification permission...';
    final error = service.lastErrorMessage;
    if (error != null) return error;
    if (service.permissionGranted == true) {
      return 'Notifications are enabled on this device.';
    }
    if (service.permissionGranted == false) {
      return 'Notifications are disabled. Allow them in your device settings to receive alerts.';
    }
    return 'Notification permission has not been checked yet.';
  }

  Future<void> initialize() async {
    _tapSubscription = service.taps.listen((tap) {
      _pendingTap = tap;
      _scheduleNavigation();
    });
    try {
      await service.initialize();
    } catch (_) {
      // Keep the app usable if this device cannot initialize notifications.
    }
    notifyListeners();
  }

  void setUserId(String? userId) {
    final nextUserId = userId?.trim().isNotEmpty == true
        ? userId!.trim()
        : null;
    if (_userId == nextUserId) return;
    final wasSignedIn = _userId != null;
    _userId = nextUserId;
    if (nextUserId != null) {
      unawaited(_requestForUser(nextUserId));
    } else {
      unawaited(service.setUserId(null));
      notifyListeners();
    }
    if (nextUserId != null) {
      _scheduleNavigation();
    } else if (wasSignedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigatorKey.currentState?.popUntil((route) => route.isFirst);
      });
    }
  }

  Future<void> requestPermission() async {
    if (_userId == null) return;
    await _requestForUser(_userId!, retry: true);
  }

  Future<void> _requestForUser(String userId, {bool retry = false}) async {
    _isRequestingPermission = true;
    notifyListeners();
    try {
      if (retry) {
        await service.requestPermissionForCurrentUser();
      } else {
        await service.setUserId(userId);
      }
    } finally {
      _isRequestingPermission = false;
      notifyListeners();
    }
  }

  void _scheduleNavigation() {
    if (_pendingTap == null || _userId == null || _routing) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_navigateForPendingTap());
    });
  }

  Future<void> _navigateForPendingTap() async {
    final tap = _pendingTap;
    final userId = _userId;
    final navigator = navigatorKey.currentState;
    if (tap == null || userId == null || navigator == null || _routing) return;

    _routing = true;
    _pendingTap = null;
    String? taskId = tap.taskId;
    try {
      if (taskId != null) {
        final task = await _firestore
            .collection('users')
            .doc(userId)
            .collection('tasks')
            .doc(taskId)
            .get();
        if (!task.exists || userId != _userId) taskId = null;
      }

      if (userId != _userId || !navigator.mounted) return;
      navigator.popUntil((route) => route.isFirst);
      navigator.push<void>(
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => const TaskListScreen(),
          transitionDuration: Duration.zero,
        ),
      );
      if (taskId != null) {
        navigator.push<void>(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => TaskDetailsScreen(taskId: taskId!),
            transitionDuration: Duration.zero,
          ),
        );
      }
    } catch (_) {
      // A denied/missing task safely falls back to the user's task list.
      if (userId == _userId && navigator.mounted) {
        navigator.popUntil((route) => route.isFirst);
        navigator.push<void>(
          PageRouteBuilder<void>(
            pageBuilder: (_, _, _) => const TaskListScreen(),
            transitionDuration: Duration.zero,
          ),
        );
      }
    } finally {
      _routing = false;
      if (_pendingTap != null) _scheduleNavigation();
    }
  }

  @override
  void dispose() {
    unawaited(_tapSubscription?.cancel());
    unawaited(service.dispose());
    super.dispose();
  }
}
