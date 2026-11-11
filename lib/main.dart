import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/routes/app_router.dart';
import 'app/routes/app_routes.dart';
import 'core/services/push_notification_service.dart';

export 'app/app.dart' show MyApp, MyHomePage;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PushNotificationService.instance.initialize(
    onNotificationTap: (route) => AppRouter.router.go(
      route == AppRoutes.support ? AppRoutes.support : AppRoutes.notifications,
    ),
  );
  runApp(const MyApp());
}
