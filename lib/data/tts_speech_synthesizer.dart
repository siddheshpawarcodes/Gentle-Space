import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../domain/services.dart';
import '../domain/speech_text.dart';
import '../domain/voice_selection.dart';

/// Reads text aloud with a voice that works without the internet.
class TtsSpeechSynthesizer implements SpeechSynthesizer {
  TtsSpeechSynthesizer() {
    _tts.setProgressHandler((text, start, end, word) => _words.add(null));
  }

  final _tts = FlutterTts();
  final _words = StreamController<void>.broadcast();

  @override
  Stream<void> get words => _words.stream;

  bool? _male;
  Future<bool>? _ready;

  @override
  var unavailable = false;

  Future<bool> _use(bool male) {
    if (_male != male || _ready == null) {
      _male = male;
      _ready = _configure(male);
    }
    return _ready!;
  }

  Future<bool> _configure(bool male) async {
    var voices = <Map<String, String>>[];
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setSpeechRate(0.43); // slightly slower than normal
      await _tts.setLanguage('en-US');
      final raw = await _tts.getVoices as List? ?? [];
      voices = [
        for (final v in raw) {for (final e in (v as Map).entries) '${e.key}': '${e.value}'},
      ];
    } catch (_) {
      // Some speech engines cannot list voices; handled below.
    }
    final matched = pickVoice(voices, male: male);
    final voice = matched ?? pickVoice(voices, male: null);
    // Android's default voice may send the text to an online service, so require a known offline one.
    // Apple's built-in voices always run on the phone.
    if (voice == null && defaultTargetPlatform == TargetPlatform.android) {
      unavailable = true;
      return false;
    }
    if (voice != null && await _tts.setVoice(voice) != 1 && defaultTargetPlatform == TargetPlatform.android) {
      unavailable = true; // otherwise the default, possibly online, voice would speak
      return false;
    }
    unavailable = false;
    // No voice of that gender: shift the pitch so the choice is still audible.
    await _tts.setPitch(matched != null ? 1.0 : (male ? 0.75 : 1.1));
    return true;
  }

  @override
  Future<void> say(String text, {required bool male}) async {
    final words = speakable(text);
    if (words.isEmpty) return;
    if (!await _use(male)) {
      _ready = null; // look again next time, a voice may have been installed
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      // Speech recognition changes the audio session; restore loudspeaker output.
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playAndRecord, [
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
        IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
      ]);
    }
    await _tts.speak(words);
  }

  @override
  Future<void> stop() async => _tts.stop();
}
