import 'package:flutter/material.dart';

import '../theme.dart';

const _scenes = ['dawn_ridges', 'lake_moon', 'forest_mist', 'cloud_sea'];

/// A page with the drifting scenery behind it.
class SceneScaffold extends StatelessWidget {
  const SceneScaffold({super.key, this.appBar, required this.body, this.bottomBar});

  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: mist),
      const RepaintBoundary(child: _Slideshow()),
      // Washes the artwork out so dark text reads on every scene.
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [mist.withValues(alpha: 0.86), mist.withValues(alpha: 0.68), mist.withValues(alpha: 0.90)],
          ),
        ),
      ),
      Scaffold(appBar: appBar, body: body, bottomNavigationBar: bottomBar),
    ],
  );
}

/// A soft white panel. No live blur: re-blurring a moving picture every frame costs battery.
class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.tint});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(26);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        color: Color.alphaBlend((tint ?? white).withValues(alpha: 0.55), white).withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: teal.withValues(alpha: 0.18)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Slow zoom on one scene, then a soft cross-fade to the next.
class _Slideshow extends StatefulWidget {
  const _Slideshow();

  @override
  State<_Slideshow> createState() => _SlideshowState();
}

class _SlideshowState extends State<_Slideshow> with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 20))
    ..addStatusListener((status) {
      if (status != AnimationStatus.completed) return;
      setState(() => _index++);
      _clock.forward(from: 0);
    });
  var _index = DateTime.now().hour >= 19 || DateTime.now().hour < 6 ? 1 : 0; // moonlit at night
  var _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.forward();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _scenes[_index % _scenes.length];
    final zoom = _still ? const AlwaysStoppedAnimation(1.0) : Tween(begin: 1.0, end: 1.12).animate(_clock);
    return AnimatedSwitcher(
      duration: const Duration(seconds: 3),
      layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: ScaleTransition(
        key: ValueKey(_index),
        scale: zoom,
        child: Image.asset('assets/scenes/$name.jpg', fit: BoxFit.cover, cacheWidth: 900, gaplessPlayback: true),
      ),
    );
  }
}
