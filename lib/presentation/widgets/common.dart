import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../domain/crisis.dart';
import '../../domain/services.dart';
import '../../domain/session.dart';
import '../../domain/wellbeing.dart';
import '../theme.dart';
import 'scenery.dart';
import 'therapist_avatar.dart';

Future<void> showInfo(BuildContext context, String title, String body) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title),
    content: SingleChildScrollView(child: SelectableText(body)),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
  ),
);

const _helplines = [
  ('Emergency, 112', '112'),
  ('Tele-MANAS (India), 14416', '14416'),
  ('988 (US and Canada)', '988'),
  ('Samaritans (UK, Ireland), 116 123', '116123'),
];

/// The words of the crisis reply, with a button that dials each number.
Future<void> showCrisisHelp(BuildContext context, DeviceActions device) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Need help now?'),
    content: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SelectableText(crisisReply),
          const SizedBox(height: 12),
          for (final (name, number) in _helplines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: OutlinedButton.icon(
                onPressed: () => device.dial(number),
                icon: const Icon(Icons.call),
                label: Text('Call $name'),
              ),
            ),
        ],
      ),
    ),
    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
  ),
);

void showVoiceTip(BuildContext context) => showInfo(
  context,
  'A softer voice, free',
  defaultTargetPlatform == TargetPlatform.iOS
      ? 'Open Settings, then Accessibility, Read & Speak (or Spoken Content), Voices, English. '
            'Download a voice marked Enhanced or Premium, then close and reopen this app.'
      : 'Open Settings and search for "Text-to-speech output". Open the Google engine settings, Install voice '
            'data, English, and download the voices. To talk, also download English under "Offline speech '
            'recognition". Then close and reopen this app.',
);

Future<bool> confirm(BuildContext context, String title, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    ) ??
    false;

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 18, 6, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
  );
}

/// Choose Sage or Mira, shown with their faces.
class TherapistPicker extends StatelessWidget {
  const TherapistPicker({super.key, required this.male, required this.onChanged});

  final bool male;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (final option in [true, false])
        Padding(
          padding: const EdgeInsets.all(4),
          child: Semantics(
            selected: option == male,
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () => onChanged(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 4),
                decoration: BoxDecoration(
                  color: option == male ? teal : white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: teal.withValues(alpha: option == male ? 1 : 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TherapistAvatar(male: option, size: 40, animate: false),
                    const SizedBox(width: 8),
                    Text(companionName(option), style: TextStyle(color: option == male ? white : navy)),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

const _moodIcons = [
  Icons.sentiment_very_dissatisfied,
  Icons.sentiment_dissatisfied,
  Icons.sentiment_neutral,
  Icons.sentiment_satisfied,
  Icons.sentiment_very_satisfied,
];

class MoodPicker extends StatelessWidget {
  const MoodPicker(this.profile, {super.key});

  final WellbeingRepository profile;

  @override
  Widget build(BuildContext context) {
    final today = profile.moodOn(DateTime.now());
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Text('How are you today?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < 5; i++)
                AnimatedScale(
                  scale: today == i + 1 ? 1.2 : 1,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  child: IconButton(
                    tooltip: moodLabels[i],
                    iconSize: 32,
                    isSelected: today == i + 1,
                    style: IconButton.styleFrom(foregroundColor: navy, backgroundColor: today == i + 1 ? sand : null),
                    icon: Icon(_moodIcons[i]),
                    onPressed: () => profile.setMood(i + 1),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
