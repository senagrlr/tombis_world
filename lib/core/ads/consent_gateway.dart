
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

abstract interface class ConsentGateway {
  Future<bool> requestConsentInfoUpdate();

  Future<void> loadAndShowConsentFormIfRequired();

  Future<void> showPrivacyOptionsForm();

  Future<bool> canRequestAds();

  Future<bool> isPrivacyOptionsRequired();
}

class GoogleConsentGateway implements ConsentGateway {
  const GoogleConsentGateway();

  @override
  Future<bool> requestConsentInfoUpdate() {
    final completer = Completer<bool>();

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
          () {
        if (!completer.isCompleted) {
          completer.complete(true);
        }
      },
          (error) {
        debugPrint('Consent update error: ${error.message}');

        if (!completer.isCompleted) {
          completer.complete(false);
        }
      },
    );

    return completer.future;
  }

  @override
  Future<void> loadAndShowConsentFormIfRequired() {
    return _awaitForm(
      ConsentForm.loadAndShowConsentFormIfRequired,
    );
  }

  @override
  Future<void> showPrivacyOptionsForm() {
    return _awaitForm(
      ConsentForm.showPrivacyOptionsForm,
    );
  }

  @override
  Future<bool> canRequestAds() {
    return ConsentInformation.instance.canRequestAds();
  }

  @override
  Future<bool> isPrivacyOptionsRequired() async {
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();

    return status == PrivacyOptionsRequirementStatus.required;
  }

  Future<void> _awaitForm(
      Future<void> Function(
          void Function(FormError?) callback,
          ) showForm,
      ) async {
    final completer = Completer<void>();

    await showForm((error) {
      if (error != null) {
        debugPrint('Consent form error: ${error.message}');
      }

      if (!completer.isCompleted) {
        completer.complete();
      }
    });

    await completer.future;
  }
}
