import 'package:flutter/material.dart';

import '../domain/services.dart';
import '../domain/wellbeing.dart';
import 'widgets/common.dart';
import 'widgets/scenery.dart';

const privacyText =
    'Your journal, moods and name stay on this phone and are left out of cloud backup. Conversations are not '
    'saved at all.\n\nSpeech is turned into text on the phone. If your phone cannot do that offline, the '
    'microphone stays off.\n\nThe only internet use is the one-time model download from huggingface.co.\n\n'
    'There is no account, no advertising and no tracking.\n\nThis app has no lock of its own: anyone who can '
    'open your phone can open it.';

/// Personal details, preferences and privacy.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.profile, required this.voice, required this.onErased});

  final WellbeingRepository profile;
  final SpeechSynthesizer voice;
  final VoidCallback onErased;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      const SectionTitle('About you'),
      TextFormField(
        initialValue: profile.name,
        enableIMEPersonalizedLearning: false,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(labelText: 'What should Sage call you?'),
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onChanged: profile.setName,
      ),
      const SectionTitle('Your therapist'),
      TherapistPicker(
        male: profile.male,
        onChanged: (male) async {
          await voice.stop();
          await profile.setMale(male);
          await voice.say("Hello. I'm here with you.", male: male);
        },
      ),
      GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          leading: const Icon(Icons.record_voice_over),
          title: const Text('Get softer voices, free'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showVoiceTip(context),
        ),
      ),
      const SectionTitle('Privacy'),
      const GlassCard(child: Text(privacyText)),
      GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          leading: const Icon(Icons.delete_forever),
          title: const Text('Delete all my data'),
          subtitle: const Text('Journal, moods, name and this conversation'),
          onTap: () async {
            if (!await confirm(context, 'Delete all your data?', 'Delete all')) return;
            await profile.erase();
            onErased();
          },
        ),
      ),
    ],
  );
}
