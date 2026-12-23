import 'package:flutter/material.dart';

import '../domain/wellbeing.dart';
import 'widgets/common.dart';
import 'widgets/scenery.dart';

const _prompts = [
  'What is on your mind?',
  'What felt heavy today, and what helped?',
  'Name three things you are grateful for.',
  'What would you tell a friend who felt this way?',
];

String _date(DateTime t) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${t.day} ${months[t.month - 1]} ${t.year}';
}

/// Private reflections, stored only on this phone.
class JournalScreen extends StatelessWidget {
  const JournalScreen({super.key, required this.profile});

  final WellbeingRepository profile;

  void _edit(BuildContext context, [JournalEntry? entry]) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => EntryEditor(profile: profile, entry: entry),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: profile.journal.isEmpty
            ? const Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(32),
                  child: GlassCard(
                    padding: EdgeInsets.all(24),
                    child: Text('Your journal is private and stays on this phone.', textAlign: TextAlign.center),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  for (final entry in profile.journal)
                    GlassCard(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        title: Text(entry.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                        subtitle: Text(_date(entry.at)),
                        onTap: () => _edit(context, entry),
                        trailing: IconButton(
                          tooltip: 'Delete entry',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await confirm(context, 'Delete this entry?', 'Delete')) {
                              await profile.deleteEntry(entry);
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
      ),
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: const Text('New entry'),
        ),
      ),
    ],
  );
}

/// Saves by itself when you leave, so nothing is lost.
class EntryEditor extends StatefulWidget {
  const EntryEditor({super.key, required this.profile, this.entry});

  final WellbeingRepository profile;
  final JournalEntry? entry;

  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

class _EntryEditorState extends State<EntryEditor> {
  late JournalEntry? _entry = widget.entry;
  late final _text = TextEditingController(text: _entry?.text);
  late final _lifecycle = AppLifecycleListener(onHide: _save);

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    // Clearing the text keeps the old entry; deleting is its own button.
    if (text.isEmpty || text == _entry?.text) return;
    final entry = _entry;
    if (entry == null) {
      final saving = widget.profile.addEntry(text);
      _entry = widget.profile.journal.first; // set before waiting, so a second save cannot add a copy
      await saving;
    } else {
      await widget.profile.updateEntry(entry, text);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, _) {
      if (didPop) _save();
    },
    child: SceneScaffold(
      appBar: AppBar(title: Text(_date(_entry?.at ?? DateTime.now()))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _text,
            autofocus: _entry == null,
            expands: true,
            maxLines: null,
            textAlignVertical: TextAlignVertical.top,
            textCapitalization: TextCapitalization.sentences,
            enableIMEPersonalizedLearning: false, // keyboards must not learn from the journal
            decoration: InputDecoration(hintText: _prompts[DateTime.now().day % _prompts.length]),
          ),
        ),
      ),
    ),
  );
}
