import 'package:flutter/material.dart';

import '../domain/services.dart';
import 'widgets/scenery.dart';
import 'widgets/therapist_avatar.dart';

/// First run: download the model once. Later runs: just load it.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, required this.models, required this.onReady});

  final ModelProvider models;
  final ValueChanged<TherapistModel> onReady;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  var _busy = true;
  int? _percent;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.models.isDownloaded().then(
      (downloaded) {
        if (!mounted) return;
        if (downloaded) {
          _start();
        } else {
          setState(() => _busy = false);
        }
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = _explain(e);
        });
      },
    );
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final model = await widget.models.load((p) {
        if (mounted) setState(() => _percent = p);
      });
      if (mounted) widget.onReady(model);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _explain(e);
      });
    }
  }

  /// What to do about it, instead of the engine's own error text.
  String _explain(Object error) {
    final text = '$error'.toLowerCase();
    if (text.contains('space') || text.contains('enospc')) {
      return 'There is not enough free space. Clear about 4 GB, then try again.';
    }
    if (text.contains('network') || text.contains('socket') || text.contains('connect') || text.contains('download')) {
      return 'The download did not finish. Stay on Wi‑Fi with the app open, then try again.';
    }
    return 'Setup did not finish. Close other apps to free memory, check you have about 4 GB of space, '
        'then try again.';
  }

  @override
  Widget build(BuildContext context) {
    final downloading = _percent != null && _percent! < 100;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [TherapistAvatar(male: true, size: 140), TherapistAvatar(male: false, size: 140)],
            ),
            Text('Meet Sage and Mira', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 8),
            GlassCard(
              child: const Text(
                'Your own AI companion, someone to talk to, running on your phone. It is free and nothing you say leaves '
                'your phone.\n\nIt is an AI, not a licensed therapist, and it can be wrong. In an emergency, '
                'call your local emergency number.\n\nThe first setup downloads about 2.6 GB. Use Wi‑Fi and '
                'keep the app open. After that it works offline.',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            if (_busy) ...[
              LinearProgressIndicator(value: downloading ? _percent! / 100 : null),
              const SizedBox(height: 8),
              Text(downloading ? 'Downloading $_percent%' : 'Getting ready…'),
            ] else
              FilledButton(onPressed: _start, child: Text(_error == null ? 'Download and start' : 'Try again')),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
          ],
        ),
      ),
    );
  }
}
