import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'buckme_api.dart';

/// Persists & syncs BuckMe Premium branding across:
/// - Startup splash screen (dark matte black -> deep purple-magenta gradient)
/// - Top-left app icon badge on Home
/// - Native Android launcher icon (`.MainActivityPremium` alias via `buckme/branding`)
class BuckMeBranding {
  static const _channel = MethodChannel('buckme/branding');
  static final ValueNotifier<bool> isPremium = ValueNotifier<bool>(false);

  static Future<void> load() async {
    try {
      final saved = await _channel.invokeMethod<bool>('isPremium');
      if (saved != null && isPremium.value != saved) {
        isPremium.value = saved;
      }
    } on MissingPluginException {
      // Safe no-op in widget tests.
    } on PlatformException {
      // Ignore platform storage errors.
    }
  }

  static Future<void> syncFromAccount(Json account) {
    final limit = (account['checkingLimit'] as num?)?.toDouble() ?? 0;
    final premium = account['tier'] == 'PREMIUM_BLACK' || limit > 500000;
    return setPremium(premium);
  }

  static Future<void> reset() => setPremium(false);

  static Future<void> setPremium(bool premium) async {
    if (isPremium.value != premium) {
      isPremium.value = premium;
    }
    try {
      await _channel.invokeMethod<void>('setPremium', premium);
    } on MissingPluginException {
      // Safe no-op in widget tests.
    } on PlatformException {
      // Ignore launcher toggle failures.
    }
  }
}
