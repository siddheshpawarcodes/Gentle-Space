import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import '../domain/prompt.dart';
import '../domain/services.dart';

/// Gemma 4 E2B (Apache 2.0, free, no account) running on the phone.
class GemmaTherapistModel implements TherapistModel {
  @visibleForTesting
  GemmaTherapistModel(this._chat, [this._engine]);

  final InferenceModel? _engine;

  final InferenceChat _chat;
  final _recent = <Message>[];
  Completer<void>? _running; // the reply being generated, if any

  static final _model = LiteRtLmModels.gemma4E2bIt.generic;

  static Future<bool> isDownloaded() => FlutterEdgeAi.isModelInstalled(_model.file.installFilename);

  static Future<void> remove() => FlutterEdgeAi.uninstallModel(_model.file.installFilename);

  /// Downloads on first use (skipped afterwards), then loads into memory.
  static Future<GemmaTherapistModel> load(void Function(int percent) onProgress) async {
    final installed = await FlutterEdgeAi.installModelFromCatalog(
      _model,
      foreground: Platform.isAndroid ? true : null, // else Android cuts downloads at 9 minutes
    ).withProgress(onProgress).install();
    final model = await FlutterEdgeAi.getActiveModel(defaults: installed.runtime);
    final chat = await model.openChat(
      systemInstruction: systemPrompt,
      temperature: 0.7,
      topK: 40,
      maxOutputTokens: 300,
    );
    return GemmaTherapistModel(chat, model);
  }

  @override
  Stream<String> reply(String text) async* {
    // A stopped reply can still be winding down; the model takes one at a time.
    while (_running != null) {
      await _running!.future;
    }
    final running = _running = Completer<void>();
    final message = Message.text(text: text, isUser: true);
    final answer = StringBuffer();
    Stream<String> generate() async* {
      await _chat.addQueryChunk(message);
      await for (final r in _chat.generateChatResponseAsync()) {
        if (r is TextResponse) {
          answer.write(r.token);
          yield r.token;
        }
      }
    }

    try {
      // `await for`, not `yield*`: yield* would skip the catch below.
      try {
        await for (final token in generate()) {
          yield token;
        }
      } on ContextLimitException {
        // Memory is full: start over keeping only the last few turns.
        await _chat.clearHistory(replayHistory: List.of(_recent));
        await for (final token in generate()) {
          yield token;
        }
      }
    } finally {
      // Also runs when the listener cancels mid-reply.
      _recent.add(message);
      if (answer.isNotEmpty) _recent.add(Message.text(text: '$answer', isUser: false));
      if (_recent.length > 6) _recent.removeRange(0, _recent.length - 6);
      _running = null;
      running.complete();
    }
  }

  @override
  Future<void> forget() async {
    await stop();
    while (_running != null) {
      await _running!.future;
    }
    _recent.clear();
    await _chat.clearHistory();
  }

  @override
  Future<void> close() async {
    await stop();
    await _engine?.close();
  }

  @override
  Future<void> stop() async {
    // Stopping an idle model could cancel the next reply instead.
    if (_running != null) await _chat.stopGeneration();
  }
}

class GemmaModelProvider implements ModelProvider {
  const GemmaModelProvider();

  @override
  Future<bool> isDownloaded() => GemmaTherapistModel.isDownloaded();

  @override
  Future<TherapistModel> load(void Function(int percent) onProgress) => GemmaTherapistModel.load(onProgress);

  @override
  Future<void> remove() => GemmaTherapistModel.remove();
}
