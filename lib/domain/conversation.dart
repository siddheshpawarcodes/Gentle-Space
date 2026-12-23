import 'crisis.dart';
import 'services.dart';
import 'speech_text.dart';
import 'wellbeing.dart';

enum TalkPhase { idle, listening, thinking, speaking }

enum TalkNotice { offlineSpeechMissing, microphoneDenied, listenFailed, replyFailed, noOfflineVoice }

typedef ChatLine = ({bool mine, String text});

/// The therapy conversation: tap once, then talk back and forth hands-free.
class Conversation {
  Conversation({
    required this.model,
    required this.recognizer,
    required this.voice,
    required this.profile,
    required this.onChange,
  });

  final TherapistModel model;
  final SpeechRecognizer recognizer;
  final SpeechSynthesizer voice;
  final WellbeingRepository profile;
  final void Function() onChange;

  final messages = <ChatLine>[];
  var phase = TalkPhase.idle;
  var heard = '';
  TalkNotice? notice;

  var _handsFree = false; // keep listening after each reply
  var _quiet = 0; // silent rounds in a row
  var _hadCrisis = false;
  var _introduced = false;
  var _turn = 0; // bumping it cancels whatever is in flight
  var _disposed = false;

  void _changed() {
    if (!_disposed) onChange();
  }

  void _show(TalkPhase next, [TalkNotice? problem]) {
    phase = next;
    notice = problem;
    _changed();
  }

  Future<void> _say(String text) => voice.say(text, male: profile.male);

  TalkNotice? get _voiceNotice => voice.unavailable ? TalkNotice.noOfflineVoice : null;

  /// Start talking, or interrupt the therapist and speak.
  Future<void> talk() async {
    if (phase != TalkPhase.idle) await halt();
    _handsFree = true;
    _quiet = 0;
    await _listen();
  }

  Future<void> halt() {
    _show(TalkPhase.idle);
    return _stopEverything();
  }

  /// Leaving for good: stops the microphone without reporting back.
  void dispose() {
    _disposed = true;
    _stopEverything();
  }

  Future<void> _stopEverything() async {
    _turn++;
    _handsFree = false;
    await recognizer.cancel();
    await voice.stop();
    await model.stop();
  }

  /// Nothing was said: keep waiting a couple of rounds, people pause to think.
  Future<void> _silence() async {
    if (_handsFree && ++_quiet <= 2) {
      _show(TalkPhase.idle);
      final turn = _turn;
      // Let the last session's late status events land before starting another.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (turn == _turn && phase == TalkPhase.idle) await _listen();
    } else {
      _handsFree = false;
      _show(TalkPhase.idle);
    }
  }

  Future<void> _listen() async {
    final turn = _turn;
    bool listening() => turn == _turn && phase == TalkPhase.listening;
    await voice.stop(); // or the microphone hears the therapist
    final failure = await recognizer.listen(
      isCancelled: () => turn != _turn,
      onListening: () {
        heard = '';
        _show(TalkPhase.listening);
      },
      onWords: (words) {
        if (turn != _turn) return;
        heard = words;
        _changed();
      },
      onDone: () {
        if (!listening()) return;
        if (heard.trim().isEmpty) {
          _silence();
        } else {
          _quiet = 0;
          _respond(heard);
        }
      },
      onSilence: () {
        if (listening()) _silence();
      },
      onError: () {
        if (!listening()) return;
        _handsFree = false;
        _show(TalkPhase.idle, TalkNotice.listenFailed);
      },
    );
    if (failure == null || turn != _turn) return;
    _handsFree = false;
    _show(TalkPhase.idle, switch (failure) {
      ListenFailure.offlineUnavailable => TalkNotice.offlineSpeechMissing,
      ListenFailure.notAllowed => TalkNotice.microphoneDenied,
      ListenFailure.failed => TalkNotice.listenFailed,
    });
  }

  /// A typed message.
  Future<void> send(String text) async {
    if (text.trim().isEmpty) return;
    await halt();
    await _respond(text);
  }

  Future<void> chooseTherapist(bool male) async {
    await halt();
    await profile.setMale(male);
    await _say("Hello. I'm here with you.");
    _show(TalkPhase.idle, _voiceNotice);
  }

  /// What the model is told about the person, only kept in its memory.
  String _context() {
    final name = profile.name;
    final mood = profile.moodOn(DateTime.now());
    final facts = [
      if (!_introduced && name.isNotEmpty) 'My name is $name.',
      if (!_introduced && mood != null) 'Today my mood is ${moodLabels[mood - 1].toLowerCase()}.',
      if (_hadCrisis) 'Earlier I spoke about being in danger. Stay gentle and encourage real help.',
    ];
    _introduced = true;
    return facts.isEmpty ? '' : '(${facts.join(' ')}) ';
  }

  Future<void> _respond(String text) async {
    final turn = ++_turn;
    messages.add((mine: true, text: text.trim()));
    _show(TalkPhase.thinking);

    // Checked before the model: it must never be the only safety net.
    if (isCrisis(text)) {
      _hadCrisis = true;
      _handsFree = false; // give them time to read the numbers
      messages.add((mine: false, text: crisisReply));
      _show(TalkPhase.speaking);
      await _say(crisisReply);
      if (turn == _turn) _show(TalkPhase.idle, _voiceNotice);
      return;
    }

    final prompt = '${_context()}$text';
    final at = messages.length;
    messages.add((mine: false, text: ''));
    _changed();
    var full = '';
    var pending = '';
    var speech = Future<void>.value();
    void queue(String sentence) {
      speech = speech.then((_) async {
        if (turn != _turn) return;
        _show(TalkPhase.speaking);
        await _say(sentence);
      });
    }

    try {
      await for (final token in model.reply(prompt)) {
        if (turn != _turn) return;
        full += token;
        pending += token;
        messages[at] = (mine: false, text: full);
        _changed();
        for (var next = takeSentence(pending); next != null; next = takeSentence(pending)) {
          queue(next.$1);
          pending = next.$2;
        }
      }
      if (pending.trim().isNotEmpty) queue(pending);
      await speech;
    } catch (_) {
      // Not logged: error text can quote what was said.
      if (turn != _turn) return;
      _handsFree = false;
      _show(TalkPhase.idle, TalkNotice.replyFailed);
      return;
    }
    if (turn != _turn) return;
    _show(TalkPhase.idle, _voiceNotice);
    if (_handsFree) await _listen();
  }
}
