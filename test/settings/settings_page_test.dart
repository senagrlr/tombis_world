
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tombis_world/core/ads/ad_availability.dart';
import 'package:tombis_world/core/ads/ad_consent_service.dart';
import 'package:tombis_world/core/ads/ad_coordinator.dart';
import 'package:tombis_world/core/ads/ad_frequency_controller.dart';

import 'package:tombis_world/features/settings/controllers/settings_controller.dart';
import 'package:tombis_world/features/settings/pages/settings_page.dart';
import 'package:tombis_world/features/settings/widgets/settings_option.dart';
import 'package:tombis_world/l10n/app_localizations.dart';

import '../core/ads/ad_consent_service_test.dart'
    show FakeConsentGateway;

import '../core/ads/ad_coordinator_test.dart'
    show FakeInterstitialService, FakeRewardedService;

import '../widget_test.dart' show FakeSettingsController;

void main() {
  late FakeConsentGateway gateway;
  late AdConsentService consentService;
  late AdAvailability availability;
  late AdFrequencyController frequency;
  late AdCoordinator coordinator;

  late FakeInterstitialService interstitial;
  late FakeRewardedService rewarded;

  Completer<void>? initializationGate;

  setUp(() {
    initializationGate = null;

    gateway = FakeConsentGateway()
      ..adsAllowed = true;

    consentService = AdConsentService(
      gateway: gateway,
    );

    availability = AdAvailability(
      hasConsent: () => consentService.canRequestAds,
    );

    availability.markSdkInitialized();

    frequency = AdFrequencyController();

    frequency.didChangeAppLifecycleState(
      AppLifecycleState.resumed,
    );

    interstitial = FakeInterstitialService();
    rewarded = FakeRewardedService();

    coordinator = AdCoordinator(
      availability: availability,
      frequency: frequency,
      interstitial: interstitial,
      rewarded: rewarded,
      consentService: consentService,
      initializeSdk: () async {},
      initializeSdkIfAllowed: () async {
        final gate = initializationGate;

        if (gate != null) {
          await gate.future;
        }
      },
    );
  });

  tearDown(() {
    frequency.dispose();
    interstitial.dispose();
    rewarded.dispose();
    consentService.dispose();
  });

  Future<void> pumpSettings(
      WidgetTester tester,
      ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            FakeSettingsController.new,
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates:
          AppLocalizations.localizationsDelegates,
          supportedLocales:
          AppLocalizations.supportedLocales,
          home: SettingsPage(
            consentService: consentService,
            adCoordinator: coordinator,
            playButtonSound: () {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Finder privacyOption() {
    return find.widgetWithText(
      SettingsOption,
      'Privacy Choices',
    );
  }

  Finder privacyButton() {
    return find.descendant(
      of: privacyOption(),
      matching: find.byType(IconButton),
    );
  }

  bool isPrivacyButtonEnabled(
      WidgetTester tester,
      ) {
    final button = tester.widget<IconButton>(
      privacyButton(),
    );

    return button.onPressed != null;
  }

  Future<void> unmount(
      WidgetTester tester,
      ) async {
    await tester.pumpWidget(
      const SizedBox.shrink(),
    );

    await tester.pump();
  }

  group('Settings privacy options', () {
    testWidgets(
      'hides privacy choices when not required',
          (tester) async {
        gateway.privacyRequired = false;

        await consentService.gatherConsent();

        await pumpSettings(tester);

        expect(
          privacyOption(),
          findsNothing,
        );

        expect(
          find.text('Privacy Policy'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);

        await unmount(tester);
      },
    );

    testWidgets(
      'shows enabled privacy choices when required',
          (tester) async {
        gateway.privacyRequired = true;

        await consentService.gatherConsent();

        await pumpSettings(tester);

        expect(
          privacyOption(),
          findsOneWidget,
        );

        expect(
          privacyButton(),
          findsOneWidget,
        );

        expect(
          isPrivacyButtonEnabled(tester),
          isTrue,
        );

        expect(tester.takeException(), isNull);

        await unmount(tester);
      },
    );

    testWidgets(
      'updates visibility when privacy requirement changes',
          (tester) async {
        gateway.privacyRequired = false;

        await consentService.gatherConsent();

        await pumpSettings(tester);

        expect(
          privacyOption(),
          findsNothing,
        );

        gateway.privacyRequired = true;

        await consentService.gatherConsent();

        await tester.pumpAndSettle();

        expect(
          privacyOption(),
          findsOneWidget,
        );

        gateway.privacyRequired = false;

        await consentService.gatherConsent();

        await tester.pumpAndSettle();

        expect(
          privacyOption(),
          findsNothing,
        );

        expect(
          find.text('Privacy Policy'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);

        await unmount(tester);
      },
    );

    testWidgets(
      'disables privacy button while form and SDK operations run',
          (tester) async {
        gateway.privacyRequired = true;

        await consentService.gatherConsent();

        final formGate = Completer<void>();
        final sdkGate = Completer<void>();

        gateway.privacyFormCompleter = formGate;
        initializationGate = sdkGate;

        await pumpSettings(tester);

        await tester.ensureVisible(
          privacyButton(),
        );

        await tester.tap(
          privacyButton(),
        );

        await tester.pump();

        expect(gateway.privacyFormCalls, 1);
        expect(consentService.isBusy, isTrue);
        expect(coordinator.isBusy, isTrue);

        expect(
          isPrivacyButtonEnabled(tester),
          isFalse,
        );

        await tester.tap(
          privacyButton(),
        );

        await tester.pump();

        expect(gateway.privacyFormCalls, 1);

        formGate.complete();

        await tester.pumpAndSettle();

        expect(consentService.isBusy, isFalse);
        expect(coordinator.isBusy, isTrue);

        expect(
          isPrivacyButtonEnabled(tester),
          isFalse,
        );

        sdkGate.complete();

        await tester.pumpAndSettle();

        expect(coordinator.isBusy, isFalse);

        expect(
          isPrivacyButtonEnabled(tester),
          isTrue,
        );

        expect(tester.takeException(), isNull);

        await unmount(tester);
      },
    );

    testWidgets(
      're-enables privacy button after form failure',
          (tester) async {
        gateway.privacyRequired = true;

        await consentService.gatherConsent();

        gateway.throwOnPrivacyForm = true;

        await pumpSettings(tester);

        await tester.ensureVisible(
          privacyButton(),
        );

        await tester.tap(
          privacyButton(),
        );

        await tester.pumpAndSettle();

        expect(gateway.privacyFormCalls, 1);
        expect(consentService.isBusy, isFalse);
        expect(coordinator.isBusy, isFalse);

        expect(
          isPrivacyButtonEnabled(tester),
          isTrue,
        );

        expect(tester.takeException(), isNull);

        await unmount(tester);
      },
    );
  });
}
