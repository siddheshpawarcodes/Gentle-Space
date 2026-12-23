import 'package:flutter/material.dart';

import '../domain/session.dart';
import '../domain/wellbeing.dart';
import 'theme.dart';
import 'widgets/common.dart';
import 'widgets/scenery.dart';
import 'widgets/therapist_avatar.dart';

const _tips = [
  'Drink a glass of water, slowly.',
  'Step outside for five minutes and notice the sky.',
  'Send a short message to someone you like.',
  'Stretch your neck and shoulders for one minute.',
  'Write down one thing that went well.',
  'Put your phone away 30 minutes before sleep.',
  'Do one small task you have been putting off.',
];

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Daily overview: the two companions, mood and a suggestion.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.profile, required this.openTab, required this.breathe});

  final WellbeingRepository profile;
  final ValueChanged<int> openTab;
  final VoidCallback breathe;

  Future<void> _meet(bool male) async {
    await profile.setMale(male);
    openTab(1);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : (now.hour < 17 ? 'Good afternoon' : 'Good evening');
    final mood = profile.moodOn(now);
    final suggestion = mood != null && mood <= 2
        ? 'Today sounds hard. Be gentle with yourself: try one minute of slow breathing, or talk it through.'
        : _tips[now.difference(DateTime(now.year)).inDays % _tips.length];
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        Text('${_days[now.weekday - 1]}, ${now.day} ${_months[now.month - 1]}', style: text.bodyMedium),
        Text(
          profile.name.isEmpty ? greeting : '$greeting, ${profile.name}',
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        GlassCard(
          child: Column(
            children: [
              Text('Who would you like to talk with?', style: text.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final male in [true, false])
                    Expanded(
                      child: Tooltip(
                        message: 'Meet ${companionName(male)}',
                        child: InkResponse(
                          onTap: () => _meet(male),
                          child: Column(
                            children: [
                              LayoutBuilder(
                                builder: (context, box) =>
                                    TherapistAvatar(male: male, size: box.maxWidth.clamp(0, 170)),
                              ),
                              Text(companionName(male), style: text.titleMedium),
                              Text(male ? 'Male voice' : 'Female voice'),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        MoodPicker(profile),
        GlassCard(
          tint: sand,
          child: Row(
            children: [
              const Icon(Icons.wb_sunny_outlined, color: teal),
              const SizedBox(width: 14),
              Expanded(child: Text(suggestion, style: text.bodyLarge)),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(child: _tile(Icons.air, 'Breathe for a minute', breathe)),
            const SizedBox(width: 12),
            Expanded(child: _tile(Icons.edit_note, 'Write in your journal', () => openTab(3))),
          ],
        ),
      ],
    );
  }

  Widget _tile(IconData icon, String label, VoidCallback onTap) => GlassCard(
    onTap: onTap,
    child: Column(
      children: [
        Icon(icon, size: 32, color: teal),
        const SizedBox(height: 8),
        Text(label, textAlign: TextAlign.center, maxLines: 2),
      ],
    ),
  );
}
