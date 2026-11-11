import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/push_notification_service.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'routes/app_router.dart';
import '../shared/providers/theme_provider.dart';
import '../shared/providers/connectivity_provider.dart';
import '../features/onboarding/presentation/providers/onboarding_provider.dart';
import 'theme/app_theme.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: _AppRoot());
  }
}

class _AppRoot extends ConsumerWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authProvider, (previous, next) {
      unawaited(
        PushNotificationService.instance.setAuthenticated(
          ref.read(dioProvider),
          next.valueOrNull != null,
        ),
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PushNotificationService.instance.markAppReady();
      unawaited(
        PushNotificationService.instance.setAuthenticated(
          ref.read(dioProvider),
          ref.read(authProvider).valueOrNull != null,
        ),
      );
    });
    return MaterialApp.router(
      title: 'Pig World Smart App',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      debugShowCheckedModeBanner: false,
      locale: Locale(ref.watch(onboardingProvider).languageCode),
      supportedLocales: const [
        Locale('en'),
        Locale('sw'),
        Locale('fr'),
        Locale('de'),
        Locale('es'),
        Locale('pt'),
        Locale('ar'),
        Locale('zh'),
        Locale('hi'),
        Locale('ru'),
        Locale('ja'),
        Locale('ko'),
        Locale('tr'),
        Locale('it'),
        Locale('nl'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: AppRouter.router,
      scaffoldMessengerKey: PushNotificationService.scaffoldMessengerKey,
      builder: (context, child) => _OfflineBannerOverlay(child: child),
    );
  }
}

class _OfflineBannerOverlay extends ConsumerWidget {
  const _OfflineBannerOverlay({required this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOffline =
        ref.watch(connectivityProvider).valueOrNull ==
        ConnectivityStatus.offline;
    return Column(
      children: [
        if (isOffline)
          Material(
            color: Theme.of(context).colorScheme.error,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Center(
                  child: Text(
                    'No internet connection',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onError,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ),
        Expanded(child: child ?? const SizedBox.shrink()),
      ],
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _counter++),
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
