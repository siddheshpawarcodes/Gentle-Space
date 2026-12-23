import 'crisis.dart';
import 'services.dart';
import 'session.dart';
import 'speech_text.dart';
import 'wellbeing.dart';

enum TalkPhase { idle, listening, thinking, speaking }

enum TalkNotice { offlineSpeechMissing, microphoneDenied, listenFailed, replyFailed, noOfflineVoice }

typedef ChatLine = ({bool mine, String text});

const safetyQuestion =
    'When things feel this heavy, some people have thoughts of not wanting to be here. Has that been happening for you?';
const helpOffer =
    'Would you like to try something that might help when this comes up, or would you rather keep talking?';

/// The conversation: tap once, then talk back and forth hands-free.
class Conversation {
  Conversation({
    required this.model,
    required this.recognizer,
    required this.voice,
    required this.profile,
    required this.onChange,
  }) {
    _earlier = List.of(profile.history);
    messages.add((mine: false, text: _opening())); // the companion speaks first
  }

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
  bool? _introducedAs; // which companion the model was last told it is
  var _turn = 0; // bumping it cancels whatever is in flight
  var _greeted = false; // the opening has been said aloud
  var _disposed = false;

  late final List<String> _earlier; // what they had told us before this visit

  // This visit only.
  final _said = <String>[]; // what they shared, in order
  var _offered = false;
  var _awaitingChoice = false;
  var _screened = false;
  var _awaitingSafety = false;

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

  String _opening() {
    final last = profile.history.lastOrNull;
    if (profile.sessionsDone > 0) {
      final task = planByFocus(profile.focus).sessions[profile.sessionsDone - 1].task;
      return 'Welcome back. Last time we talked about trying to $task. '
          'How did that go? Or is something else on your mind today?';
    }
    if (last != null) {
      return 'Welcome back. Last time you told me: "$last" '
          'Has anything happened with that, or is something else on your mind?';
    }
    return "Hi, I'm ${companionName(profile.male)}. I'm glad you're here, and there's no rush. "
        "What's been on your mind?";
  }

  /// The other companion may have been picked before anything was said.
  void refreshOpening() {
    if (messages.length == 1) messages[0] = (mine: false, text: _opening());
  }

  /// Start talking, or interrupt the reply and speak.
  Future<void> talk() async {
    if (phase != TalkPhase.idle) await halt();
    _handsFree = true;
    _quiet = 0;
    if (!_greeted && messages.length == 1) {
      _greeted = true;
      final turn = _turn;
      _show(TalkPhase.speaking);
      await _say(messages.first.text);
      if (turn != _turn) return;
    }
    await _listen();
  }

  /// Done speaking: send what was heard instead of throwing it away.
  Future<void> finish() => heard.trim().isEmpty ? halt() : recognizer.finish();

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
    await voice.stop(); // or the microphone hears the reply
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
    refreshOpening();
    await _say("Hello, I'm ${companionName(male)}. I'm here with you.");
    _show(TalkPhase.idle, _voiceNotice);
  }

  /// Background for the model, only kept in its memory.
  String _context() {
    final name = profile.name;
    final mood = profile.moodOn(DateTime.now());
    final fresh = _introducedAs != profile.male;
    final earlier = _earlier.reversed.take(3).join('; ');
    final facts = [
      if (fresh) 'Your name is ${companionName(profile.male)}.',
      if (fresh && name.isNotEmpty) 'Their name is $name.',
      if (fresh && mood != null) 'Today their mood is ${moodLabels[mood - 1].toLowerCase()}.',
      if (fresh && earlier.isNotEmpty) 'Earlier they told you: $earlier',
      if (_hadCrisis) 'They spoke about being in danger. Stay gentle and encourage real help.',
    ];
    _introducedAs = profile.male;
    return facts.isEmpty ? '' : '(${facts.join(' ')}) ';
  }

  /// Which exercise would come next for what they have shared, or null when that set is finished.
  (Plan, int)? _nextExercise() {
    final plan = planFor([..._said, ...profile.history.reversed]);
    final index = plan.focus == profile.focus ? profile.sessionsDone : 0;
    return index < plan.sessions.length ? (plan, index) : null;
  }

  Future<void> _speakLines(int turn, List<String> lines) async {
    _show(TalkPhase.speaking);
    for (final line in lines) {
      if (turn == _turn) await _say(line);
    }
    if (turn == _turn) _show(TalkPhase.idle, _voiceNotice);
  }

  Future<void> _respond(String text) async {
    final turn = ++_turn;
    final answer = text.trim();
    messages.add((mine: true, text: answer));
    _show(TalkPhase.thinking);

    final safetyAnswer = _awaitingSafety;
    final choosing = _awaitingChoice;
    _awaitingSafety = _awaitingChoice = false;

    // Checked before the model: it must never be the only safety net.
    if (isCrisis(answer) || (safetyAnswer && affirms(answer))) {
      _hadCrisis = true;
      _handsFree = false; // give them time to read the numbers
      messages.add((mine: false, text: crisisReply));
      await _speakLines(turn, [crisisReply]);
      return;
    }

    if (substantive(answer)) {
      _said.add(answer);
      // One line a visit, so next time can pick up where this one began.
      if (_said.length == 1) await profile.addHistory(answer.length > 160 ? '${answer.substring(0, 160)}…' : answer);
    }

    // Only when they asked, or said yes to being asked.
    final asks = asksForHelp(answer);
    final understood = _said.length >= 2;
    final exercise = _nextExercise();
    if (exercise != null && ((choosing && accepts(answer)) || (asks && understood))) {
      final (plan, index) = exercise;
      final script = sessionScript(plan, index);
      _offered = true;
      messages.add((mine: false, text: script));
      await profile.completeSession(plan.focus);
      await _speakLines(turn, [script]);
      if (turn == _turn && _handsFree) await _listen();
      return;
    }

    // Sometimes the app asks the question itself; then the model only connects.
    String? ownQuestion;
    if (!_screened && soundsDespairing(answer)) {
      ownQuestion = safetyQuestion;
      _screened = _awaitingSafety = true;
    } else if (!_offered && !asks && _said.length >= 6 && exercise != null) {
      ownQuestion = helpOffer;
      _offered = _awaitingChoice = true;
    }

    final hint = asks
        ? 'They want help. Understand first: ask one question about what happens for them.'
        : choosing
        ? 'They would rather keep talking. Just listen.'
        : 'Answer warmly in your own everyday words, without starting with "It sounds like". '
              'Then at most one question about their situation. No advice or explanations.';
    final prompt = '${_context()}($hint) $answer';

    final at = messages.length;
    messages.add((mine: false, text: ''));
    _changed();
    var reply = '';
    var sentences = 0;
    var complete = false;
    var speech = Future<void>.value();
    void queue(String sentence) {
      speech = speech.then((_) async {
        if (turn != _turn) return;
        _show(TalkPhase.speaking);
        await _say(sentence);
      });
    }

    // Keeps the reply short and to a single question, whatever the model writes.
    void keep(String raw) {
      final sentence = speakable(raw);
      final question = sentence.endsWith('?');
      if (complete || sentence.isEmpty || (question && ownQuestion != null)) return;
      reply = reply.isEmpty ? sentence : '$reply $sentence';
      messages[at] = (mine: false, text: reply);
      _changed();
      queue(sentence);
      complete = question || ++sentences >= 3;
    }

    try {
      var pending = '';
      await for (final token in model.reply(prompt)) {
        if (turn != _turn) break;
        pending += token;
        for (var next = takeSentence(pending); next != null; next = takeSentence(pending)) {
          keep(next.$1);
          pending = next.$2;
        }
        if (complete) {
          await model.stop();
          break;
        }
      }
      if (turn == _turn) keep(pending.trim());
    } catch (_) {
      // Not logged: error text can quote what was said.
      if (turn != _turn) return;
      if (ownQuestion == null && reply.isEmpty) {
        messages.removeAt(at);
        _handsFree = false;
        _show(TalkPhase.idle, TalkNotice.replyFailed);
        return;
      }
    }
    if (turn != _turn) {
      if (reply.isEmpty && at < messages.length) messages.removeAt(at); // interrupted before a word was said
      _changed();
      return;
    }
    if (reply.isEmpty) keep("I'm listening.");
    if (ownQuestion != null) {
      reply = '$reply $ownQuestion';
      messages[at] = (mine: false, text: reply);
      _changed();
      queue(ownQuestion);
    }
    try {
      await speech;
    } catch (_) {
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
