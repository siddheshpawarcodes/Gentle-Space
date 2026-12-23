/// What the app remembers about a person, and how it is asked for.
const moodLabels = ['Very low', 'Low', 'Okay', 'Good', 'Great'];

String dayKey(DateTime t) => t.toIso8601String().substring(0, 10);

class JournalEntry {
  JournalEntry(this.text, this.at);

  String text;
  final DateTime at;
}

abstract interface class WellbeingRepository {
  /// Fires after every change.
  Stream<void> get changes;

  String get name;

  /// Which therapist was chosen.
  bool get male;

  int? moodOn(DateTime day); // 1 (very low) .. 5 (great)
  Set<String> careOn(DateTime day);
  List<JournalEntry> get journal; // newest first

  Future<void> setName(String value);
  Future<void> setMale(bool value);
  Future<void> setMood(int score, [DateTime? when]);
  Future<void> toggleCare(String habit);
  Future<JournalEntry> addEntry(String text);
  Future<void> updateEntry(JournalEntry entry, String text);
  Future<void> deleteEntry(JournalEntry entry);
  Future<void> erase();
}
