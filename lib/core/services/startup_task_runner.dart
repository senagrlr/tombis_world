import 'package:flutter/foundation.dart';

class StartupTaskRunner {
  const StartupTaskRunner._();

  static Future<void> run({
    required String name,
    required Future<void> Function() task,
  }) async {
    try {
      await task();
    } catch (error, stackTrace) {
      debugPrint('Startup task failed ($name): $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}