import 'package:flutter/material.dart';

import '../domain/wellbeing.dart';
import 'app.dart';
import 'widgets/common.dart';
import 'widgets/scenery.dart';

const privacyText =
    'Your journal, moods, name and a short line about what you came to talk about each visit stay on this phone '
    'and are left out of cloud backup. The rest of a conversation is not saved.\n\nSpeech is turned into text on '
    'the phone. If your phone cannot do that offline, the microphone stays off.\n\nThe only internet use is the '
    'one-time model download from huggingface.co.\n\nThere is no account, no advertising and no tracking.';

/// The journal as plain text, for the person to keep wherever they choose.
String journalCopy(List<JournalEntry> journal) =>
    [for (final e in journal) '${e.at.toIso8601String().substring(0, 10)}\n${e.text}'].join('\n\n');

/// Personal details, preferences and privacy.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.services, required this.onErased, this.onRemoveModel});

  final AppServices services;
  final VoidCallback onErased;
  final Future<void> Function()? onRemoveModel; // null until the model is loaded

  Widget _row(IconData icon, String title, VoidCallback onTap, [String? subtitle]) => GlassCard(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onTap,
    ),
  );

  Future<void> _lock(BuildContext context, bool on) async {
    final device = services.device;
    if (on && !await device.canLock()) {
      if (context.mounted) await showInfo(context, 'No screen lock', 'Set a screen lock on your phone first.');
      return;
    }
    // Proves it can be opened before it is ever needed.
    if (await device.unlock()) await services.profile.setLock(on);
  }

  @override
  Widget build(BuildContext context) {
    final profile = services.profile;
    final voice = services.voice;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionTitle('About you'),
        TextFormField(
          initialValue: profile.name,
          enableIMEPersonalizedLearning: false,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: 'What should we call you?'),
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          onChanged: profile.setName,
        ),
        const SectionTitle('Your companion'),
        TherapistPicker(
          male: profile.male,
          onChanged: (male) async {
            await voice.stop();
            await profile.setMale(male);
            await voice.say("Hello. I'm here with you.", male: male);
          },
        ),
        _row(Icons.record_voice_over, 'Get softer voices, free', () => showVoiceTip(context)),
        if (profile.history.isNotEmpty)
          _row(Icons.restart_alt, 'Start a new topic', () async {
            if (!await confirm(context, 'Forget what you have talked about?', 'Start again')) return;
            await profile.clearCase();
            onErased();
          }, 'Forgets what you have talked about'),
        const SectionTitle('Privacy'),
        const GlassCard(child: Text(privacyText)),
        GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SwitchListTile(
            secondary: const Icon(Icons.lock_outline),
            title: const Text('Lock the app'),
            subtitle: const Text('Your fingerprint, face or screen lock'),
            value: profile.lock,
            onChanged: (on) => _lock(context, on),
          ),
        ),
        if (profile.journal.isNotEmpty)
          _row(
            Icons.ios_share,
            'Save a copy of my journal',
            () => services.device.share(journalCopy(profile.journal)),
            'As plain text, wherever you choose',
          ),
        if (onRemoveModel != null)
          _row(Icons.download_done, 'Remove the AI model', () async {
            if (await confirm(context, 'Remove the 2.6 GB model?', 'Remove')) await onRemoveModel!();
          }, 'Frees 2.6 GB; you can download it again'),
        _row(Icons.delete_forever, 'Delete all my data', () async {
          if (!await confirm(context, 'Delete all your data?', 'Delete all')) return;
          await profile.erase();
          onErased();
        }, 'Journal, moods, name, history and this conversation'),
      ],
    );
  }
}
