import 'package:speech_to_text/speech_to_text.dart';

import '../domain/services.dart';
import 'device_privacy.dart';

/// The phone's own recogniser, used only when it can work offline.
class DeviceSpeechRecognizer implements SpeechRecognizer {
  final _stt = SpeechToText();

  @override
  Future<ListenFailure?> listen({
    required bool Function() isCancelled,
    required void Function() onListening,
    required void Function(String words) onWords,
    required void Function() onDone,
    required void Function() onSilence,
    required void Function() onError,
  }) async {
    if (!await onDeviceSpeech()) return ListenFailure.offlineUnavailable;
    if (isCancelled()) return null;
    final ready = await _stt.initialize();
    if (isCancelled()) return null;
    if (!ready) return ListenFailure.notAllowed;
    // Set on every turn: the plugin is a singleton and keeps the first callbacks given to initialize().
    _stt.statusListener = (status) {
      if (status != 'done') return;
      _stt.cancel(); // the plugin leaves its pause timer running, which could cut the next turn short
      onDone();
    };
    _stt.errorListener = (error) {
      final quiet = error.errorMsg == 'error_no_match' || error.errorMsg == 'error_speech_timeout';
      quiet ? onSilence() : onError();
    };
    onListening();
    try {
      await _stt.listen(
        onResult: (result) => onWords(result.recognizedWords),
        listenOptions: SpeechListenOptions(
          onDevice: true, // audio stays on the phone
          listenMode: ListenMode.dictation,
          pauseFor: const Duration(seconds: 4),
          listenFor: const Duration(minutes: 1),
          cancelOnError: true,
          autoPunctuation: true,
        ),
      );
    } on Exception {
      return ListenFailure.failed;
    }
    return null;
  }

  @override
  Future<void> finish() => _stt.stop();

  @override
  Future<void> cancel() => _stt.cancel();
}
