/// What the app remembers about a person, and how it is asked for.
const moodLabels = ['Very low', 'Low', 'Okay', 'Good', 'Great'];

String dayKey(DateTime t) => t.toIso8601String().substring(0, 10);

class JournalEntry {
  JournalEntry(this.text, this.at);

  String text;
  final DateTime at;
}

enum StorageProblem { saveFailed, unreadable }

abstract interface class WellbeingRepository {
  /// Fires after every change.
  Stream<void> get changes;

  String get name;

  /// Which companion was chosen.
  bool get male;

  int? moodOn(DateTime day); // 1 (very low) .. 5 (great)
  Set<String> careOn(DateTime day);
  List<JournalEntry> get journal; // newest first

  /// What they came to talk about on each visit, oldest first.
  List<String> get history;

  /// The exercise set they are on, and how many of it they have been offered.
  String get focus;
  int get sessionsDone;

  /// Ask for the phone's lock before showing anything.
  bool get lock;
  StorageProblem? get problem;

  Future<void> setName(String value);
  Future<void> setMale(bool value);
  Future<void> setMood(int score, [DateTime? when]);
  Future<void> toggleCare(String habit);
  Future<JournalEntry> addEntry(String text);
  Future<void> updateEntry(JournalEntry entry, String text);
  Future<void> deleteEntry(JournalEntry entry);
  Future<void> addHistory(String line);
  Future<void> completeSession(String focus);
  Future<void> setLock(bool value);

  /// Forgets the history and exercises, to begin a new topic.
  Future<void> clearCase();
  Future<void> erase();
}
