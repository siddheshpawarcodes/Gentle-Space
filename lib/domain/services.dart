/// What the conversation needs from the phone. The data layer provides these.
library;

abstract interface class TherapistModel {
  Stream<String> reply(String text);
  Future<void> stop();

  /// Drops everything said so far.
  Future<void> forget();
}

abstract interface class ModelProvider {
  Future<bool> isDownloaded();

  /// Downloads on first use, then loads into memory.
  Future<TherapistModel> load(void Function(int percent) onProgress);
}

abstract interface class SpeechSynthesizer {
  /// True once we know there is no offline voice; we then stay silent.
  bool get unavailable;

  Future<void> say(String text, {required bool male});
  Future<void> stop();
}

enum ListenFailure { offlineUnavailable, notAllowed, failed }

/// Speech to text that never leaves the phone.
abstract interface class SpeechRecognizer {
  /// Starts one turn. Returns why it could not start, or null.
  /// [isCancelled] is checked after each wait, so a halted turn never opens the microphone.
  Future<ListenFailure?> listen({
    required bool Function() isCancelled,
    required void Function() onListening,
    required void Function(String words) onWords,
    required void Function() onDone,
    required void Function() onSilence,
    required void Function() onError,
  });

  Future<void> cancel();
}
