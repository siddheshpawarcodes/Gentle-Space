import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/services.dart';
import '../domain/wellbeing.dart';
import 'shell.dart';
import 'theme.dart';

/// Domain services the screens use, chosen in main() or by a test.
class AppServices {
  const AppServices({
    required this.profile,
    required this.voice,
    required this.recognizer,
    required this.models,
    this.model,
  });

  final WellbeingRepository profile;
  final SpeechSynthesizer voice;
  final SpeechRecognizer recognizer;
  final ModelProvider models;
  final TherapistModel? model; // already loaded (tests)
}

class App extends StatelessWidget {
  const App({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Gentle Space',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    builder: (context, child) => PrivacyCover(child: child!),
    home: Shell(services: services),
  );
}

/// Hides private text in the iPhone app switcher. Android uses FLAG_SECURE instead.
class PrivacyCover extends StatefulWidget {
  const PrivacyCover({super.key, required this.child});

  final Widget child;

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover> {
  var _covered = false;
  late final _lifecycle = AppLifecycleListener(
    onStateChange: (state) {
      final covered = state != AppLifecycleState.resumed && defaultTargetPlatform == TargetPlatform.iOS;
      if (covered != _covered) setState(() => _covered = covered);
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      if (_covered)
        const Positioned.fill(
          child: ColoredBox(
            color: navy,
            child: Icon(Icons.spa, size: 72, color: seafoam),
          ),
        ),
    ],
  );
}
