
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;

import '../l10n/app_localizations.dart';
import '../core/ads/ad_coordinator.dart';
import '../core/ads/ad_initializer.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../core/services/notification_startup_service.dart';
import '../core/services/background_music_service.dart';
import '../features/settings/models/setting_key.dart';
import '../features/settings/repositories/settings_repository.dart';
import 'app_router.dart';

class TombisWorldApp extends ConsumerStatefulWidget {
  const TombisWorldApp({super.key});

  @override
  ConsumerState<TombisWorldApp> createState() =>
      _TombisWorldAppState();
}

class _TombisWorldAppState
    extends ConsumerState<TombisWorldApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      NotificationStartupService.initialize(ref);
    });
  }

  @override
  void didChangeAppLifecycleState(
      AppLifecycleState state,
      ) {
    super.didChangeAppLifecycleState(state);

    switch (state) {
      case AppLifecycleState.resumed:
        _resumeMusicIfEnabled();
        _retryAdInitialization();
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        BackgroundMusicService.pause();
        break;
    }
  }

  void _retryAdInitialization() {
    if (AdInitializer.isInitialized ||
        AdCoordinator.instance.isBusy) {
      return;
    }

    unawaited(AdCoordinator.instance.initialize());
  }

  Future<void> _resumeMusicIfEnabled() async {
    final repository = ref.read(settingsRepositoryProvider);

    final musicEnabled =
    await repository.getSetting(SettingKey.music);

    if (!mounted ||
        WidgetsBinding.instance.lifecycleState !=
            AppLifecycleState.resumed) {
      return;
    }

    if (musicEnabled) {
      await BackgroundMusicService.resume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        systemNavigationBarColor: AppColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,

        onGenerateTitle: (context) =>
        AppLocalizations.of(context).appTitle,

        supportedLocales: AppLocalizations.supportedLocales,

        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],

        theme: AppTheme.light,
        routerConfig: appRouter,

        builder: (context, child) {
          return ColoredBox(
            color: AppColors.background,
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
