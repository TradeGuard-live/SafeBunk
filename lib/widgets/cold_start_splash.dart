import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Process-lifetime guard ensuring the launch animation plays only on a fresh
/// cold start (when the app was not already in RAM) and never replays when
/// resuming from background / RAM.
class ColdStartSplashTracker {
  ColdStartSplashTracker._();

  static bool _hasPlayedInProcess = false;

  static bool get shouldPlay => !_hasPlayedInProcess;

  static void markPlayed() {
    _hasPlayedInProcess = true;
  }

  @visibleForTesting
  static void resetForTesting() {
    _hasPlayedInProcess = false;
  }
}

/// Wraps [child] and displays the SafeBunk launch animation once per cold
/// process start. Resuming the app while it remains in RAM skips the animation.
class ColdStartSplashGate extends StatefulWidget {
  final Widget child;
  final bool? forceShowSplash;

  const ColdStartSplashGate({
    super.key,
    required this.child,
    this.forceShowSplash,
  });

  @override
  State<ColdStartSplashGate> createState() => _ColdStartSplashGateState();
}

class _ColdStartSplashGateState extends State<ColdStartSplashGate>
    with SingleTickerProviderStateMixin {
  static const int _totalFrames = 41;
  static const int _animFps = 14;
  static const int _animMs = (_totalFrames * 1000) ~/ _animFps; // ~2928ms
  static const int _fadeOutMs = 280;
  static const double _animFraction = _animMs / (_animMs + _fadeOutMs);

  late final bool _showSplash;
  AnimationController? _controller;
  bool _splashFinished = false;

  @override
  void initState() {
    super.initState();
    _showSplash = widget.forceShowSplash ?? ColdStartSplashTracker.shouldPlay;

    if (_showSplash) {
      ColdStartSplashTracker.markPlayed();
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: _animMs + _fadeOutMs),
      )
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() {
              _splashFinished = true;
            });
          }
        })
        ..forward();
    } else {
      _splashFinished = true;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_splashFinished || _controller == null) {
      return widget.child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        AnimatedBuilder(
          animation: _controller!,
          builder: (context, _) {
            final t = _controller!.value;
            final animT = (t / _animFraction).clamp(0.0, 1.0);
            final fadeT = t <= _animFraction
                ? 0.0
                : ((t - _animFraction) / (1.0 - _animFraction)).clamp(0.0, 1.0);
            final overlayOpacity = 1.0 - _SplashEase.outCubic(fadeT);

            return Opacity(
              opacity: overlayOpacity,
              child: AbsorbPointer(
                child: ColoredBox(
                  color: const Color(0xFF07121B),
                  child: CustomPaint(
                    painter: _SafeBunkSplashPainter(progress: animT),
                    size: Size.infinite,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SplashEase {
  static double clamp(double v, double min, double max) =>
      v < min ? min : (v > max ? max : v);

  static double norm(double v, double a, double b) =>
      clamp((v - a) / (b - a), 0.0, 1.0);

  static double lerp(double a, double b, double t) => a + (b - a) * t;

  static double outCubic(double t) => 1.0 - math.pow(1.0 - t, 3).toDouble();

  static double inOutCubic(double t) => t < 0.5
      ? 4.0 * t * t * t
      : 1.0 - math.pow(-2.0 * t + 2.0, 3).toDouble() / 2.0;

  static double outBack(double t, [double overshoot = 1.70158]) {
    final c3 = overshoot + 1.0;
    final tm1 = t - 1.0;
    return 1.0 + c3 * tm1 * tm1 * tm1 + overshoot * tm1 * tm1;
  }
}

class _SafeBunkSplashPainter extends CustomPainter {
  static const int totalFrames = 41;
  static const double stageSplitFrame = 28.0;
  static const bool onionSkin = true;

  final double progress;

  const _SafeBunkSplashPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final frame = progress * totalFrames;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final baseIconSize = math.min(size.width, size.height).clamp(240.0, 520.0) *
        0.38;

    // Subtle ambient radial glow on #07121B canvas
    final auraAlpha = _SplashEase.outCubic(_SplashEase.norm(frame, 4, 24)) *
        0.22;
    if (auraAlpha > 0.005) {
      final auraPaint = Paint()
        ..shader = ui.Gradient.radial(
          center,
          baseIconSize * 1.45,
          [
            Color.fromRGBO(20, 108, 108, auraAlpha),
            const Color.fromRGBO(7, 18, 27, 0),
          ],
        );
      canvas.drawCircle(center, baseIconSize * 1.45, auraPaint);
    }

    // Onion-skin ghost frames during Stage 1 entry motion
    if (onionSkin && frame > 1.5 && frame < stageSplitFrame) {
      _drawFrameIcon(canvas, center, baseIconSize, frame - 3.0, 0.08);
      _drawFrameIcon(canvas, center, baseIconSize, frame - 1.5, 0.16);
    }

    // Main icon
    _drawFrameIcon(canvas, center, baseIconSize, frame, 1.0);

    // Stage 2 (frames 28..41): Reveal "SafeBunk" wordmark + subtitle
    if (frame > stageSplitFrame) {
      final textT = _SplashEase.outCubic(
        _SplashEase.norm(frame, stageSplitFrame + 1.5, 37.0),
      );
      final subT = _SplashEase.outCubic(
        _SplashEase.norm(frame, stageSplitFrame + 4.5, 40.0),
      );

      final iconFinalY = center.dy - baseIconSize * 0.24;
      final wordmarkTop = iconFinalY + baseIconSize * 0.56;

      if (textT > 0.01) {
        final slideY = _SplashEase.lerp(18.0, 0.0, textT);
        final titlePainter = TextPainter(
          text: TextSpan(
            text: 'SafeBunk',
            style: TextStyle(
              fontSize: (baseIconSize * 0.24).clamp(28.0, 44.0),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: Color.fromRGBO(236, 254, 255, textT),
              shadows: [
                Shadow(
                  color: Color.fromRGBO(110, 231, 183, 0.35 * textT),
                  blurRadius: 18,
                ),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        titlePainter.paint(
          canvas,
          Offset(
            center.dx - titlePainter.width * 0.5,
            wordmarkTop + slideY,
          ),
        );

        if (subT > 0.01) {
          final subSlideY = _SplashEase.lerp(10.0, 0.0, subT);
          final subPainter = TextPainter(
            text: TextSpan(
              text: 'SMART ATTENDANCE',
              style: TextStyle(
                fontSize: (baseIconSize * 0.078).clamp(10.5, 14.0),
                fontWeight: FontWeight.w700,
                letterSpacing: 3.2,
                color: Color.fromRGBO(110, 231, 183, 0.85 * subT),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();

          subPainter.paint(
            canvas,
            Offset(
              center.dx - subPainter.width * 0.5,
              wordmarkTop + titlePainter.height + 6.0 + subSlideY,
            ),
          );
        }
      }
    }
  }

  void _drawFrameIcon(
    Canvas canvas,
    Offset center,
    double baseSize,
    double frame,
    double alphaMultiplier,
  ) {
    if (frame <= 0) return;

    final entryT = _SplashEase.norm(frame, 0.0, 18.0);
    final stage1Scale = _SplashEase.lerp(
      0.62,
      1.0,
      _SplashEase.outBack(entryT, 1.35),
    );
    final stage1Y = _SplashEase.lerp(
      18.0,
      0.0,
      _SplashEase.outCubic(_SplashEase.norm(frame, 0.0, 16.0)),
    );

    final stage2MoveT = frame <= stageSplitFrame
        ? 0.0
        : _SplashEase.inOutCubic(
            _SplashEase.norm(frame, stageSplitFrame, 36.0),
          );

    final iconScale =
        stage1Scale * _SplashEase.lerp(1.0, 0.90, stage2MoveT);
    final yOffset = stage1Y +
        _SplashEase.lerp(0.0, -baseSize * 0.24, stage2MoveT);

    final drawProgress = _SplashEase.norm(frame, 1.5, 26.5);
    final baseAlpha =
        _SplashEase.outCubic(_SplashEase.norm(frame, 0.0, 6.0)) *
        alphaMultiplier;

    final glowPeak = _SplashEase.norm(frame, 18.0, 29.0);
    final glowSettle = frame <= 29.0
        ? glowPeak * 0.95
        : _SplashEase.lerp(
            0.95,
            0.32,
            _SplashEase.outCubic(_SplashEase.norm(frame, 29.0, 41.0)),
          );

    _drawSafeBunkIcon(
      canvas,
      x: center.dx,
      y: center.dy + yOffset,
      size: baseSize,
      alpha: baseAlpha,
      drawProgress: drawProgress,
      iconScale: iconScale,
      innerScale: 1.0,
      glowStrength: alphaMultiplier < 1.0 ? 0.0 : glowSettle,
    );
  }

  Path _traceSquircle(double cx, double cy, double size, double exponent) {
    final half = size * 0.5;
    final n = exponent;
    const steps = 64;
    final path = Path();
    for (int i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2.0;
      final cosA = math.cos(a);
      final sinA = math.sin(a);
      final x =
          cx + half * cosA.sign * math.pow(cosA.abs(), 2.0 / n).toDouble();
      final y =
          cy + half * sinA.sign * math.pow(sinA.abs(), 2.0 / n).toDouble();
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  Path _traceInnerBookShield(double w, double h) {
    final hw = w * 0.5;
    final topY = -h * 0.34;
    final shoulderY = h * 0.08;
    final botY = h * 0.45;

    final path = Path()
      ..moveTo(0, topY + h * 0.085)
      ..quadraticBezierTo(hw * 0.55, topY - h * 0.03, hw, topY + h * 0.04)
      ..lineTo(hw, shoulderY)
      ..cubicTo(hw, h * 0.28, hw * 0.45, h * 0.38, 0, botY)
      ..cubicTo(-hw * 0.45, h * 0.38, -hw, h * 0.28, -hw, shoulderY)
      ..lineTo(-hw, topY + h * 0.04)
      ..quadraticBezierTo(-hw * 0.55, topY - h * 0.03, 0, topY + h * 0.085)
      ..close();
    return path;
  }

  void _drawSafeBunkIcon(
    Canvas canvas, {
    required double x,
    required double y,
    required double size,
    required double alpha,
    required double drawProgress,
    required double iconScale,
    required double innerScale,
    required double glowStrength,
  }) {
    final clampedAlpha = _SplashEase.clamp(alpha, 0.0, 1.0);
    if (size <= 1 || clampedAlpha <= 0.01) return;

    canvas.save();
    canvas.translate(x, y);
    canvas.scale(iconScale, iconScale);

    // Layer group opacity
    if (clampedAlpha < 0.999) {
      canvas.saveLayer(
        Rect.fromCenter(
          center: Offset.zero,
          width: size * 1.8,
          height: size * 1.8,
        ),
        Paint()..color = Color.fromRGBO(255, 255, 255, clampedAlpha),
      );
    }

    // Deep Teal-to-Midnight Navy Squircle Tile
    final squirclePath = _traceSquircle(0, 0, size, 4.0);
    final shadowColor = glowStrength > 0.01
        ? Color.fromRGBO(110, 231, 183, 0.38 * glowStrength)
        : const Color.fromRGBO(0, 0, 0, 0.52);
    final shadowBlur = size * (0.22 + glowStrength * 0.24);
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowBlur * 0.5);
    canvas.save();
    canvas.translate(0, size * 0.08);
    canvas.drawPath(squirclePath, shadowPaint);
    canvas.restore();

    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, -size * 0.5),
        Offset(0, size * 0.5),
        const [
          Color(0xFF125357),
          Color(0xFF082A3B),
          Color(0xFF041222),
        ],
        const [0.0, 0.52, 1.0],
      );
    canvas.drawPath(squirclePath, bgPaint);

    // Subtle Rim Highlight
    final rimPath = _traceSquircle(0, 0, size - 1.5, 4.0);
    final rimAlpha = glowStrength > 0.01
        ? 0.4 + glowStrength * 0.5
        : 0.22;
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, size * 0.018)
      ..color = Color.fromRGBO(110, 231, 183, rimAlpha);
    canvas.drawPath(rimPath, rimPaint);

    // Emblem: Open-Top U-Shield + Inner Book Shield + Graduation Cap + Checklist
    canvas.save();
    canvas.scale(innerScale, innerScale);

    final ew = size * 0.58;
    final eh = size * 0.68;

    final mintShader = ui.Gradient.linear(
      Offset(-ew * 0.5, -eh * 0.5),
      Offset(ew * 0.5, eh * 0.5),
      const [
        Color(0xFFECFEFF),
        Color(0xFFA7F3D0),
        Color(0xFF5EEAD4),
      ],
      const [0.0, 0.45, 1.0],
    );

    // 1. Outer Open-Top Shield Frame
    final pOuter = _SplashEase.outCubic(_SplashEase.norm(drawProgress, 0.0, 0.55));
    if (pOuter > 0.01) {
      canvas.save();
      final frameW = math.max(3.0, size * 0.044);
      final hw = ew * 0.5;
      final topY = -eh * 0.27;
      final shoulderY = eh * 0.11;
      final botY = eh * 0.51;
      final capGap = ew * 0.22;

      final clipTop = topY - frameW;
      final clipH = (botY - topY + frameW * 2) * pOuter;
      canvas.clipRect(Rect.fromLTWH(-ew, clipTop, ew * 2, clipH));

      if (glowStrength > 0.01) {
        final glowStroke = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameW
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color.fromRGBO(110, 231, 183, 0.5 * glowStrength)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            size * 0.07 * glowStrength,
          );
        _drawOuterUShieldHalf(canvas, capGap, hw, topY, shoulderY, eh, botY, glowStroke, left: true);
        _drawOuterUShieldHalf(canvas, capGap, hw, topY, shoulderY, eh, botY, glowStroke, left: false);
      }

      final framePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = frameW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = mintShader;

      _drawOuterUShieldHalf(canvas, capGap, hw, topY, shoulderY, eh, botY, framePaint, left: true);
      _drawOuterUShieldHalf(canvas, capGap, hw, topY, shoulderY, eh, botY, framePaint, left: false);
      canvas.restore();
    }

    // 2. Inner Two-Tone Open-Book Shield Body
    final pBook = _SplashEase.outCubic(_SplashEase.norm(drawProgress, 0.12, 0.65));
    if (pBook > 0.01) {
      final bw = ew * 0.77;
      final bh = eh * 0.96;
      final bookPath = _traceInnerBookShield(bw, bh);

      canvas.saveLayer(
        Rect.fromCenter(center: Offset.zero, width: bw * 1.4, height: bh * 1.4),
        Paint()..color = Color.fromRGBO(255, 255, 255, pBook),
      );
      canvas.save();
      canvas.clipPath(bookPath);

      final leftPagePaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(-bw * 0.5, -bh * 0.35),
          Offset(0, bh * 0.45),
          const [Color(0xFF13575A), Color(0xFF082536)],
        );
      canvas.drawRect(Rect.fromLTWH(-bw, -bh, bw, bh * 2), leftPagePaint);

      final rightPagePaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, -bh * 0.35),
          Offset(bw * 0.5, bh * 0.45),
          const [Color(0xFF2B8A7E), Color(0xFF0D3B49)],
        );
      canvas.drawRect(Rect.fromLTWH(0, -bh, bw, bh * 2), rightPagePaint);

      // Subtle center spine crease
      final spinePaint = Paint()
        ..color = const Color.fromRGBO(4, 18, 34, 0.35)
        ..strokeWidth = math.max(1.0, size * 0.01);
      canvas.drawLine(Offset(0, -bh * 0.255), Offset(0, bh * 0.45), spinePaint);
      canvas.restore();

      final innerOutline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, size * 0.014)
        ..color = const Color.fromRGBO(167, 243, 208, 0.35);
      canvas.drawPath(bookPath, innerOutline);
      canvas.restore();
    }

    // 3. Graduation Cap & Tassel at Top Center
    final pCap = _SplashEase.outBack(_SplashEase.norm(drawProgress, 0.18, 0.72), 1.45);
    if (pCap > 0.01) {
      canvas.save();
      final capCy = -eh * 0.36;
      canvas.translate(0, capCy);
      canvas.scale(pCap, pCap);

      final capW = ew * 0.68;
      final capH = eh * 0.21;

      final mortarPath = Path()
        ..moveTo(0, -capH * 0.55)
        ..lineTo(capW * 0.5, 0)
        ..lineTo(0, capH * 0.55)
        ..lineTo(-capW * 0.5, 0)
        ..close();

      final capTopPaint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(-capW * 0.5, -capH * 0.5),
          Offset(capW * 0.5, capH * 0.5),
          const [Color(0xFF6EE7B7), Color(0xFF1D6A68), Color(0xFFA7F3D0)],
          const [0.0, 0.5, 1.0],
        );
      canvas.drawPath(mortarPath, capTopPaint);
      canvas.drawPath(
        mortarPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, size * 0.016)
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFA7F3D0),
      );

      final skullW = capW * 0.46;
      final skullPath = Path()
        ..moveTo(-skullW * 0.5, capH * 0.28)
        ..lineTo(-skullW * 0.5, capH * 0.72)
        ..lineTo(0, capH * 1.02)
        ..lineTo(skullW * 0.5, capH * 0.72)
        ..lineTo(skullW * 0.5, capH * 0.28)
        ..lineTo(0, capH * 0.55)
        ..close();
      canvas.drawPath(skullPath, Paint()..color = const Color(0xFF0D3E48));
      canvas.drawPath(
        skullPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, size * 0.016)
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF6EE7B7),
      );

      // Tassel cord + bulb on the right side
      final tasselX = capW * 0.42;
      canvas.drawLine(
        Offset(tasselX, capH * 0.08),
        Offset(tasselX, capH * 0.78),
        Paint()
          ..color = const Color(0xFFA7F3D0)
          ..strokeWidth = math.max(1.8, size * 0.02)
          ..strokeCap = StrokeCap.round,
      );

      final bulbRect = Rect.fromCenter(
        center: Offset(tasselX, capH * 0.90),
        width: math.max(3.6, size * 0.036),
        height: math.max(5.5, size * 0.056),
      );
      canvas.drawOval(bulbRect, Paint()..color = const Color(0xFFA7F3D0));
      canvas.restore();
    }

    // 4. Checklist inside the book shield (3 staggered checkmarks + bars)
    final strokeW = math.max(2.2, size * 0.028);
    for (int i = 0; i < 3; i++) {
      final rowStart = 0.40 + i * 0.12;
      final rowEnd = rowStart + 0.28;
      final pCheck = _SplashEase.outCubic(
        _SplashEase.norm(drawProgress, rowStart, rowStart + 0.20),
      );
      final pBar = _SplashEase.outCubic(
        _SplashEase.norm(drawProgress, rowStart + 0.07, rowEnd),
      );
      final rowY = eh * (-0.07 + i * 0.145);

      if (pCheck > 0.01) {
        final cx = -ew * 0.185;
        final p1 = Offset(cx - ew * 0.070, rowY - eh * 0.005);
        final p2 = Offset(cx - ew * 0.022, rowY + eh * 0.036);
        final p3 = Offset(cx + ew * 0.062, rowY - eh * 0.042);

        final checkPath = Path()..moveTo(p1.dx, p1.dy);
        if (pCheck <= 0.42) {
          final segT = pCheck / 0.42;
          checkPath.lineTo(
            _SplashEase.lerp(p1.dx, p2.dx, segT),
            _SplashEase.lerp(p1.dy, p2.dy, segT),
          );
        } else {
          final segT = (pCheck - 0.42) / 0.58;
          checkPath.lineTo(p2.dx, p2.dy);
          checkPath.lineTo(
            _SplashEase.lerp(p2.dx, p3.dx, segT),
            _SplashEase.lerp(p2.dy, p3.dy, segT),
          );
        }

        // Subtle shadow behind checkmark
        canvas.save();
        canvas.translate(0, strokeW * 0.35);
        canvas.drawPath(
          checkPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..color = const Color.fromRGBO(4, 18, 34, 0.45),
        );
        canvas.restore();

        canvas.drawPath(
          checkPath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round
            ..shader = ui.Gradient.linear(
              p1,
              p3,
              const [Color(0xFF6EE7B7), Color(0xFFA7F3D0)],
            ),
        );
      }

      if (pBar > 0.01) {
        final x0 = -ew * 0.045;
        final x1 = _SplashEase.lerp(x0, ew * 0.245, pBar);
        canvas.drawLine(
          Offset(x0, rowY + strokeW * 0.35),
          Offset(x1, rowY + strokeW * 0.35),
          Paint()
            ..strokeWidth = strokeW * 0.92
            ..strokeCap = StrokeCap.round
            ..color = const Color.fromRGBO(4, 18, 34, 0.40),
        );
        canvas.drawLine(
          Offset(x0, rowY),
          Offset(x1, rowY),
          Paint()
            ..strokeWidth = strokeW * 0.92
            ..strokeCap = StrokeCap.round
            ..shader = mintShader,
        );
      }
    }

    canvas.restore(); // innerScale

    if (clampedAlpha < 0.999) {
      canvas.restore(); // saveLayer
    }

    canvas.restore();
  }

  void _drawOuterUShieldHalf(
    Canvas canvas,
    double capGap,
    double hw,
    double topY,
    double shoulderY,
    double eh,
    double botY,
    Paint paint, {
    required bool left,
  }) {
    final s = left ? -1.0 : 1.0;
    final path = Path()
      ..moveTo(s * capGap, topY)
      ..lineTo(s * hw, topY)
      ..lineTo(s * hw, shoulderY)
      ..cubicTo(s * hw, eh * 0.33, s * hw * 0.46, eh * 0.44, 0, botY);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SafeBunkSplashPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
