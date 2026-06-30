import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'services/firebase_providers.dart';
import 'services/notification_service.dart';

class HeritageApp extends ConsumerStatefulWidget {
  const HeritageApp({super.key});

  @override
  ConsumerState<HeritageApp> createState() => _HeritageAppState();
}

class _HeritageAppState extends ConsumerState<HeritageApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final notifService = ref.read(notificationServiceProvider);
      await notifService.initialize();
      final token = await notifService.getToken();
      if (token != null) {
        await ref.read(authServiceProvider).updateFcmToken(token);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Tanzania Heritage',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
