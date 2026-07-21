import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// High-level emotional state of the mascot.
enum NovaState {
  idle,
  happy,
  sad,
  thinking,
  celebrate,
  wave,
  eyesClosed,
  reading,
  trackingEmail,
  passwordShy,
}

/// A small controller that owns the mascot's reactive state and exposes
/// smooth transition tweens for use by widgets.
class NovaController extends ChangeNotifier {
  NovaState _state = NovaState.idle;
  double _typingProgress = 0.0; // 0..1 — horizontal position of caret
  int _typedLength = 0;

  NovaState get state => _state;
  double get typingProgress => _typingProgress;
  int get typedLength => _typedLength;

  void setState(NovaState s) {
    if (_state == s) return;
    _state = s;
    if (s != NovaState.trackingEmail) {
      _typingProgress = 0.0;
      _typedLength = 0;
    }
    notifyListeners();
  }

  /// Update the user's typing progress on the email/phone field. [value]
  /// should be in [0, 1] representing the cursor's relative position.
  void updateTypingProgress(double value, int length) {
    if (_state != NovaState.trackingEmail &&
        _state != NovaState.reading) {
      setState(NovaState.trackingEmail);
    }
    _typingProgress = value.clamp(0.0, 1.0);
    _typedLength = length;
    notifyListeners();
  }

  void clearTyping() {
    _typingProgress = 0.0;
    _typedLength = 0;
    notifyListeners();
  }
}

class ProfessorNovaWidget extends StatefulWidget {
  final double size;
  final Color glowColor;
  final bool enableFloat;
  final bool enableGlow;
  final bool animateOnAppear;
  final NovaState state;
  final double typingProgress;
  final NovaController? controller;
  final Duration floatDuration;
  final Duration appearDuration;

  const ProfessorNovaWidget({
    super.key,
    this.size = 200,
    this.glowColor = AppTheme.purple600,
    this.enableFloat = true,
    this.enableGlow = true,
    this.animateOnAppear = true,
    this.state = NovaState.idle,
    this.typingProgress = 0.0,
    this.controller,
    this.floatDuration = const Duration(milliseconds: 2400),
    this.appearDuration = const Duration(milliseconds: 900),
  });

  @override
  State<ProfessorNovaWidget> createState() => _ProfessorNovaWidgetState();
}

class _ProfessorNovaWidgetState extends State<ProfessorNovaWidget>
    with TickerProviderStateMixin {
  late final AnimationController _appearController;
  late final AnimationController _floatController;
  late final AnimationController _blinkController;
  late final AnimationController _mouthController;
  late final AnimationController _waveController;
  late final AnimationController _celebrateController;
  late final AnimationController _pupilDriftController;

  // Smooth interpolation for incoming state (eases transitions).
  late final AnimationController _stateBlendController;
  late NovaState _blendFrom;
  late NovaState _blendTo;
  late double _currentTypingProgress;
  late Animation<double> _typingTween;

  @override
  void initState() {
    super.initState();
    _blendFrom = widget.state;
    _blendTo = widget.state;
    _currentTypingProgress = widget.typingProgress;

    _appearController = AnimationController(
      vsync: this,
      duration: widget.appearDuration,
    );
    if (widget.animateOnAppear) {
      _appearController.forward();
    } else {
      _appearController.value = 1.0;
    }

    _floatController = AnimationController(
      vsync: this,
      duration: widget.floatDuration,
    )..repeat(reverse: true);

    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) _blinkController.reverse();
      });

    Future.doWhile(() async {
      await Future.delayed(const Duration(milliseconds: 2600));
      if (!mounted) return false;
      if (widget.state != NovaState.eyesClosed &&
          widget.state != NovaState.passwordShy) {
        _blinkController.forward();
      }
      return true;
    });

    _mouthController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      value: 1.0,
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _celebrateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _pupilDriftController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _stateBlendController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      value: 1.0,
    );
    _typingTween = AlwaysStoppedAnimation(_currentTypingProgress);

    _applyImmediateState(widget.state);

    widget.controller?.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ProfessorNovaWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
    if (oldWidget.state != widget.state) {
      _blendFrom = _blendTo;
      _blendTo = widget.state;
      _stateBlendController.forward(from: 0);
      _applyImmediateState(widget.state);
    }
    if (oldWidget.typingProgress != widget.typingProgress) {
      final prev = _currentTypingProgress;
      _currentTypingProgress = widget.typingProgress;
      _typingTween = Tween<double>(begin: prev, end: widget.typingProgress)
          .animate(CurvedAnimation(
        parent: _stateBlendController,
        curve: Curves.easeOutCubic,
      ));
      _stateBlendController.forward(from: 0);
    }
  }

  void _onControllerChanged() {
    final c = widget.controller;
    if (c == null) return;
    if (c.state != _blendTo) {
      _blendFrom = _blendTo;
      _blendTo = c.state;
      _stateBlendController.forward(from: 0);
      _applyImmediateState(c.state);
    }
    if (c.typingProgress != _currentTypingProgress) {
      final prev = _currentTypingProgress;
      _currentTypingProgress = c.typingProgress;
      _typingTween = Tween<double>(begin: prev, end: c.typingProgress)
          .animate(CurvedAnimation(
        parent: _stateBlendController,
        curve: Curves.easeOutCubic,
      ));
      _stateBlendController.forward(from: 0);
    }
  }

  void _applyImmediateState(NovaState s) {
    _mouthController.reverse();
    _blinkController.value = 0;
    _waveController.reset();
    _celebrateController.reset();

    switch (s) {
      case NovaState.happy:
      case NovaState.celebrate:
      case NovaState.wave:
      case NovaState.reading:
      case NovaState.trackingEmail:
        _mouthController.forward();
        break;
      case NovaState.passwordShy:
      case NovaState.eyesClosed:
        _blinkController.value = 1;
        break;
      case NovaState.sad:
      case NovaState.thinking:
      case NovaState.idle:
        break;
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerChanged);
    _appearController.dispose();
    _floatController.dispose();
    _blinkController.dispose();
    _mouthController.dispose();
    _waveController.dispose();
    _celebrateController.dispose();
    _pupilDriftController.dispose();
    _stateBlendController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        _appearController,
        _floatController,
        _blinkController,
        _mouthController,
        _waveController,
        _celebrateController,
        _pupilDriftController,
        _stateBlendController,
      ]),
      builder: (context, _) {
        final appear = Curves.easeOutBack.transform(_appearController.value);
        final floatY = widget.enableFloat
            ? math.sin(_floatController.value * math.pi) * 8
            : 0.0;
        final celebrateBounce =
            math.sin(_celebrateController.value * math.pi * 4) * 8;
        final drift = math.sin(_pupilDriftController.value * math.pi * 2);
        final typing = _typingTween.value;
        final blend = Curves.easeInOutCubic.transform(
          _stateBlendController.value,
        );

        return Transform.translate(
          offset: Offset(0, floatY + celebrateBounce),
          child: Transform.scale(
            scale: widget.animateOnAppear ? appear : 1.0,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: CustomPaint(
                painter: _NovaPainter(
                  glowColor: widget.glowColor,
                  enableGlow: widget.enableGlow,
                  blinkProgress: _blinkController.value,
                  mouthOpen: _mouthController.value,
                  state: _blendTo,
                  previousState: _blendFrom,
                  stateBlend: blend,
                  waveProgress: _waveController.value,
                  celebrateProgress: _celebrateController.value,
                  pupilDriftX: drift,
                  pupilDriftY: drift * 0.5,
                  typingProgress: typing,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NovaPainter extends CustomPainter {
  final Color glowColor;
  final bool enableGlow;
  final double blinkProgress;     // 0..1 (1 = eye closed)
  final double mouthOpen;         // 0..1
  final NovaState state;
  final NovaState previousState;
  final double stateBlend;        // 0..1 (0 = from, 1 = to)
  final double waveProgress;
  final double celebrateProgress;
  final double pupilDriftX;
  final double pupilDriftY;
  final double typingProgress;     // 0..1

  _NovaPainter({
    required this.glowColor,
    required this.enableGlow,
    required this.blinkProgress,
    required this.mouthOpen,
    required this.state,
    required this.previousState,
    required this.stateBlend,
    required this.waveProgress,
    required this.celebrateProgress,
    required this.pupilDriftX,
    required this.pupilDriftY,
    required this.typingProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);

    // ── Per-state derived values (interpolated from previous → current) ──
    final derived = _lerpState(previousState, state, stateBlend);
    final headTilt = derived.headTilt;          // radians
    final handCover = derived.handCover;        // 0..1
    final handRaise = derived.handRaise;        // 0..1
    final cheekBlush = derived.cheekBlush;      // 0..1
    final eyeLookX = derived.eyeLookX;          // -1..1
    final eyeLookY = derived.eyeLookY;          // -1..1
    final mouthShape = derived.mouthShape;      // 0 = flat, 1 = happy, 2 = sad
    final browShape = derived.browShape;        // 0..4
    final blink = blinkProgress.clamp(0.0, 1.0);

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(headTilt);
    canvas.translate(-c.dx, -c.dy);

    // ── Glow ───────────────────────────────
    if (enableGlow) {
      final glow = Paint()
        ..shader = RadialGradient(
          colors: [glowColor.withValues(alpha: 0.35), glowColor.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c, radius: w * 0.55));
      canvas.drawCircle(c, w * 0.55, glow);
    }

    // ── Hands (drawn BEFORE the body so the body covers part of the wrist) ──
    if (handCover > 0.02) {
      _drawHand(
        canvas,
        Offset(c.dx - w * 0.18, c.dy - h * 0.06),
        0.0,
        w * 0.18,
        handCover,
      );
      _drawHand(
        canvas,
        Offset(c.dx + w * 0.18, c.dy - h * 0.06),
        0.0,
        w * 0.18,
        handCover,
      );
    } else if (handRaise > 0.02) {
      _drawHand(
        canvas,
        Offset(c.dx + w * 0.36, c.dy + h * 0.05),
        math.sin(waveProgress * math.pi * 4) * 0.4,
        w * 0.18,
        handRaise,
      );
    }

    // ── Body (capsule) ─────────────────────
    final bodyRect = Rect.fromCenter(
      center: c.translate(0, 14),
      width: w * 0.62,
      height: h * 0.72,
    );
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFB79CFF), AppTheme.purple600, AppTheme.purple800],
      ).createShader(bodyRect);
    final rrect = RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.32));
    canvas.drawRRect(rrect, bodyPaint);

    // ── Head highlight ─────────────────────
    final headHighlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.18);
    final headRect = Rect.fromCenter(
      center: c.translate(0, -h * 0.18),
      width: w * 0.55,
      height: h * 0.32,
    );
    canvas.drawOval(headRect, headHighlight);

    // ── Glasses ───────────────────────────
    final glassesPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final eyeY = c.dy - h * 0.06;
    final eyeOffsetX = w * 0.14;
    final eyeR = w * 0.13;
    final leftEye = Offset(c.dx - eyeOffsetX, eyeY);
    final rightEye = Offset(c.dx + eyeOffsetX, eyeY);

    canvas.drawCircle(leftEye, eyeR, glassesPaint);
    canvas.drawCircle(rightEye, eyeR, glassesPaint);

    // Bridge
    final bridge = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(leftEye.dx + eyeR * 0.85, eyeY),
      Offset(rightEye.dx - eyeR * 0.85, eyeY),
      bridge,
    );

    // Pupils (with blink squash and per-state look direction)
    final eyeOpen = 1 - blink;
    if (eyeOpen > 0.05) {
      final pupilPaint = Paint()..color = AppTheme.purple900;
      final pupilR = eyeR * 0.45;
      final baseOffsetX = pupilR * 0.55 * eyeLookX + pupilR * 0.15 * pupilDriftX;
      final baseOffsetY = pupilR * 0.55 * eyeLookY + pupilR * 0.15 * pupilDriftY;

      // Clamp so the pupil stays inside the eye glass
      final maxOffset = eyeR - pupilR - 2;
      final dx = baseOffsetX.clamp(-maxOffset, maxOffset);
      final dy = baseOffsetY.clamp(-maxOffset, maxOffset);

      final leftPupil = leftEye.translate(dx, dy);
      final rightPupil = rightEye.translate(dx, dy);

      canvas.save();
      canvas.clipRect(Rect.fromCenter(
        center: leftPupil,
        width: pupilR * 2,
        height: pupilR * 2 * eyeOpen,
      ));
      canvas.drawCircle(leftPupil, pupilR, pupilPaint);
      canvas.restore();

      canvas.save();
      canvas.clipRect(Rect.fromCenter(
        center: rightPupil,
        width: pupilR * 2,
        height: pupilR * 2 * eyeOpen,
      ));
      canvas.drawCircle(rightPupil, pupilR, pupilPaint);
      canvas.restore();

      // Sparkle
      final sparkle = Paint()..color = Colors.white;
      canvas.drawCircle(
        leftPupil.translate(-pupilR * 0.3, -pupilR * 0.3),
        pupilR * 0.25,
        sparkle,
      );
      canvas.drawCircle(
        rightPupil.translate(-pupilR * 0.3, -pupilR * 0.3),
        pupilR * 0.25,
        sparkle,
      );
    }

    // ── Eyebrows ──────────────────────────
    final browPaint = Paint()
      ..color = AppTheme.purple900
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.028
      ..strokeCap = StrokeCap.round;
    _drawBrow(
      canvas,
      browPaint,
      leftEye.translate(0, -eyeR * 0.85),
      browShape,
      true,
    );
    _drawBrow(
      canvas,
      browPaint,
      rightEye.translate(0, -eyeR * 0.85),
      browShape,
      false,
    );

    // ── Mouth ──────────────────────────────
    final mouthCenter = Offset(c.dx, c.dy + h * 0.16);
    _drawMouth(canvas, mouthCenter, w, mouthShape, mouthOpen);

    // ── Cheeks (blush) ─────────────────────
    if (cheekBlush > 0.02) {
      final cheek = Paint()..color = AppTheme.wrong.withValues(alpha: 0.45 * cheekBlush);
      canvas.drawCircle(
        leftEye.translate(-eyeR * 0.4, eyeR * 1.0),
        w * 0.045,
        cheek,
      );
      canvas.drawCircle(
        rightEye.translate(eyeR * 0.4, eyeR * 1.0),
        w * 0.045,
        cheek,
      );
    }

    // ── Celebrate stars ───────────────────
    if (state == NovaState.celebrate && celebrateProgress > 0) {
      _drawCelebrateStars(canvas, size);
    }

    canvas.restore();
  }

  // Helpers ───────────────────────────────────
  _DerivedState _lerpState(NovaState from, NovaState to, double t) {
    final a = _resolve(from);
    final b = _resolve(to);
    return _DerivedState(
      headTilt: _lerp(a.headTilt, b.headTilt, t),
      handCover: _lerp(a.handCover, b.handCover, t),
      handRaise: _lerp(a.handRaise, b.handRaise, t),
      cheekBlush: _lerp(a.cheekBlush, b.cheekBlush, t),
      eyeLookX: _lerp(a.eyeLookX, b.eyeLookX, t),
      eyeLookY: _lerp(a.eyeLookY, b.eyeLookY, t),
      mouthShape: _lerp(a.mouthShape, b.mouthShape, t),
      browShape: _lerp(a.browShape, b.browShape, t),
    );
  }

  _DerivedState _resolve(NovaState s) {
    switch (s) {
      case NovaState.idle:
        return const _DerivedState(
          headTilt: 0.0,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 0.0,
          eyeLookX: 0.0,
          eyeLookY: 0.0,
          mouthShape: 0.0,
          browShape: 0.0,
        );
      case NovaState.happy:
        return const _DerivedState(
          headTilt: 0.0,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 1.0,
          eyeLookX: 0.0,
          eyeLookY: 0.0,
          mouthShape: 1.0,
          browShape: 1.0,
        );
      case NovaState.celebrate:
        return const _DerivedState(
          headTilt: -0.05,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 1.0,
          eyeLookX: 0.0,
          eyeLookY: 0.0,
          mouthShape: 1.0,
          browShape: 1.0,
        );
      case NovaState.sad:
        return const _DerivedState(
          headTilt: 0.08,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 0.0,
          eyeLookX: -0.4,
          eyeLookY: 0.3,
          mouthShape: 2.0,
          browShape: 3.0,
        );
      case NovaState.thinking:
        return const _DerivedState(
          headTilt: 0.06,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 0.0,
          eyeLookX: 0.4,
          eyeLookY: 0.2,
          mouthShape: 0.0,
          browShape: 4.0,
        );
      case NovaState.wave:
        return const _DerivedState(
          headTilt: -0.05,
          handCover: 0.0,
          handRaise: 1.0,
          cheekBlush: 0.7,
          eyeLookX: 0.0,
          eyeLookY: 0.0,
          mouthShape: 1.0,
          browShape: 1.0,
        );
      case NovaState.eyesClosed:
      case NovaState.passwordShy:
        return const _DerivedState(
          headTilt: 0.05,
          handCover: 1.0,
          handRaise: 0.0,
          cheekBlush: 0.8,
          eyeLookX: 0.0,
          eyeLookY: 0.0,
          mouthShape: 1.0,
          browShape: 0.0,
        );
      case NovaState.reading:
        return const _DerivedState(
          headTilt: 0.04,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 0.0,
          eyeLookX: 0.0,
          eyeLookY: 0.7,
          mouthShape: 0.5,
          browShape: 0.0,
        );
      case NovaState.trackingEmail:
        // The eyeLookX is driven by typingProgress externally.
        return _DerivedState(
          headTilt: 0.04,
          handCover: 0.0,
          handRaise: 0.0,
          cheekBlush: 0.0,
          eyeLookX: -1.0 + 2.0 * typingProgress, // -1..1
          eyeLookY: 0.5,
          mouthShape: 0.5,
          browShape: 0.0,
        );
    }
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  void _drawBrow(Canvas c, Paint p, Offset center, double shape, bool isLeft) {
    const len = 14.0;
    Offset p1;
    Offset p2;
    // shape: 0=neutral, 1=arched-happy, 2=neutral, 3=sad, 4=thinking
    if (shape < 0.5) {
      p1 = center.translate(-len / 2, 4);
      p2 = center.translate(len / 2, 4);
    } else if (shape < 1.5) {
      p1 = center.translate(-len / 2, 2);
      p2 = center.translate(len / 2, 2);
    } else if (shape < 2.5) {
      p1 = center.translate(-len / 2, 4);
      p2 = center.translate(len / 2, 4);
    } else if (shape < 3.5) {
      p1 = center.translate(-len / 2, 6);
      p2 = center.translate(len / 2, -2);
    } else {
      if (isLeft) {
        p1 = center.translate(-len / 2, 6);
        p2 = center.translate(len / 2, -2);
      } else {
        p1 = center.translate(-len / 2, 4);
        p2 = center.translate(len / 2, 4);
      }
    }
    c.drawLine(p1, p2, p);
  }

  void _drawMouth(
    Canvas c,
    Offset center,
    double w,
    double shape,
    double openAmount,
  ) {
    final paint = Paint()
      ..color = AppTheme.purple900
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final clamped = shape.clamp(0.0, 2.0);
    if (clamped < 0.5) {
      // Neutral flat
      path.moveTo(center.dx - 10, center.dy);
      path.lineTo(center.dx + 10, center.dy);
    } else if (clamped < 1.5) {
      // Happy smile
      final depth = 6 + 6 * openAmount;
      path.moveTo(center.dx - 12, center.dy);
      path.quadraticBezierTo(center.dx, center.dy + depth, center.dx + 12, center.dy);
    } else {
      // Sad
      path.moveTo(center.dx - 12, center.dy + 4);
      path.quadraticBezierTo(center.dx, center.dy - 4, center.dx + 12, center.dy + 4);
    }
    c.drawPath(path, paint);
  }

  void _drawHand(Canvas c, Offset center, double angle, double size, double alpha) {
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle);
    final hand = Paint()
      ..shader = const LinearGradient(
        colors: [AppTheme.purple300, AppTheme.purple500],
      ).createShader(Rect.fromCenter(
        center: Offset.zero,
        width: size * 2,
        height: size * 2,
      ));
    hand.color = hand.color.withValues(alpha: alpha);
    c.drawCircle(Offset.zero, size * 0.85, hand);
    c.restore();
  }

  void _drawCelebrateStars(Canvas c, Size size) {
    final p = celebrateProgress;
    final stars = Paint()..color = AppTheme.warning.withValues(alpha: 1 - p);
    final positions = [
      Offset(size.width * 0.10, size.height * 0.10),
      Offset(size.width * 0.90, size.height * 0.12),
      Offset(size.width * 0.15, size.height * 0.85),
      Offset(size.width * 0.85, size.height * 0.80),
      Offset(size.width * 0.50, size.height * 0.05),
    ];
    for (final pos in positions) {
      final r = 4 + (math.sin(p * math.pi * 3) + 1) * 3;
      c.drawCircle(pos, r, stars);
    }
  }

  @override
  bool shouldRepaint(covariant _NovaPainter old) =>
      old.blinkProgress != blinkProgress ||
      old.mouthOpen != mouthOpen ||
      old.state != state ||
      old.previousState != previousState ||
      old.stateBlend != stateBlend ||
      old.waveProgress != waveProgress ||
      old.celebrateProgress != celebrateProgress ||
      old.enableGlow != enableGlow ||
      old.glowColor != glowColor ||
      old.pupilDriftX != pupilDriftX ||
      old.pupilDriftY != pupilDriftY ||
      old.typingProgress != typingProgress;
}

class _DerivedState {
  final double headTilt;
  final double handCover;
  final double handRaise;
  final double cheekBlush;
  final double eyeLookX;
  final double eyeLookY;
  final double mouthShape;
  final double browShape;

  const _DerivedState({
    required this.headTilt,
    required this.handCover,
    required this.handRaise,
    required this.cheekBlush,
    required this.eyeLookX,
    required this.eyeLookY,
    required this.mouthShape,
    required this.browShape,
  });
}
