import 'package:flutter/services.dart';

class BuckMeSessionStore {
  static const _channel = MethodChannel('buckme/session');

  Future<({String address, String token})?> read() async {
    try {
      final data = await _channel.invokeMapMethod<String, String>('read');
      final address = data?['address'];
      final token = data?['token'];
      if (address == null || token == null || token.isEmpty) return null;
      return (address: address, token: token);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> save({required String address, required String token}) =>
      _write('save', {'address': address, 'token': token});

  Future<bool> clear() => _write('clear');

  Future<bool> _write(String method, [Map<String, String>? data]) async {
    try {
      await _channel.invokeMethod<void>(method, data);
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
