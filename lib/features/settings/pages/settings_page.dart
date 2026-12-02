
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../../core/ads/ad_consent_service.dart';
import '../../../core/ads/ad_coordinator.dart';
import '../../../core/constants/asset_paths.dart';
import '../../../core/constants/external_links.dart';
import '../../../core/services/button_sound_service.dart';
import '../controllers/settings_controller.dart';
import '../models/setting_key.dart';
import '../widgets/settings_header.dart';
import '../widgets/settings_option.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({
    super.key,
    this.consentService,
    this.adCoordinator,
    this.playButtonSound,
  });

  final AdConsentService? consentService;
  final AdCoordinator? adCoordinator;
  final VoidCallback? playButtonSound;

  @override
  ConsumerState<SettingsPage> createState() =>
      _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _isOpeningPrivacyOptions = false;

  AdConsentService get _consentService =>
      widget.consentService ?? AdConsentService.instance;

  AdCoordinator get _coordinator =>
      widget.adCoordinator ?? AdCoordinator.instance;

  Future<void> _openPrivacyPolicy() async {
    ButtonSoundService.play();

    try {
      final opened = await launchUrl(
        Uri.parse(ExternalLinks.privacyPolicy),
        mode: LaunchMode.externalApplication,
      );

      if (!opened) {
        debugPrint('Privacy Policy could not be opened.');
      }
    } catch (error) {
      debugPrint('Privacy Policy error: $error');
    }
  }

  Future<void> _openPrivacyOptions() async {
    if (_isOpeningPrivacyOptions ||
        _coordinator.isBusy ||
        !_consentService.privacyOptionsRequired) {
      return;
    }

    setState(() {
      _isOpeningPrivacyOptions = true;
    });

    try {
      final playSound =
          widget.playButtonSound ?? ButtonSoundService.play;

      playSound();

      await _coordinator.showPrivacyOptions();
    } catch (error) {
      debugPrint('Privacy options error: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningPrivacyOptions = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider).asData?.value;
    final controller = ref.read(settingsProvider.notifier);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              AssetPaths.galleryBackground,
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              const SettingsHeader(),
              Expanded(
                child: Align(
                  alignment: const Alignment(0, -0.45),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 48,
                      vertical: 24,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final item in [
                          (
                          SettingKey.music,
                          l10n.music,
                          AssetPaths.musicIcon,
                          ),
                          (
                          SettingKey.sound,
                          l10n.sound,
                          AssetPaths.soundIcon,
                          ),
                          (
                          SettingKey.notification,
                          l10n.notification,
                          AssetPaths.notificationIcon,
                          ),
                        ]) ...[
                          SettingsOption(
                            title: item.$2,
                            iconPath: item.$3,
                            value: settings == null
                                ? false
                                : switch (item.$1) {
                              SettingKey.music =>
                              settings.music,
                              SettingKey.sound =>
                              settings.sound,
                              SettingKey.notification =>
                              settings.notification,
                            },
                            onChanged: settings == null
                                ? null
                                : (value) {
                              ButtonSoundService.tap(() {
                                controller.updateSetting(
                                  item.$1,
                                  value,
                                );
                              });
                            },
                          ),
                          const SizedBox(height: 18),
                        ],
                        const SizedBox(height: 8),
                        SettingsOption(
                          title: l10n.privacy,
                          iconPath: AssetPaths.documentIcon,
                          onTap: _openPrivacyPolicy,
                        ),
                        ListenableBuilder(
                          listenable: _consentService,
                          builder: (context, child) {
                            if (!_consentService
                                .privacyOptionsRequired) {
                              return const SizedBox.shrink();
                            }

                            final isDisabled =
                                _isOpeningPrivacyOptions ||
                                    _consentService.isBusy;

                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(height: 18),
                                SettingsOption(
                                  title: l10n.privacyChoices,
                                  iconPath:
                                  AssetPaths.documentIcon,
                                  onTap: isDisabled
                                      ? null
                                      : _openPrivacyOptions,
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
