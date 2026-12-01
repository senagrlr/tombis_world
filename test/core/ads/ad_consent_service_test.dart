
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tombis_world/core/ads/ad_consent_service.dart';
import 'package:tombis_world/core/ads/consent_gateway.dart';

class FakeConsentGateway implements ConsentGateway {
  bool updateSuccessful = true;
  bool adsAllowed = false;
  bool privacyRequired = false;

  bool throwOnUpdate = false;
  bool throwOnPermissionCheck = false;
  bool throwOnPrivacyRequirement = false;
  bool throwOnPrivacyForm = false;

  int updateCalls = 0;
  int consentFormCalls = 0;
  int privacyFormCalls = 0;

  Completer<bool>? updateCompleter;
  Completer<bool>? permissionCompleter;
  Completer<void>? privacyFormCompleter;

  @override
  Future<bool> requestConsentInfoUpdate() async {
    updateCalls++;

    if (throwOnUpdate) {
      throw StateError('Consent update failed');
    }

    final completer = updateCompleter;

    if (completer != null) {
      return completer.future;
    }

    return updateSuccessful;
  }

  @override
  Future<void> loadAndShowConsentFormIfRequired() async {
    consentFormCalls++;
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    privacyFormCalls++;

    if (throwOnPrivacyForm) {
      throw StateError('Privacy form failed');
    }

    final completer = privacyFormCompleter;

    if (completer != null) {
      await completer.future;
    }
  }

  @override
  Future<bool> canRequestAds() async {
    if (throwOnPermissionCheck) {
      throw StateError('Permission check failed');
    }

    final completer = permissionCompleter;

    if (completer != null) {
      return completer.future;
    }

    return adsAllowed;
  }

  @override
  Future<bool> isPrivacyOptionsRequired() async {
    if (throwOnPrivacyRequirement) {
      throw StateError('Privacy requirement check failed');
    }

    return privacyRequired;
  }
}

void main() {
  late FakeConsentGateway gateway;
  late AdConsentService service;

  setUp(() {
    gateway = FakeConsentGateway();

    service = AdConsentService(
      gateway: gateway,
    );
  });

  tearDown(() {
    service.dispose();
  });

  group('Initial consent state', () {
    test('blocks ads before consent is gathered', () {
      expect(service.canRequestAds, isFalse);
      expect(service.privacyOptionsRequired, isFalse);
      expect(service.isBusy, isFalse);
    });
  });

  group('Consent gathering', () {
    test('allows ads when gateway permits requests', () async {
      gateway.adsAllowed = true;
      gateway.privacyRequired = true;

      final result = await service.gatherConsent();

      expect(result, isTrue);
      expect(service.canRequestAds, isTrue);
      expect(service.privacyOptionsRequired, isTrue);
      expect(service.isBusy, isFalse);
      expect(gateway.updateCalls, 1);
      expect(gateway.consentFormCalls, 1);
    });

    test('blocks ads when gateway denies requests', () async {
      gateway.adsAllowed = false;

      final result = await service.gatherConsent();

      expect(result, isFalse);
      expect(service.canRequestAds, isFalse);
      expect(service.isBusy, isFalse);
    });

    test(
      'checks existing permission when consent update fails',
          () async {
        gateway.updateSuccessful = false;
        gateway.adsAllowed = true;

        final result = await service.gatherConsent();

        expect(result, isTrue);
        expect(service.canRequestAds, isTrue);
        expect(gateway.consentFormCalls, 0);
        expect(service.isBusy, isFalse);
      },
    );

    test(
      'blocks ads and releases lock when update throws',
          () async {
        gateway.throwOnUpdate = true;
        gateway.adsAllowed = true;
        gateway.privacyRequired = true;

        final result = await service.gatherConsent();

        expect(result, isFalse);
        expect(service.canRequestAds, isFalse);
        expect(service.privacyOptionsRequired, isTrue);
        expect(service.isBusy, isFalse);
      },
    );

    test(
      'shares the same operation for concurrent consent requests',
          () async {
        final completer = Completer<bool>();

        gateway.updateCompleter = completer;
        gateway.adsAllowed = true;

        final first = service.gatherConsent();
        final second = service.gatherConsent();

        expect(identical(first, second), isTrue);
        expect(gateway.updateCalls, 1);
        expect(service.isBusy, isTrue);

        completer.complete(true);

        expect(await first, isTrue);
        expect(await second, isTrue);
        expect(gateway.consentFormCalls, 1);
        expect(service.isBusy, isFalse);
      },
    );

    test(
      'blocks ads while consent is being refreshed',
          () async {
        gateway.adsAllowed = true;

        await service.gatherConsent();

        expect(service.canRequestAds, isTrue);

        final completer = Completer<bool>();
        gateway.updateCompleter = completer;

        final operation = service.gatherConsent();

        expect(service.isBusy, isTrue);
        expect(service.canRequestAds, isFalse);
        expect(await service.verifyAdPermission(), isFalse);

        completer.complete(true);

        await operation;

        expect(service.canRequestAds, isTrue);
        expect(service.isBusy, isFalse);
      },
    );
  });

  group('Privacy options', () {
    test(
      'does not open privacy form when it is not required',
          () async {
        gateway.privacyRequired = false;

        await service.gatherConsent();
        await service.showPrivacyOptions();

        expect(gateway.privacyFormCalls, 0);
        expect(service.isBusy, isFalse);
      },
    );

    test(
      'blocks ads after permission is withdrawn',
          () async {
        gateway.adsAllowed = true;
        gateway.privacyRequired = true;

        await service.gatherConsent();

        final completer = Completer<void>();
        gateway.privacyFormCompleter = completer;

        final operation = service.showPrivacyOptions();

        expect(service.isBusy, isTrue);
        expect(service.canRequestAds, isFalse);

        gateway.adsAllowed = false;

        completer.complete();

        await operation;

        expect(service.canRequestAds, isFalse);
        expect(service.isBusy, isFalse);
        expect(gateway.privacyFormCalls, 1);
      },
    );

    test(
      'allows ads after permission becomes available',
          () async {
        gateway.adsAllowed = false;
        gateway.privacyRequired = true;

        await service.gatherConsent();

        expect(service.canRequestAds, isFalse);

        final completer = Completer<void>();
        gateway.privacyFormCompleter = completer;

        final operation = service.showPrivacyOptions();

        gateway.adsAllowed = true;

        completer.complete();

        await operation;

        expect(service.canRequestAds, isTrue);
        expect(service.isBusy, isFalse);
      },
    );

    test(
      'prevents concurrent privacy forms',
          () async {
        gateway.privacyRequired = true;

        await service.gatherConsent();

        final completer = Completer<void>();
        gateway.privacyFormCompleter = completer;

        final first = service.showPrivacyOptions();

        await service.showPrivacyOptions();

        expect(gateway.privacyFormCalls, 1);
        expect(service.isBusy, isTrue);

        completer.complete();

        await first;

        expect(service.isBusy, isFalse);
      },
    );

    test(
      'blocks ads and releases lock when privacy form throws',
          () async {
        gateway.adsAllowed = true;
        gateway.privacyRequired = true;

        await service.gatherConsent();

        gateway.throwOnPrivacyForm = true;

        await service.showPrivacyOptions();

        expect(service.canRequestAds, isFalse);
        expect(service.privacyOptionsRequired, isTrue);
        expect(service.isBusy, isFalse);
      },
    );
  });

  group('Independent consent state queries', () {
    test(
      'refreshes privacy requirement when ad permission check fails',
          () async {
        gateway.throwOnPermissionCheck = true;
        gateway.privacyRequired = true;

        final result = await service.gatherConsent();

        expect(result, isFalse);
        expect(service.canRequestAds, isFalse);
        expect(service.privacyOptionsRequired, isTrue);
        expect(service.isBusy, isFalse);
      },
    );

    test(
      'preserves previous privacy requirement when its query fails',
          () async {
        gateway.adsAllowed = true;
        gateway.privacyRequired = true;

        await service.gatherConsent();

        gateway.privacyRequired = false;
        gateway.throwOnPrivacyRequirement = true;

        final result = await service.gatherConsent();

        expect(result, isTrue);
        expect(service.canRequestAds, isTrue);
        expect(service.privacyOptionsRequired, isTrue);
        expect(service.isBusy, isFalse);
      },
    );
  });

  group('Ad permission verification', () {
    test(
      'rejects requests when current gateway permission is false',
          () async {
        gateway.adsAllowed = true;

        await service.gatherConsent();

        gateway.adsAllowed = false;

        expect(await service.verifyAdPermission(), isFalse);
      },
    );

    test(
      'rejects requests when verification throws',
          () async {
        gateway.adsAllowed = true;

        await service.gatherConsent();

        gateway.throwOnPermissionCheck = true;

        expect(await service.verifyAdPermission(), isFalse);
      },
    );

    test(
      'rejects stale verification after a new consent operation',
          () async {
        gateway.adsAllowed = true;

        await service.gatherConsent();

        final completer = Completer<bool>();

        gateway.permissionCompleter = completer;

        final oldVerification = service.verifyAdPermission();

        gateway.permissionCompleter = null;

        await service.gatherConsent();

        expect(service.canRequestAds, isTrue);

        completer.complete(true);

        expect(await oldVerification, isFalse);
        expect(await service.verifyAdPermission(), isTrue);
      },
    );
  });

  group('Consent state notifications', () {
    test(
      'notifies listeners when operation starts and completes',
          () async {
        gateway.adsAllowed = true;
        gateway.privacyRequired = true;

        final busyStates = <bool>[];
        final permissionStates = <bool>[];

        service.addListener(() {
          busyStates.add(service.isBusy);
          permissionStates.add(service.canRequestAds);
        });

        await service.gatherConsent();

        expect(busyStates, [true, false]);
        expect(permissionStates, [false, true]);
        expect(service.privacyOptionsRequired, isTrue);
      },
    );
  });
}
