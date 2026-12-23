import 'package:flutter/services.dart';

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
