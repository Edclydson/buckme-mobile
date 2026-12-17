import 'package:flutter/services.dart';

enum BuckMeSound {
  tap('tap'),
  step('step'),
  landing('thud'),
  deposit('deposit'),
  transfer('transfer'),
  buckYourself('buck_yourself'),
  error('error_limit');

  const BuckMeSound(this.cue);
  final String cue;

  static const _channel = MethodChannel('buckme/sfx');

  static BuckMeSound fromCue(String? cue, {BuckMeSound fallback = BuckMeSound.deposit}) =>
      switch (cue) {
        'tap' => BuckMeSound.tap,
        'step' => BuckMeSound.step,
        'thud' => BuckMeSound.landing,
        'deposit' => BuckMeSound.deposit,
        'transfer' => BuckMeSound.transfer,
        'buck_yourself' || 'tier_up' => BuckMeSound.buckYourself,
        'error_limit' => BuckMeSound.error,
        _ => fallback,
      };

  Future<void> play() async {
    try {
      await _channel.invokeMethod<void>('play', cue);
    } on MissingPluginException {
      // Sound is optional on targets without the Android audio channel.
    } on PlatformException {
      // Audio failure must not interrupt banking interactions.
    }
  }
}
