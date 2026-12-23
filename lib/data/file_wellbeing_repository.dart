import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/wellbeing.dart';

/// Everything the app saves: one JSON file that never leaves the phone.
/// Conversations are deliberately not part of it.
class FileWellbeingRepository implements WellbeingRepository {
  FileWellbeingRepository.memory() : _file = null;
  FileWellbeingRepository._(File this._file);

  final File? _file;
  final _changes = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get changes => _changes.stream;

  @override
  var name = '';
  @override
  var male = true;
  final moods = <String, int>{}; // day -> 1 (very low) .. 5 (great)
  final care = <String, Set<String>>{}; // day -> habits done
  @override
  final journal = <JournalEntry>[]; // newest first
  @override
  final history = <String>[];
  @override
  var focus = '';
  @override
  var sessionsDone = 0;
  @override
  var lock = false;
  @override
  StorageProblem? problem;
  Future<void> _writing = Future.value();

  static Future<FileWellbeingRepository> open(Directory dir) async {
    await dir.create(recursive: true);
    final file = File('${dir.path}/data.json');
    final store = FileWellbeingRepository._(file);
    if (await file.exists()) {
      try {
        store._read(jsonDecode(await file.readAsString()) as Map<String, dynamic>);
      } catch (_) {
        // Keep the unreadable file for recovery instead of overwriting it.
        await file.rename('${file.path}.unreadable-${DateTime.now().millisecondsSinceEpoch}');
        return FileWellbeingRepository._(file)..problem = StorageProblem.unreadable;
      }
    }
    return store;
  }

  void _read(Map<String, dynamic> json) {
    name = json['name'] as String? ?? '';
    male = json['male'] as bool? ?? true;
    moods.addAll((json['moods'] as Map? ?? {}).cast<String, int>());
    (json['care'] as Map? ?? {}).forEach((day, done) => care['$day'] = {...(done as List).cast<String>()});
    history.addAll((json['history'] as List? ?? []).cast<String>());
    sessionsDone = json['sessions'] as int? ?? 0;
    focus = json['focus'] as String? ?? '';
    lock = json['lock'] as bool? ?? false;
    for (final e in json['journal'] as List? ?? []) {
      journal.add(JournalEntry(e['text'] as String, DateTime.parse(e['at'] as String)));
    }
  }

  Map<String, dynamic> _toJson() => {
    'name': name,
    'male': male,
    'history': history,
    'sessions': sessionsDone,
    'focus': focus,
    'lock': lock,
    'moods': moods,
    'care': {for (final e in care.entries) e.key: e.value.toList()},
    'journal': [
      for (final e in journal) {'text': e.text, 'at': e.at.toIso8601String()},
    ],
  };

  Future<void> _save() {
    _changes.add(null);
    final file = _file;
    if (file == null) return Future.value();
    final data = jsonEncode(_toJson());
    // One write at a time, via a temp file so a crash cannot leave half a journal.
    return _writing = _writing.then((_) async {
      try {
        final tmp = File('${file.path}.tmp');
        await tmp.writeAsString(data, flush: true);
        await tmp.rename(file.path);
        if (problem == StorageProblem.saveFailed) {
          problem = null;
          _changes.add(null);
        }
      } catch (_) {
        problem = StorageProblem.saveFailed; // shown to the person, who would otherwise lose their words
        _changes.add(null);
      }
    });
  }

  @override
  Future<void> setName(String value) {
    name = value.trim();
    return _save();
  }

  @override
  Future<void> setMale(bool value) {
    male = value;
    return _save();
  }

  @override
  Future<void> addHistory(String line) {
    history.add(line);
    if (history.length > 10) history.removeAt(0);
    return _save();
  }

  @override
  Future<void> completeSession(String next) {
    sessionsDone = next == focus ? sessionsDone + 1 : 1;
    focus = next;
    return _save();
  }

  @override
  Future<void> setLock(bool value) {
    lock = value;
    return _save();
  }

  @override
  Future<void> clearCase() {
    history.clear();
    focus = '';
    sessionsDone = 0;
    return _save();
  }

  @override
  Future<void> setMood(int score, [DateTime? when]) {
    moods[dayKey(when ?? DateTime.now())] = score;
    return _save();
  }

  @override
  int? moodOn(DateTime day) => moods[dayKey(day)];

  @override
  Set<String> careOn(DateTime day) => care[dayKey(day)] ?? const {};

  @override
  Future<void> toggleCare(String habit) {
    final done = care.putIfAbsent(dayKey(DateTime.now()), () => {});
    done.contains(habit) ? done.remove(habit) : done.add(habit);
    return _save();
  }

  @override
  Future<JournalEntry> addEntry(String text) async {
    final entry = JournalEntry(text, DateTime.now());
    journal.insert(0, entry);
    await _save();
    return entry;
  }

  @override
  Future<void> updateEntry(JournalEntry entry, String text) {
    entry.text = text;
    return _save();
  }

  @override
  Future<void> deleteEntry(JournalEntry entry) {
    journal.remove(entry);
    return _save();
  }

  /// Deletes every saved file, including recovery copies.
  @override
  Future<void> erase() async {
    name = '';
    male = true;
    moods.clear();
    care.clear();
    journal.clear();
    history.clear();
    focus = '';
    sessionsDone = 0;
    lock = false;
    problem = null;
    _changes.add(null);
    await _writing;
    final dir = _file?.parent;
    if (dir == null || !await dir.exists()) return;
    await for (final f in dir.list()) {
      if (f is File) await f.delete();
    }
  }
}
