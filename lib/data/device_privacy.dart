import 'package:flutter/services.dart';

import '../domain/services.dart';

/// Native checks that keep speech and saved text on the phone.
const _channel = MethodChannel('gentle/privacy');

/// False when the phone could only recognise speech online. Fails closed.
Future<bool> onDeviceSpeech() async {
  try {
    return await _channel.invokeMethod<bool>('onDeviceSpeech') ?? false;
  } on Exception {
    return false;
  }
}

Future<void> excludeFromBackup(String path) => _channel.invokeMethod('excludeFromBackup', path);

class PhoneActions implements DeviceActions {
  const PhoneActions();

  Future<T?> _call<T>(String method, [Object? argument]) async {
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on Exception {
      return null; // a tablet without a dialler, for example
    }
  }

  @override
  Future<void> dial(String number) => _call<Object>('dial', number);

  @override
  Future<void> keepAwake(bool on) => _call<Object>('keepAwake', on);

  @override
  Future<void> share(String text) => _call<Object>('share', text);

  @override
  Future<bool> canLock() async => await _call<bool>('canLock') ?? false;

  @override
  Future<bool> unlock() async => await _call<bool>('unlock') ?? false;
}
