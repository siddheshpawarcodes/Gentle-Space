import 'dart:math';
import 'dart:ui';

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
      const ColoredBox(color: navy),
      const RepaintBoundary(child: _Slideshow()),
      // Darkens the artwork so white text stays readable on the bright skies.
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [navy.withValues(alpha: 0.68), navy.withValues(alpha: 0.38), navy.withValues(alpha: 0.82)],
          ),
        ),
      ),
      const IgnorePointer(child: RepaintBoundary(child: _Motes())),
      BackdropGroup(
        child: Scaffold(appBar: appBar, body: body, bottomNavigationBar: bottomBar),
      ),
    ],
  );
}

/// Frosted panel.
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
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter.grouped(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [(tint ?? teal).withValues(alpha: 0.45), navy.withValues(alpha: 0.50)],
              ),
              border: Border.all(color: white.withValues(alpha: 0.18)),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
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

/// Small points of light rising slowly.
class _Motes extends StatefulWidget {
  const _Motes();

  @override
  State<_Motes> createState() => _MotesState();
}

class _MotesState extends State<_Motes> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _MotePainter(_clock), size: Size.infinite);
}

class _MotePainter extends CustomPainter {
  _MotePainter(this.clock) : super(repaint: clock);

  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(5);
    final paint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    for (var i = 0; i < 26; i++) {
      final x = random.nextDouble(), start = random.nextDouble();
      final radius = 0.8 + random.nextDouble() * 2;
      // Whole loops per cycle, so nothing jumps when the clock restarts.
      final y = (start - clock.value * (1 + random.nextInt(2))) % 1;
      final glow = 0.5 + 0.5 * sin(2 * pi * (clock.value * 8 + start));
      paint.color = white.withValues(alpha: 0.12 + 0.3 * glow);
      canvas.drawCircle(Offset(x * size.width, y * size.height), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_MotePainter old) => false;
}
