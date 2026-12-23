/// What the conversation needs from the phone. The data layer provides these.
library;

abstract interface class TherapistModel {
  Stream<String> reply(String text);
  Future<void> stop();

  /// Drops everything said so far.
  Future<void> forget();

  /// Frees the memory the model holds.
  Future<void> close();
}

abstract interface class ModelProvider {
  Future<bool> isDownloaded();

  /// Downloads on first use, then loads into memory.
  Future<TherapistModel> load(void Function(int percent) onProgress);

  /// Deletes the downloaded model to free space.
  Future<void> remove();
}

abstract interface class SpeechSynthesizer {
  /// True once we know there is no offline voice; we then stay silent.
  bool get unavailable;

  /// Fires as each word is spoken, so a face can move with the voice.
  Stream<void> get words;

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

  /// Ends the turn now, keeping what was heard.
  Future<void> finish();

  Future<void> cancel();
}

/// Small things only the phone itself can do.
abstract interface class DeviceActions {
  /// Opens the dialler with [number] filled in.
  Future<void> dial(String number);
  Future<void> keepAwake(bool on);

  /// Hands [text] to the share sheet, so the person chooses where it goes.
  Future<void> share(String text);

  /// Whether the phone has a screen lock we can ask for.
  Future<bool> canLock();
  Future<bool> unlock();
}
