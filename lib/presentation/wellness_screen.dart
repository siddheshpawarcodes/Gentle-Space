import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/conversation.dart';
import '../domain/session.dart';
import '../domain/wellbeing.dart';
import 'app.dart';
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
  const WellnessScreen({super.key, required this.services, required this.breathe});

  final AppServices services;
  final VoidCallback breathe;

  @override
  Widget build(BuildContext context) {
    final profile = services.profile;
    final now = DateTime.now();
    final week = [for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i, 12)];
    final done = profile.careOn(now);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        MoodPicker(profile),
        if (profile.sessionsDone > 0) ..._sessions(),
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
                builder: (_) => MeditationScreen(title: m.key, lines: m.value, services: services),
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

  List<Widget> _sessions() {
    final profile = services.profile;
    final plan = planByFocus(profile.focus);
    return [
      const SectionTitle('Things you are trying'),
      GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            for (final s in plan.sessions.take(profile.sessionsDone))
              ListTile(
                leading: const Icon(Icons.spa_outlined, color: teal),
                title: Text('${s.title[0].toUpperCase()}${s.title.substring(1)}'),
                subtitle: Text('${s.task[0].toUpperCase()}${s.task.substring(1)}.'),
              ),
          ],
        ),
      ),
    ];
  }

  Widget _practice(IconData icon, String title, VoidCallback onTap) => GlassCard(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: teal),
        const SizedBox(width: 14),
        Expanded(child: Text(title)),
        const Icon(Icons.play_circle_fill, size: 32, color: teal),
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
              color: score == null ? navy.withValues(alpha: 0.12) : teal,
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
  const BreathingScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen> {
  static const _phases = ['Breathe in', 'Hold', 'Breathe out', 'Hold'];
  var _step = 0;
  Timer? _timer;
  late final _lifecycle = AppLifecycleListener(onHide: _pause, onShow: _start);

  bool get _male => widget.services.profile.male;

  void _start() {
    _pause();
    widget.services.device.keepAwake(true);
    widget.services.voice.say(_phases[_step % 4], male: _male);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      setState(() => _step++);
      widget.services.voice.say(_phases[_step % 4], male: _male);
    });
  }

  void _pause() {
    _timer?.cancel();
    widget.services.voice.stop();
    widget.services.device.keepAwake(false);
  }

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _pause();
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
                    color: teal.withValues(alpha: 0.18),
                    border: Border.all(color: teal, width: 2),
                  ),
                  child: LayoutBuilder(
                    builder: (context, box) => TherapistAvatar(male: _male, size: box.biggest.shortestSide),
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
  const MeditationScreen({super.key, required this.title, required this.lines, required this.services});

  final String title;
  final List<String> lines;
  final AppServices services;

  @override
  State<MeditationScreen> createState() => _MeditationScreenState();
}

class _MeditationScreenState extends State<MeditationScreen> {
  var _line = 0;
  var _finished = false;
  var _speaking = false;
  Timer? _pause;
  var _run = 0; // bumping it abandons the line being read
  late final _lifecycle = AppLifecycleListener(onHide: _stop, onShow: _play);

  bool get _male => widget.services.profile.male;

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _play();
  }

  Future<void> _play() async {
    if (_finished) return;
    _pause?.cancel();
    final run = ++_run;
    widget.services.device.keepAwake(true);
    setState(() => _speaking = true);
    await widget.services.voice.say(widget.lines[_line], male: _male);
    if (!mounted || run != _run) return;
    setState(() => _speaking = false);
    _pause = Timer(const Duration(seconds: 8), () {
      if (_line == widget.lines.length - 1) {
        setState(() => _finished = true);
        widget.services.device.keepAwake(false);
      } else {
        setState(() => _line++);
        _play();
      }
    });
  }

  void _stop() {
    _run++;
    _pause?.cancel();
    widget.services.voice.stop();
    widget.services.device.keepAwake(false);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stop();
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
            TherapistAvatar(
              male: _male,
              size: 240,
              phase: _speaking ? TalkPhase.speaking : TalkPhase.idle,
              words: widget.services.voice.words,
            ),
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
