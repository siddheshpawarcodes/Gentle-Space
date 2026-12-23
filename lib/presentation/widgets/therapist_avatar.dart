import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/conversation.dart';
import '../theme.dart';

/// The animated companion: breathes and blinks, leans in while listening,
/// looks up while thinking and moves their mouth while speaking.
class TherapistAvatar extends StatefulWidget {
  const TherapistAvatar({
    super.key,
    required this.male,
    required this.size,
    this.phase = TalkPhase.idle,
    this.animate = true,
    this.words,
  });

  final bool male;
  final double size;
  final TalkPhase phase;
  final bool animate;
  final Stream<void>? words; // one event per spoken word

  @override
  State<TherapistAvatar> createState() => _TherapistAvatarState();
}

class _TherapistAvatarState extends State<TherapistAvatar> with TickerProviderStateMixin {
  // Every movement repeats a whole number of times in 12 s, so the loop has no seam.
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 12));
  late final _mouth = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  StreamSubscription<void>? _listening;
  var _heardWords = false; // some voice engines never report words

  @override
  void initState() {
    super.initState();
    _listening = widget.words?.listen((_) {
      _heardWords = true;
      if (_clock.isAnimating) _mouth.forward(from: 0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(TherapistAvatar old) {
    super.didUpdateWidget(old);
    if (widget.phase != TalkPhase.speaking) _heardWords = false;
    _run();
  }

  void _run() {
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _listening?.cancel();
    _mouth.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(widget.size),
      painter: _TherapistPainter(_clock, _mouth, widget.male, widget.phase, () => _heardWords),
    ),
  );
}

class _TherapistPainter extends CustomPainter {
  _TherapistPainter(this.clock, this.mouth, this.male, this.phase, this.heardWords)
    : super(repaint: Listenable.merge([clock, mouth]));

  final Animation<double> clock;
  final Animation<double> mouth;
  final bool Function() heardWords;
  final bool male;
  final TalkPhase phase;

  static const _ink = Color(0xFF2B2320);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value * 12;
    double wave(double seconds) => sin(2 * pi * t / seconds);
    final breath = wave(4);
    // Opens once per word; a steady flutter only if the voice does not report words.
    final talk = phase != TalkPhase.speaking
        ? 0.0
        : heardWords()
        ? sin(pi * mouth.value)
        : (sin(2 * pi * t * 2.75) * sin(2 * pi * t * 1.25 + 1)).abs();

    // Everything below is drawn on a 200 x 200 board; the portrait circle has radius 76.
    canvas.scale(size.width / 200);
    const centre = Offset(100, 100);
    _rings(canvas, centre, t, breath, talk);

    final disc = Rect.fromCircle(center: centre, radius: 76);
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    canvas.drawRect(
      disc,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.4),
          colors: [mist, seafoam, teal],
          stops: [0, 0.55, 1],
        ).createShader(disc),
    );
    _person(canvas, t, breath, talk, wave);
    canvas.restore();
    canvas.drawCircle(centre, 76, _stroke(teal, 2.5));
  }

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _rings(Canvas canvas, Offset centre, double t, double breath, double talk) {
    switch (phase) {
      case TalkPhase.listening:
        for (var i = 0; i < 3; i++) {
          final p = (t / 2 + i / 3) % 1;
          canvas.drawCircle(centre, 76 + 24 * p, _stroke(teal.withValues(alpha: 0.9 * (1 - p)), 3));
        }
      case TalkPhase.thinking:
        for (var i = 0; i < 3; i++) {
          canvas.drawArc(
            Rect.fromCircle(center: centre, radius: 85),
            2 * pi * (t / 3 + i / 3),
            0.9,
            false,
            _stroke(teal.withValues(alpha: 0.8), 3),
          );
        }
      case TalkPhase.speaking:
        canvas.drawCircle(centre, 80 + 8 * talk, _stroke(teal.withValues(alpha: 0.85), 3));
        canvas.drawCircle(centre, 86 + 13 * talk, _stroke(teal.withValues(alpha: 0.35), 2));
      case TalkPhase.idle:
        canvas.drawCircle(centre, 84 + 3 * breath, _fill(teal.withValues(alpha: 0.10)));
        canvas.drawCircle(centre, 92 + 6 * breath, _stroke(teal.withValues(alpha: 0.22), 1.5));
    }
  }

  void _person(Canvas canvas, double t, double breath, double talk, double Function(double) wave) {
    final skin = male ? const Color(0xFFC98E68) : const Color(0xFFE0AA86);
    final shade = male ? const Color(0xFFB57A56) : const Color(0xFFCB9270);
    final hair = male ? const Color(0xFF33241E) : const Color(0xFF47291F);
    final listening = phase == TalkPhase.listening;
    final thinking = phase == TalkPhase.thinking;
    final bob = breath * 1.2 + (listening ? wave(2) * 1.5 : 0) + talk * 1.2;
    final tilt = listening ? 0.07 : (thinking ? -0.06 : wave(12) * 0.02);

    void withHead(VoidCallback draw) {
      canvas.save();
      canvas.translate(100, 130 + bob);
      canvas.rotate(tilt);
      canvas.translate(-100, -130);
      draw();
      canvas.restore();
    }

    // Long hair sits behind the shoulders.
    if (!male) {
      withHead(() {
        canvas.drawPath(
          Path()
            ..moveTo(100, 40)
            ..cubicTo(48, 40, 56, 100, 54, 128)
            ..cubicTo(52, 150, 66, 158, 82, 150)
            ..lineTo(118, 150)
            ..cubicTo(134, 158, 148, 150, 146, 128)
            ..cubicTo(144, 100, 152, 40, 100, 40),
          _fill(hair),
        );
      });
    }

    // Neck and shoulders rise a little with each breath.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(87, 115, 113, 152 + breath), const Radius.circular(10)),
      _fill(shade),
    );
    final top = 146 - breath * 1.5;
    canvas.drawPath(
      Path()
        ..moveTo(34, 200)
        ..cubicTo(38, top + 8, 66, top, 86, top - 3)
        ..quadraticBezierTo(100, top + 14, 114, top - 3)
        ..cubicTo(134, top, 162, top + 8, 166, 200)
        ..close(),
      _fill(male ? navy : const Color(0xFF3F7674)),
    );
    // Shirt collar for him, a necklace for her.
    if (male) {
      for (final side in [-1.0, 1.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(100 + side * 14, top - 3)
            ..lineTo(100 + side * 2, top + 9)
            ..lineTo(100 + side * 16, top + 14)
            ..close(),
          _fill(sand),
        );
      }
    } else {
      canvas.drawArc(Rect.fromLTRB(86, top - 16, 114, top + 14), 0.45, pi - 0.9, false, _stroke(sand, 1.8));
      canvas.drawCircle(Offset(100, top + 14), 3, _fill(sand));
    }

    withHead(() {
      for (final x in [65.0, 135.0]) {
        canvas.drawCircle(Offset(x, 93), 8, _fill(skin));
        if (!male) canvas.drawCircle(Offset(x, 103), 3.2, _fill(sand));
      }
      canvas.drawOval(Rect.fromCenter(center: const Offset(100, 88), width: 70, height: 84), _fill(skin));

      if (male) {
        // A short beard along the jaw.
        canvas.drawPath(
          Path()
            ..moveTo(67, 96)
            ..cubicTo(70, 124, 86, 131, 100, 131)
            ..cubicTo(114, 131, 130, 124, 133, 96)
            ..cubicTo(126, 112, 116, 108, 100, 108)
            ..cubicTo(84, 108, 74, 112, 67, 96),
          _fill(hair.withValues(alpha: 0.55)),
        );
      }

      canvas.drawPath(
        male
            ? (Path()
                ..moveTo(64, 82)
                ..cubicTo(58, 44, 88, 36, 108, 40)
                ..cubicTo(134, 40, 142, 60, 136, 82)
                ..cubicTo(130, 66, 126, 62, 118, 60)
                ..cubicTo(100, 68, 78, 62, 72, 64)
                ..cubicTo(68, 68, 66, 74, 64, 82))
            : (Path()
                ..moveTo(63, 92)
                ..cubicTo(56, 46, 84, 42, 102, 43)
                ..cubicTo(136, 40, 144, 70, 137, 94)
                ..cubicTo(133, 74, 124, 66, 112, 56)
                ..cubicTo(100, 74, 76, 72, 68, 76)
                ..cubicTo(66, 80, 64, 86, 63, 92)),
        _fill(hair),
      );

      for (final x in [57.0, 143.0]) {
        canvas.drawCircle(Offset(x < 100 ? 80 : 120, 103), 6, _fill(const Color(0xFFD9705F).withValues(alpha: 0.22)));
      }

      final lift = listening ? -2.5 : 0.0;
      final blink = t % 4;
      final open = blink > 3.82 ? ((blink - 3.91).abs() / 0.09).clamp(0.08, 1.0) : 1.0;
      final look = thinking ? const Offset(2.5, -2.5) : Offset.zero;
      for (final x in [86.0, 114.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(x - 8, 80 + lift)
            ..quadraticBezierTo(x, 76 + lift, x + 8, 80 + lift),
          _stroke(hair, male ? 3 : 2.2),
        );
        final eye = Offset(x, 90) + look;
        canvas.drawOval(Rect.fromCenter(center: eye, width: 7.5, height: 9 * open), _fill(_ink));
        if (open > 0.6) canvas.drawCircle(eye + const Offset(1.4, -1.8), 1.3, _fill(white));
        if (male) canvas.drawCircle(Offset(x, 90), 11.5, _stroke(navy.withValues(alpha: 0.85), 1.8));
      }
      if (male) canvas.drawLine(const Offset(97.5, 89), const Offset(102.5, 89), _stroke(navy, 1.8));

      canvas.drawPath(
        Path()
          ..moveTo(100, 95)
          ..quadraticBezierTo(96, 105, 102, 105),
        _stroke(shade, 2),
      );

      const lips = Color(0xFF8E3F3A);
      if (phase == TalkPhase.speaking) {
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(100, 116), width: 15 - 3 * talk, height: 3 + 10 * talk),
          _fill(lips),
        );
      } else {
        final curve = thinking ? 116.5 : 122.0;
        canvas.drawPath(
          Path()
            ..moveTo(91, 115)
            ..quadraticBezierTo(100, curve, 109, 115),
          _stroke(lips, 2.6),
        );
      }
    });
  }

  @override
  bool shouldRepaint(_TherapistPainter old) => old.male != male || old.phase != phase;
}
