import 'package:flutter/material.dart';

import '../domain/conversation.dart';
import '../domain/crisis.dart';
import '../domain/session.dart';
import '../domain/services.dart';
import 'app.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/therapist_avatar.dart';

/// Voice-to-voice with the animated therapist: tap them once and just talk.
class TherapyScreen extends StatefulWidget {
  const TherapyScreen({super.key, required this.model, required this.services, this.active = true});

  final TherapistModel model;
  final AppServices services;
  final bool active; // false while another tab or the help dialog is showing

  @override
  State<TherapyScreen> createState() => _TherapyScreenState();
}

class _TherapyScreenState extends State<TherapyScreen> {
  late final Conversation _talk = Conversation(
    model: widget.model,
    recognizer: widget.services.recognizer,
    voice: widget.services.voice,
    profile: widget.services.profile,
    onChange: () {
      if (!mounted) return;
      // A conversation by voice has no touches, so the screen would otherwise switch off.
      final busy = _talk.phase != TalkPhase.idle;
      if (busy != _awake) widget.services.device.keepAwake(_awake = busy);
      setState(() {});
    },
  );
  var _awake = false;
  final _input = TextEditingController();
  late final _lifecycle = AppLifecycleListener(onHide: () => _talk.halt()); // never keep the mic open unseen

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void didUpdateWidget(TherapyScreen old) {
    super.didUpdateWidget(old);
    if (old.active && !widget.active) _talk.halt();
    if (widget.active) _talk.refreshOpening();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    if (_awake) widget.services.device.keepAwake(false);
    _talk.dispose();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    _talk.send(text);
  }

  String? get _notice => switch (_talk.notice) {
    null => null,
    TalkNotice.offlineSpeechMissing =>
      'Your privacy first: this phone cannot turn speech into text offline (Android 12 or newer is needed), '
          'so the microphone stays off. Please type instead.',
    TalkNotice.microphoneDenied => 'Please allow microphone and speech recognition in Settings, or type below.',
    TalkNotice.listenFailed =>
      "I couldn't listen. Check that offline English speech recognition is installed on your phone, or type below.",
    TalkNotice.replyFailed => 'Sorry, I had trouble replying. Please try again.',
    TalkNotice.noOfflineVoice =>
      'No offline voice is installed, so replies are shown as text. See Profile, softer voices.',
  };

  @override
  Widget build(BuildContext context) {
    final male = widget.services.profile.male;
    final phase = _talk.phase;
    final action = switch (phase) {
      TalkPhase.idle => 'Talk',
      TalkPhase.listening => 'Done speaking',
      _ => 'Interrupt',
    };
    final label = switch (phase) {
      TalkPhase.idle => 'Tap ${companionName(male)} and just talk',
      TalkPhase.listening => _talk.heard.isEmpty ? 'I am listening…' : _talk.heard,
      TalkPhase.thinking => 'Taking a moment…',
      TalkPhase.speaking => 'Tap to interrupt and speak',
    };
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxHeight < 420; // keyboard open on a small phone
        final stage = (box.maxHeight * (_talk.messages.length < 2 ? 0.4 : 0.32)).clamp(120.0, 330.0);
        final notice = _notice;
        return Column(
          children: [
            if (!compact) ...[
              TherapistPicker(male: male, onChanged: _talk.chooseTherapist),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                height: stage,
                child: Stack(
                  children: [
                    Center(
                      child: Tooltip(
                        message: action,
                        child: Semantics(
                          button: true,
                          child: GestureDetector(
                            onTap: () => phase == TalkPhase.listening ? _talk.finish() : _talk.talk(),
                            child: LayoutBuilder(
                              builder: (context, area) => TherapistAvatar(
                                male: male,
                                phase: phase,
                                size: area.biggest.shortestSide,
                                words: widget.services.voice.words,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (phase != TalkPhase.idle)
                      Positioned(
                        right: 12,
                        bottom: 0,
                        child: FilledButton.tonal(onPressed: _talk.halt, child: const Text('End')),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
              ),
            ],
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: _talk.messages.length,
                itemBuilder: (context, i) => _bubble(_talk.messages[_talk.messages.length - 1 - i]),
              ),
            ),
            if (notice != null && !compact)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 64),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    notice,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: TextField(
                controller: _input,
                enableIMEPersonalizedLearning: false,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Or type here',
                  suffixIcon: IconButton(tooltip: 'Send', icon: const Icon(Icons.send), onPressed: _send),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _bubble(ChatLine line) => Align(
    alignment: line.mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(maxWidth: 320),
      decoration: BoxDecoration(
        color: line.mine ? teal : white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: teal.withValues(alpha: 0.2)),
      ),
      child: line.text == crisisReply
          ? Column(
              children: [
                const Text(crisisReply),
                TextButton(
                  onPressed: () => showCrisisHelp(context, widget.services.device),
                  child: const Text('Call for help'),
                ),
              ],
            )
          : Text(line.text.isEmpty ? '…' : line.text, style: TextStyle(color: line.mine ? white : navy)),
    ),
  );
}
