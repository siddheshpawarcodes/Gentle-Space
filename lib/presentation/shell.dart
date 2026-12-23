import 'package:flutter/material.dart';

import '../domain/services.dart';
import '../domain/session.dart';
import '../domain/wellbeing.dart';
import 'app.dart';
import 'home_screen.dart';
import 'journal_screen.dart';
import 'profile_screen.dart';
import 'setup_screen.dart';
import 'theme.dart';
import 'therapy_screen.dart';
import 'wellness_screen.dart';
import 'widgets/common.dart';
import 'widgets/scenery.dart';

const _titles = ['Gentle Space', 'Talk', 'Wellness', 'Journal', 'Profile'];

/// The five main areas.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.services});

  final AppServices services;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);
  late TherapistModel? _model = widget.services.model;
  var _tab = 0;
  var _conversation = 0; // changes to start a fresh, empty conversation
  var _helpOpen = false;
  late var _wantsModel = _model != null; // loaded only once the Therapy tab is opened

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Future<void> _help() async {
    widget.services.voice.stop();
    setState(() => _helpOpen = true); // stops the microphone too
    await showCrisisHelp(context, widget.services.device);
    if (mounted) setState(() => _helpOpen = false);
  }

  void _open(int tab) {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.services.voice.stop();
    setState(() {
      _tab = tab;
      _wantsModel = _wantsModel || tab == 1;
    });
    _fade.forward(from: 0);
  }

  void _breathe() =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => BreathingScreen(services: widget.services)));

  Future<void> _erased() async {
    await _model?.forget();
    setState(() => _conversation++);
  }

  Future<void> _removeModel() async {
    await _model?.close();
    await widget.services.models.remove();
    if (!mounted) return;
    setState(() {
      _model = null;
      _wantsModel = false;
      _conversation++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    final profile = services.profile;
    final model = _model;
    return StreamBuilder<void>(
      stream: profile.changes,
      builder: (context, _) {
        final pages = [
          HomeScreen(profile: profile, openTab: _open, breathe: _breathe),
          model == null
              ? (_wantsModel
                    ? SetupScreen(models: services.models, onReady: (m) => setState(() => _model = m))
                    : const SizedBox())
              : TherapyScreen(
                  key: ValueKey(_conversation),
                  model: model,
                  services: services,
                  active: _tab == 1 && !_helpOpen,
                ),
          WellnessScreen(services: services, breathe: _breathe),
          JournalScreen(profile: profile),
          // A new key after "delete all" clears the name field.
          ProfileScreen(
            key: ValueKey(_conversation),
            services: services,
            onErased: _erased,
            onRemoveModel: model == null ? null : _removeModel,
          ),
        ];
        return SceneScaffold(
          appBar: AppBar(
            title: Text(_tab == 1 ? 'Talk with ${companionName(profile.male)}' : _titles[_tab]),
            actions: [IconButton(tooltip: 'Crisis help', icon: const Icon(Icons.health_and_safety), onPressed: _help)],
          ),
          // IndexedStack keeps the conversation while you visit other tabs.
          body: Column(
            children: [
              if (profile.problem case final problem?)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: GlassCard(
                    tint: sand,
                    child: Text(
                      problem == StorageProblem.saveFailed
                          ? 'Your last change could not be saved. Free some space on your phone, and keep a copy of '
                                'anything important.'
                          : 'Your saved journal could not be read, so the app started fresh. The old file was kept '
                                'on your phone.',
                    ),
                  ),
                ),
              Expanded(
                child: FadeTransition(
                  opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
                  child: IndexedStack(
                    index: _tab,
                    // Hidden tabs stop animating, which saves battery.
                    children: [for (var i = 0; i < pages.length; i++) TickerMode(enabled: i == _tab, child: pages[i])],
                  ),
                ),
              ),
            ],
          ),
          bottomBar: _bar(),
        );
      },
    );
  }

  Widget _bar() => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: teal.withValues(alpha: 0.25)),
        ),
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true, // the status bar is not above this bar
          removeBottom: true,
          child: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: _open,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(
                icon: Icon(Icons.forum_outlined),
                selectedIcon: Icon(Icons.forum),
                label: 'Therapy',
              ),
              NavigationDestination(icon: Icon(Icons.spa_outlined), selectedIcon: Icon(Icons.spa), label: 'Wellness'),
              NavigationDestination(icon: Icon(Icons.book_outlined), selectedIcon: Icon(Icons.book), label: 'Journal'),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
