import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
  } on Object catch (error, stackTrace) {
    debugPrint(
      'Firebase background initialization failed: $error\n$stackTrace',
    );
  }
}

class PushNotificationService with WidgetsBindingObserver {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();
  static final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

  FirebaseMessaging? _messaging;
  Dio? _dio;
  bool _initialized = false;
  bool _enabled = false;
  bool _authenticated = false;
  bool _appReady = false;
  bool _pendingNotificationTap = false;
  String? _pendingNotificationRoute;
  String? _registeredToken;
  void Function(String? route)? _onNotificationTap;
  StreamSubscription<String>? _tokenSubscription;
  StreamSubscription<RemoteMessage>? _messageSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;

  Future<void> initialize({
    required void Function(String? route) onNotificationTap,
  }) async {
    _onNotificationTap = onNotificationTap;
    WidgetsBinding.instance.addObserver(this);
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _messaging = FirebaseMessaging.instance;
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _messaging!.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      _tokenSubscription = _messaging!.onTokenRefresh.listen(
        (token) => unawaited(_registerToken(token)),
        onError: (Object error, StackTrace stackTrace) {
          debugPrint(
            'Firebase device-token refresh failed: $error\n$stackTrace',
          );
        },
      );
      _messageSubscription = FirebaseMessaging.onMessage.listen(
        _showForegroundMessage,
      );
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
        _openMessage,
      );
      final initialMessage = await _messaging!.getInitialMessage();
      _pendingNotificationTap = initialMessage != null;
      _pendingNotificationRoute = _routeFromMessage(initialMessage);
      _enabled = true;
    } on Object catch (error, stackTrace) {
      debugPrint('Push notifications are unavailable: $error\n$stackTrace');
    }
    _initialized = true;
  }

  Future<void> setAuthenticated(Dio dio, bool authenticated) async {
    _dio = dio;
    if (!_initialized || !_enabled || _authenticated == authenticated) return;
    _authenticated = authenticated;
    if (!authenticated) {
      _registeredToken = null;
      return;
    }

    try {
      final permission = await _messaging!.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (permission.authorizationStatus != AuthorizationStatus.authorized &&
          permission.authorizationStatus != AuthorizationStatus.provisional) {
        debugPrint('Push notifications were not enabled by the user.');
        return;
      }

      await _registerCurrentToken();
    } on Object catch (error, stackTrace) {
      debugPrint(
        'Could not initialize push delivery for this device: '
        '$error\n$stackTrace',
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _authenticated && _enabled) {
      unawaited(_registerCurrentToken());
    }
  }

  Future<void> _registerCurrentToken() async {
    try {
      final settings = await _messaging!.getNotificationSettings();
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return;
      }
      final token = await _messaging!.getToken();
      if (token != null && token.isNotEmpty) await _registerToken(token);
    } on Object catch (error, stackTrace) {
      debugPrint(
        'Could not refresh this device push registration: '
        '$error\n$stackTrace',
      );
    }
  }

  void markAppReady() {
    if (_appReady) return;
    _appReady = true;
    if (_pendingNotificationTap) _openNotifications();
  }

  Future<void> _registerToken(String token) async {
    final dio = _dio;
    if (!_authenticated || dio == null) return;

    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      _ => null,
    };
    if (platform == null || token == _registeredToken) return;

    try {
      await dio.post<void>(
        '/auth/device-tokens',
        data: {'token': token, 'platform': platform},
      );
      _registeredToken = token;
    } on DioException catch (error, stackTrace) {
      debugPrint(
        'Could not register this device for push notifications: '
        '${error.message}\n$stackTrace',
      );
    }
  }

  void _showForegroundMessage(RemoteMessage message) {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final dataTitle = message.data['title'];
    final dataBody = message.data['body'];
    final title =
        message.notification?.title ?? (dataTitle is String ? dataTitle : null);
    final body =
        message.notification?.body ?? (dataBody is String ? dataBody : null);
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty))
      return;

    scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            [
              title,
              body,
            ].whereType<String>().where((text) => text.isNotEmpty).join('\n'),
          ),
          action: SnackBarAction(
            label: 'OPEN',
            onPressed: () => _openMessage(message),
          ),
          duration: const Duration(seconds: 6),
        ),
      );
  }

  void _openMessage(RemoteMessage message) {
    _pendingNotificationRoute = _routeFromMessage(message);
    _openNotifications();
  }

  String? _routeFromMessage(RemoteMessage? message) {
    final route = message?.data['route'];
    return route is String ? route : null;
  }

  void _openNotifications() {
    if (!_appReady) {
      _pendingNotificationTap = true;
      return;
    }
    _pendingNotificationTap = false;
    _onNotificationTap?.call(_pendingNotificationRoute);
    _pendingNotificationRoute = null;
  }

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _tokenSubscription?.cancel();
    await _messageSubscription?.cancel();
    await _openedSubscription?.cancel();
  }
}
