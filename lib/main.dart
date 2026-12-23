import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';
import 'package:path_provider/path_provider.dart';

import 'data/device_privacy.dart';
import 'data/device_speech_recognizer.dart';
import 'data/file_wellbeing_repository.dart';
import 'data/gemma_therapist_model.dart';
import 'data/tts_speech_synthesizer.dart';
import 'presentation/app.dart';

/// The only place that knows which implementation serves each domain interface.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()]);
  final dir = Directory('${(await getApplicationSupportDirectory()).path}/private');
  final profile = await FileWellbeingRepository.open(dir);
  await excludeFromBackup(dir.path);
  runApp(
    App(
      services: AppServices(
        profile: profile,
        voice: TtsSpeechSynthesizer(),
        recognizer: DeviceSpeechRecognizer(),
        models: const GemmaModelProvider(),
        device: const PhoneActions(),
      ),
    ),
  );
}
