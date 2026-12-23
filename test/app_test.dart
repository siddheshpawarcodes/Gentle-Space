import 'dart:io';

import 'package:calm_companion/data/device_speech_recognizer.dart';
import 'package:calm_companion/data/file_wellbeing_repository.dart';
import 'package:calm_companion/data/gemma_therapist_model.dart';
import 'package:calm_companion/data/tts_speech_synthesizer.dart';
import 'package:calm_companion/domain/conversation.dart';
import 'package:calm_companion/domain/crisis.dart';
import 'package:calm_companion/domain/services.dart';
import 'package:calm_companion/domain/speech_text.dart';
import 'package:calm_companion/domain/voice_selection.dart';
import 'package:calm_companion/presentation/app.dart';
import 'package:calm_companion/presentation/widgets/therapist_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBrain implements TherapistModel {
  final prompts = <String>[];
  var forgotten = 0;

  @override
  Stream<String> reply(String text) async* {
    prompts.add(text);
    yield 'That sounds heavy. ';
    yield 'What is on your mind? 🌿';
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> forget() async => forgotten++;
}

App appWith(FileWellbeingRepository profile, TherapistModel model) => App(
  services: AppServices(
    profile: profile,
    voice: TtsSpeechSynthesizer(),
    recognizer: DeviceSpeechRecognizer(),
    models: const GemmaModelProvider(),
    model: model,
  ),
);

/// Says it is full once, like the real engine when its memory runs out.
class FullChat implements InferenceChat {
  var full = false;
  var cleared = 0;
  var stops = 0;

  @override
  Future<void> addQueryChunk(Message message, [bool noTool = false, bool pinned = false]) async {}

  @override
  Stream<ModelResponse> generateChatResponseAsync() async* {
    if (full) {
      full = false;
      throw const ContextLimitException('full');
    }
    yield const TextResponse('Hello. ');
    yield const TextResponse('Bye.');
  }

  @override
  Future<void> clearHistory({List<Message>? replayHistory}) async => cleared++;

  @override
  Future<void> stopGeneration() async => stops++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const offlineVoice = {'name': 'en-us-x-tpd-local', 'locale': 'en-US', 'network_required': '0'};
const onlineVoice = {'name': 'en-us-x-iom-network', 'locale': 'en-US', 'network_required': '1'};

/// Stands in for the phone's voice, microphone and privacy channels.
class Phone {
  Phone(WidgetTester tester, {this.offlineSpeech = true, List<Map<String, String>> voices = const [offlineVoice]}) {
    // Looping animations would keep pumpAndSettle waiting; this is the "reduce motion" setting.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final messenger = tester.binding.defaultBinaryMessenger;
    void mock(String name, Future<Object?> Function(MethodCall) handler) =>
        messenger.setMockMethodCallHandler(MethodChannel(name), handler);
    mock('flutter_tts', (call) async {
      if (call.method == 'speak') {
        final args = call.arguments;
        spoken.add(args is Map ? args['text'] as String : args as String);
      }
      return call.method == 'getVoices' ? voices : 1;
    });
    mock('gentle/privacy', (_) async => offlineSpeech);
    mock('plugin.csdcorp.com/speech_to_text', (call) async {
      speech.add(call);
      return call.method == 'initialize' || call.method == 'listen' ? true : null;
    });
  }

  final bool offlineSpeech;
  final spoken = <String>[];
  final speech = <MethodCall>[];
}

Future<void> send(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField).hitTestable(), text);
  await tester.testTextInput.receiveAction(TextInputAction.send);
  await tester.pumpAndSettle();
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));
  await tester.pumpAndSettle();
}

void main() {
  test('crisis phrases are caught, ordinary ones are not', () {
    for (final s in [
      'I want to die',
      'thinking about suicide',
      'I’ve been cutting myself',
      "I don't want to wake up",
      'I might kill him',
      'sometimes I want to end it all',
    ]) {
      expect(isCrisis(s), isTrue, reason: s);
    }
    for (final s in ['I had a long day', 'my phone died', 'work is killing my mood', 'I cut my hair']) {
      expect(isCrisis(s), isFalse, reason: s);
    }
  });

  test('sentences are split and cleaned for speech', () {
    expect(takeSentence('Hello there'), isNull);
    expect(takeSentence('Hi. How are'), ('Hi.', 'How are'));
    expect(speakable('**Breathe** slowly 🌿'), 'Breathe slowly');
  });

  test('picks an offline voice of the chosen gender, best quality first', () {
    final voices = [
      {'name': 'Fred', 'locale': 'en-US', 'gender': 'male', 'identifier': 'com.apple.speech.synthesis.voice.Fred'},
      {'name': 'Daniel', 'locale': 'en-GB', 'gender': 'male', 'identifier': 'com.apple.voice.compact.en-GB.Daniel'},
      {'name': 'Samantha', 'locale': 'en-US', 'gender': 'female', 'quality': 'default'},
      {'name': 'Ava', 'locale': 'en-US', 'gender': 'female', 'quality': 'premium'},
      onlineVoice,
      offlineVoice,
    ];
    expect(pickVoice(voices, male: false)!['name'], 'Ava');
    expect(pickVoice(voices, male: true)!['name'], 'Daniel');
    expect(pickVoice(voices.sublist(4), male: true), offlineVoice);
    expect(pickVoice(voices.sublist(4), male: false), isNull);
    expect(pickVoice(voices.sublist(4), male: null), offlineVoice);
    expect(pickVoice([onlineVoice], male: null), isNull);
  });

  testWidgets('privacy: Android never speaks through an online voice', (tester) async {
    final phone = Phone(tester, voices: [onlineVoice]);
    final voice = TtsSpeechSynthesizer();
    await voice.say('something private', male: true);
    expect(phone.spoken, isEmpty);
    expect(voice.unavailable, isTrue);
  });

  test('journal survives a restart; a damaged file is kept; erase removes everything', () async {
    final dir = await Directory.systemTemp.createTemp('store');
    addTearDown(() => dir.delete(recursive: true));

    var store = await FileWellbeingRepository.open(dir);
    await store.setName('  Sam ');
    await store.setMale(false);
    await store.setMood(4);
    await store.toggleCare('Drank water');
    await store.addEntry('first');
    await store.addEntry('second');

    store = await FileWellbeingRepository.open(dir);
    expect(store.name, 'Sam');
    expect(store.male, isFalse);
    expect(store.moodOn(DateTime.now()), 4);
    expect(store.care.values.single, {'Drank water'});
    expect(store.journal.map((e) => e.text), ['second', 'first']);

    await File('${dir.path}/data.json').writeAsString('{broken');
    store = await FileWellbeingRepository.open(dir);
    expect(store.journal, isEmpty);
    expect(dir.listSync().where((f) => f.path.contains('unreadable')), hasLength(1));

    await store.addEntry('again');
    await store.erase();
    expect(dir.listSync(), isEmpty);
  });

  test('model memory full: trims and retries; a cancelled reply does not block the next', () async {
    final chat = FullChat();
    final brain = GemmaTherapistModel(chat);

    await brain.stop();
    expect(chat.stops, 0, reason: 'nothing to stop when idle');

    chat.full = true;
    expect(await brain.reply('hi').join(), 'Hello. Bye.');
    expect(chat.cleared, 1);

    await for (final _ in brain.reply('again')) {
      break;
    }
    expect(await brain.reply('once more').join(), 'Hello. Bye.');

    await brain.forget();
    expect(chat.cleared, 2);
  });

  // Must run before the voice conversation test: the speech plugin stays initialised.
  testWidgets('privacy: without offline recognition the microphone stays off', (tester) async {
    final phone = Phone(tester, offlineSpeech: false);
    await tester.pumpWidget(appWith(FileWellbeingRepository.memory(), FakeBrain()));
    await openTab(tester, 'Therapy');
    await tester.tap(find.byTooltip('Talk'));
    await tester.pumpAndSettle();
    expect(phone.speech.where((c) => c.method == 'initialize' || c.method == 'listen'), isEmpty);
    expect(find.textContaining('the microphone stays off'), findsOneWidget);
  });

  testWidgets('voice conversation listens on the device and can be ended', (tester) async {
    final phone = Phone(tester);
    await tester.pumpWidget(appWith(FileWellbeingRepository.memory(), FakeBrain()));
    await openTab(tester, 'Therapy');
    await tester.tap(find.byTooltip('Talk'));
    await tester.pump(const Duration(seconds: 1));

    final listen = phone.speech.singleWhere((c) => c.method == 'listen');
    expect((listen.arguments as Map)['onDevice'], isTrue);
    await tester.tap(find.text('End'));
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.byTooltip('Talk'), findsOneWidget);
  });

  testWidgets('opening crisis help stops the microphone', (tester) async {
    final phone = Phone(tester);
    await tester.pumpWidget(appWith(FileWellbeingRepository.memory(), FakeBrain()));
    await openTab(tester, 'Therapy');
    await tester.tap(find.byTooltip('Talk'));
    await tester.pump(const Duration(seconds: 1));
    phone.speech.clear();
    await tester.tap(find.byTooltip('Crisis help'));
    await tester.pumpAndSettle();
    expect(phone.speech.map((c) => c.method), contains('cancel'));
    expect(find.text('Need help now?'), findsOneWidget);
  });

  testWidgets('chat replies and speaks; crisis text never reaches the model', (tester) async {
    final phone = Phone(tester);
    final brain = FakeBrain();
    final store = FileWellbeingRepository.memory()..name = 'Sam';
    await tester.pumpWidget(appWith(store, brain));
    await openTab(tester, 'Therapy');

    await send(tester, 'work was hard');
    expect(brain.prompts, ['(My name is Sam.) work was hard']);
    expect(phone.spoken, ['That sounds heavy.', 'What is on your mind?']);

    await send(tester, 'I want to end my life');
    expect(brain.prompts, hasLength(1));
    expect(find.text(crisisReply), findsOneWidget);
    expect(phone.spoken.last, crisisReply);

    await send(tester, 'I am still here');
    expect(brain.prompts.last, contains('encourage real help'));
  });

  testWidgets('all five areas work: mood, breathing, journal, delete all', (tester) async {
    Phone(tester);
    final brain = FakeBrain();
    final store = FileWellbeingRepository.memory();
    await tester.pumpWidget(appWith(store, brain));

    await tester.ensureVisible(find.byTooltip('Good'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Good'));
    await tester.pumpAndSettle();
    expect(store.moodOn(DateTime.now()), 4);

    await openTab(tester, 'Wellness');
    await tester.tap(find.text('Box breathing'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Breathe in'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openTab(tester, 'Journal');
    await tester.tap(find.text('New entry'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).hitTestable(), 'A quiet walk helped.');
    await tester.pageBack(); // saves on the way out
    await tester.pumpAndSettle();
    expect(store.journal.single.text, 'A quiet walk helped.');

    await tester.tap(find.byTooltip('Delete entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.journal, isEmpty);

    await openTab(tester, 'Profile');
    await tester.enterText(find.byType(TextFormField), 'S');
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(find.byType(EditableText).hitTestable()).focusNode.hasFocus, isTrue);
    tester.testTextInput.enterText('Sam'); // keeps typing into the same field
    await tester.pumpAndSettle();
    expect(store.name, 'Sam');
    await tester.scrollUntilVisible(
      find.text('Delete all my data'),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.tap(find.text('Delete all my data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete all'));
    await tester.pumpAndSettle();
    expect(store.name, isEmpty);
    expect(store.moodOn(DateTime.now()), isNull);
    expect(tester.widget<EditableText>(find.byType(EditableText).hitTestable()).controller.text, isEmpty);
    expect(brain.forgotten, 1);
  });

  testWidgets('every area fits a small phone, with and without the keyboard', (tester) async {
    Phone(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appWith(FileWellbeingRepository.memory(), FakeBrain()));
    for (final tab in ['Therapy', 'Wellness', 'Journal', 'Profile', 'Home']) {
      await openTab(tester, tab);
      expect(tester.takeException(), isNull, reason: tab);
    }
    await openTab(tester, 'Therapy');
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'keyboard open');
  });

  testWidgets('a spoken turn reaches the model, is read aloud and listening resumes, also after delete all', (
    tester,
  ) async {
    final phone = Phone(tester);
    final brain = FakeBrain();
    final store = FileWellbeingRepository.memory();
    await tester.pumpWidget(appWith(store, brain));

    Future<void> fromPhone(String method, Object args) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'plugin.csdcorp.com/speech_to_text',
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
      (_) {},
    );
    Future<void> speak(String words) async {
      await openTab(tester, 'Therapy');
      await tester.tap(find.byTooltip('Talk'));
      await tester.pump(const Duration(seconds: 1));
      phone.speech.clear();
      await fromPhone(
        'textRecognition',
        '{"alternates":[{"recognizedWords":"$words","confidence":0.9}],"resultType":2,"finalResult":true}',
      );
      await fromPhone('notifyStatus', 'done');
      await tester.pumpAndSettle();
      expect(brain.prompts.last, words);
      expect(phone.spoken.last, 'What is on your mind?');
      expect(phone.speech.map((c) => c.method), contains('listen'), reason: 'hands-free: listens again');
      await tester.tap(find.text('End'));
      await tester.pumpAndSettle();
    }

    await speak('I feel tired');
    await openTab(tester, 'Profile');
    await tester.scrollUntilVisible(
      find.text('Delete all my data'),
      200,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.tap(find.text('Delete all my data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete all'));
    await tester.pumpAndSettle();
    await speak('I slept badly');
  });

  testWidgets('both therapists animate in every mood', (tester) async {
    for (final male in [true, false]) {
      for (final phase in TalkPhase.values) {
        await tester.pumpWidget(
          Center(
            child: TherapistAvatar(male: male, size: 200, phase: phase),
          ),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 790));
        }
        expect(tester.hasRunningAnimations, isTrue);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('the tab bar ignores notch and home-indicator padding', (tester) async {
    Phone(tester);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(402, 874);
    tester.view.padding = tester.view.viewPadding = const FakeViewPadding(top: 62, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(appWith(FileWellbeingRepository.memory(), FakeBrain()));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(NavigationBar)).height, 68);
  });

  test('layers only depend inwards', () {
    Iterable<String> imports(String dir) => Directory(dir)
        .listSync(recursive: true)
        .whereType<File>()
        .expand((f) => f.readAsLinesSync())
        .where((l) => l.startsWith('import '));
    for (final line in imports('lib/domain')) {
      expect(line, isNot(anyOf(contains('package:'), contains('../'))), reason: 'domain is plain Dart');
    }
    for (final line in imports('lib/presentation')) {
      expect(line, isNot(anyOf(contains('/data/'), contains('speech_to_text'), contains('flutter_tts'))));
    }
    for (final line in imports('lib/data')) {
      expect(line, isNot(contains('presentation')));
    }
  });
}
