import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/conversation.dart';
import '../domain/services.dart';
import '../domain/wellbeing.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/scenery.dart';
import 'widgets/therapist_avatar.dart';

const _habits = ['Drank water', 'Moved my body', 'Spent time outside', 'Talked to someone', 'Rested without a screen'];

const _meditations = {
  'Calm in two minutes': [
    'Sit comfortably and let your shoulders drop.',
    'Breathe in gently through your nose.',
    'And breathe out, a little slower than you breathed in.',
    'Notice where your body touches the chair or the floor.',
    'If a thought comes, let it pass like a cloud.',
    'Breathe in calm. Breathe out what you do not need.',
    'When you are ready, gently come back.',
  ],
  'Grounding, five senses': [
    'Look around and find five things you can see.',
    'Now notice four things you can feel.',
    'Listen for three things you can hear.',
    'Find two things you can smell.',
    'And notice one thing you can taste.',
    'You are here, and this moment is enough.',
  ],
  'Before sleep': [
    'Lie back and close your eyes.',
    'Let your forehead and jaw become soft.',
    'Let your arms grow heavy.',
    'Let your legs grow heavy.',
    'Nothing needs solving tonight.',
    'Breathe slowly, and let yourself rest.',
  ],
};

/// Mood history, meditation and self-care.
class WellnessScreen extends StatelessWidget {
  const WellnessScreen({super.key, required this.profile, required this.voice, required this.breathe});

  final WellbeingRepository profile;
  final SpeechSynthesizer voice;
  final VoidCallback breathe;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final week = [for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i, 12)];
    final done = profile.careOn(now);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        MoodPicker(profile),
        const SectionTitle('Your last 7 days'),
        GlassCard(
          child: SizedBox(
            height: 112,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [for (final day in week) _bar(day, profile.moodOn(day))],
            ),
          ),
        ),
        const SectionTitle('Breathe and meditate'),
        _practice(Icons.air, 'Box breathing', breathe),
        for (final m in _meditations.entries)
          _practice(
            Icons.self_improvement,
            m.key,
            () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => MeditationScreen(title: m.key, lines: m.value, voice: voice, male: profile.male),
              ),
            ),
          ),
        const SectionTitle('Self-care today'),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final habit in _habits)
                CheckboxListTile(
                  value: done.contains(habit),
                  title: Text(habit),
                  onChanged: (_) => profile.toggleCare(habit),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _practice(IconData icon, String title, VoidCallback onTap) => GlassCard(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: seafoam),
        const SizedBox(width: 14),
        Expanded(child: Text(title)),
        const Icon(Icons.play_circle_fill, size: 32, color: sand),
      ],
    ),
  );

  Widget _bar(DateTime day, int? score) => Semantics(
    label: '${dayKey(day)}: ${score == null ? 'no mood saved' : moodLabels[score - 1]}',
    excludeSemantics: true,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: score == null ? 4 : score * 16),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, height, _) => Container(
            width: 22,
            height: height,
            decoration: BoxDecoration(
              color: score == null ? white.withValues(alpha: 0.3) : seafoam,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('MTWTFSS'[day.weekday - 1]),
      ],
    ),
  );
}

/// Four counts in, hold, out, hold, with spoken cues.
class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key, required this.voice, required this.male});

  final SpeechSynthesizer voice;
  final bool male;

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen> {
  static const _phases = ['Breathe in', 'Hold', 'Breathe out', 'Hold'];
  var _step = 0;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    widget.voice.say(_phases[0], male: widget.male);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      setState(() => _step++);
      widget.voice.say(_phases[_step % 4], male: widget.male);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    widget.voice.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = _step % 4;
    final full = phase < 2; // grows breathing in, shrinks breathing out
    return SceneScaffold(
      appBar: AppBar(title: const Text('Box breathing')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 280,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(seconds: 4),
                  curve: Curves.easeInOut,
                  width: full ? 280 : 160,
                  height: full ? 280 : 160,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: seafoam.withValues(alpha: 0.22),
                    border: Border.all(color: seafoam.withValues(alpha: 0.8), width: 2),
                  ),
                  child: LayoutBuilder(
                    builder: (context, box) => TherapistAvatar(male: widget.male, size: box.biggest.shortestSide),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: Text(_phases[phase], key: ValueKey(_step), style: Theme.of(context).textTheme.headlineMedium),
            ),
          ],
        ),
      ),
    );
  }
}

class MeditationScreen extends StatefulWidget {
  const MeditationScreen({
    super.key,
    required this.title,
    required this.lines,
    required this.voice,
    required this.male,
  });

  final String title;
  final List<String> lines;
  final SpeechSynthesizer voice;
  final bool male;

  @override
  State<MeditationScreen> createState() => _MeditationScreenState();
}

class _MeditationScreenState extends State<MeditationScreen> {
  var _line = 0;
  var _finished = false;
  var _speaking = false;
  Timer? _pause;

  @override
  void initState() {
    super.initState();
    _play();
  }

  Future<void> _play() async {
    setState(() => _speaking = true);
    await widget.voice.say(widget.lines[_line], male: widget.male);
    if (!mounted) return;
    setState(() => _speaking = false);
    _pause = Timer(const Duration(seconds: 8), () {
      if (_line == widget.lines.length - 1) {
        setState(() => _finished = true);
      } else {
        setState(() => _line++);
        _play();
      }
    });
  }

  @override
  void dispose() {
    _pause?.cancel();
    widget.voice.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SceneScaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TherapistAvatar(male: widget.male, size: 240, phase: _speaking ? TalkPhase.speaking : TalkPhase.idle),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 900),
              child: GlassCard(
                key: ValueKey(_finished ? -1 : _line),
                padding: const EdgeInsets.all(20),
                child: Text(
                  _finished ? 'Well done.' : widget.lines[_line],
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(_finished ? 'Done' : 'Stop')),
          ],
        ),
      ),
    ),
  );
}
