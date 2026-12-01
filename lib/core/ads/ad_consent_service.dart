
import 'dart:async';

import 'package:flutter/foundation.dart';

import 'consent_gateway.dart';

class AdConsentService extends ChangeNotifier {
  AdConsentService({required ConsentGateway gateway}) : _gateway = gateway;

  static final AdConsentService instance = AdConsentService(
    gateway: const GoogleConsentGateway(),
  );

  final ConsentGateway _gateway;

  bool _canRequestAds = false;
  bool _privacyOptionsRequired = false;

  int _consentGeneration = 0;

  Future<bool>? _consentOperation;

  bool get isBusy => _consentOperation != null;

  bool get canRequestAds => !isBusy && _canRequestAds;

  bool get privacyOptionsRequired => _privacyOptionsRequired;

  Future<bool> verifyAdPermission() async {
    if (!canRequestAds) return false;

    final generation = _consentGeneration;

    try {
      final allowed = await _gateway.canRequestAds();

      return generation == _consentGeneration &&
          allowed &&
          canRequestAds;
    } catch (error) {
      debugPrint('Ad permission check error: $error');

      return false;
    }
  }

  Future<bool> gatherConsent() {
    return _consentOperation ?? _runConsentOperation(_gatherConsent);
  }

  Future<void> showPrivacyOptions() async {
    if (isBusy || !_privacyOptionsRequired) {
      return;
    }

    await _runConsentOperation(_gateway.showPrivacyOptionsForm);
  }

  Future<void> _gatherConsent() async {
    final updateSuccessful = await _gateway.requestConsentInfoUpdate();

    if (updateSuccessful) {
      await _gateway.loadAndShowConsentFormIfRequired();
    }
  }

  Future<bool> _runConsentOperation(
      Future<void> Function() operation,
      ) {
    final completer = Completer<bool>();

    _consentGeneration++;
    _consentOperation = completer.future;
    _canRequestAds = false;

    notifyListeners();

    unawaited(_executeConsentOperation(operation, completer));

    return completer.future;
  }

  Future<void> _executeConsentOperation(
      Future<void> Function() operation,
      Completer<bool> completer,
      ) async {
    try {
      await operation();
      await _refreshConsentState();
    } catch (error) {
      _canRequestAds = false;

      debugPrint('Consent operation error: $error');

      await _refreshPrivacyOptionsRequirement();
    } finally {
      _consentOperation = null;

      final canRequestAds = _canRequestAds;

      completer.complete(canRequestAds);

      notifyListeners();

      debugPrint(
        'Consent completed. Can request ads: $canRequestAds',
      );
    }
  }

  Future<void> _refreshConsentState() async {
    try {
      _canRequestAds = await _gateway.canRequestAds();
    } catch (error) {
      _canRequestAds = false;

      debugPrint('Ad permission refresh error: $error');
    }

    await _refreshPrivacyOptionsRequirement();
  }

  Future<void> _refreshPrivacyOptionsRequirement() async {
    try {
      _privacyOptionsRequired =
      await _gateway.isPrivacyOptionsRequired();
    } catch (error) {
      debugPrint('Privacy options requirement error: $error');
    }
  }
}
