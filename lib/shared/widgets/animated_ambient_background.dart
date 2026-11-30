import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Interactive animated ambient background tailored for both Light and Dark themes.
///
/// In Light Mode, renders a crisp ice-white canvas (`#F4F9FC` to `#EBF5FB`) with
/// smoothly drifting sky-blue, ocean-cyan, and soft azure glowing orbs and gentle
/// wave ribbons that react subtly to mouse hover or touch movement.
/// In Dark Mode, preserves a deep slate canvas (`#0B1215`) with glowing cyan,
/// indigo, and emerald aurora orbs, ambient waves, and drifting particles.
class AnimatedAmbientBackground extends StatefulWidget {
  final Widget child;
  final double intensity;
  final bool showParticles;

  const AnimatedAmbientBackground({
    super.key,
    required this.child,
    this.intensity = 1.0,
    this.showParticles = true,
  });

  @override
  State<AnimatedAmbientBackground> createState() =>
      _AnimatedAmbientBackgroundState();
}

class _AnimatedAmbientBackgroundState extends State<AnimatedAmbientBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Offset _targetPointer = const Offset(0.5, 0.35);
  Offset _currentPointer = const Offset(0.5, 0.35);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _updatePointer(Offset localPosition) {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;
    final size = renderObject.size;
    if (size.width <= 0 || size.height <= 0) return;

    _targetPointer = Offset(
      (localPosition.dx / size.width).clamp(0.0, 1.0),
      (localPosition.dy / size.height).clamp(0.0, 1.0),
    );
  }

  void _resetPointer() {
    _targetPointer = const Offset(0.5, 0.35);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return MouseRegion(
      opaque: false,
      onHover: (event) => _updatePointer(event.localPosition),
      onExit: (_) => _resetPointer(),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) => _updatePointer(event.localPosition),
        onPointerMove: (event) => _updatePointer(event.localPosition),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      _currentPointer = Offset.lerp(
                        _currentPointer,
                        _targetPointer,
                        0.06,
                      )!;
                      return CustomPaint(
                        painter: _AmbientBackgroundPainter(
                          progress: _controller.value,
                          isDark: isDark,
                          intensity: widget.intensity,
                          showParticles: widget.showParticles,
                          pointerOffset: _currentPointer,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

class _AmbientBackgroundPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  final double intensity;
  final bool showParticles;
  final Offset pointerOffset;

  const _AmbientBackgroundPainter({
    required this.progress,
    required this.isDark,
    required this.intensity,
    required this.showParticles,
    required this.pointerOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final t = progress * 2 * math.pi;
    final px = pointerOffset.dx - 0.5;
    final py = pointerOffset.dy - 0.5;
    final minDim = math.min(size.width, size.height);
    final maxDim = math.max(size.width, size.height);

    // 1. Base Canvas Gradient
    final baseGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: isDark
          ? const [
              Color(0xFF080E12),
              AppColors.darkBg,
              Color(0xFF0E1920),
            ]
          : const [
              Color(0xFFF4F9FC),
              Color(0xFFEFF7FC),
              Color(0xFFEBF5FB),
            ],
    );
    canvas.drawRect(rect, Paint()..shader = baseGradient.createShader(rect));

    // 2. Floating Ambient Glowing Orbs
    if (isDark) {
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.20 + 0.12 * math.sin(t) + px * 0.08),
          size.height * (0.22 + 0.10 * math.cos(t) + py * 0.06),
        ),
        radius: maxDim * 0.50,
        color: AppColors.primaryCyan,
        opacity: 0.16 * intensity,
      );
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.80 + 0.11 * math.cos(t + 0.6) - px * 0.08),
          size.height * (0.30 + 0.12 * math.sin(t + 0.9) - py * 0.06),
        ),
        radius: maxDim * 0.48,
        color: AppColors.accentIndigo,
        opacity: 0.16 * intensity,
      );
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.48 + 0.15 * math.sin(t + 2.1) + px * 0.06),
          size.height * (0.80 + 0.10 * math.cos(t + 1.4) + py * 0.07),
        ),
        radius: maxDim * 0.46,
        color: AppColors.primaryGreen,
        opacity: 0.12 * intensity,
      );
      _drawOrb(
        canvas,
        center: Offset(
          size.width * pointerOffset.dx,
          size.height * pointerOffset.dy,
        ),
        radius: minDim * 0.52,
        color: AppColors.primaryCyan,
        opacity: 0.11 * intensity,
      );
    } else {
      // Sky-Blue (#38BDF8 at 14-18% opacity)
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.22 + 0.14 * math.sin(t) + px * 0.10),
          size.height * (0.20 + 0.11 * math.cos(t) + py * 0.08),
        ),
        radius: maxDim * 0.52,
        color: const Color(0xFF38BDF8),
        opacity: 0.17 * intensity,
      );
      // Vibrant Ocean Cyan (#06B6D4 at 12-16% opacity)
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.78 + 0.12 * math.cos(t + 0.4) - px * 0.09),
          size.height * (0.34 + 0.11 * math.sin(t + 0.8) - py * 0.07),
        ),
        radius: maxDim * 0.48,
        color: const Color(0xFF06B6D4),
        opacity: 0.15 * intensity,
      );
      // Soft Azure (#60A5FA at 10-14% opacity)
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.34 + 0.15 * math.sin(t + 1.9) + px * 0.07),
          size.height * (0.78 + 0.10 * math.cos(t + 1.3) + py * 0.07),
        ),
        radius: maxDim * 0.50,
        color: const Color(0xFF60A5FA),
        opacity: 0.13 * intensity,
      );
      // Secondary Sky-Blue Drift Orb (#38BDF8)
      _drawOrb(
        canvas,
        center: Offset(
          size.width * (0.72 + 0.13 * math.sin(t + 3.4) - px * 0.05),
          size.height * (0.82 + 0.09 * math.cos(t + 2.6) + py * 0.05),
        ),
        radius: maxDim * 0.42,
        color: const Color(0xFF38BDF8),
        opacity: 0.14 * intensity,
      );
      // Interactive Pointer Aura
      _drawOrb(
        canvas,
        center: Offset(
          size.width * pointerOffset.dx,
          size.height * pointerOffset.dy,
        ),
        radius: minDim * 0.54,
        color: const Color(0xFF38BDF8),
        opacity: 0.14 * intensity,
      );
    }

    // 3. Soft Drifting Ambient Wave Ribbons
    _drawWaves(canvas, size, t, py);

    // 4. Subtle Floating Particles
    if (showParticles) {
      _drawParticles(canvas, size, px, py);
    }
  }

  void _drawOrb(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
    required double opacity,
  }) {
    if (radius <= 0 || opacity <= 0) return;
    final clamped = opacity.clamp(0.0, 1.0);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: clamped),
          color.withValues(alpha: clamped * 0.42),
          color.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(rect);

    canvas.drawCircle(center, radius, paint);
  }

  void _drawWaves(Canvas canvas, Size size, double t, double py) {
    final waveConfigs = isDark
        ? [
            (
              baseY: 0.68,
              amp: 0.05,
              phase: t,
              color: AppColors.primaryCyan,
              fillAlpha: 0.05 * intensity,
              strokeAlpha: 0.09 * intensity,
            ),
            (
              baseY: 0.78,
              amp: 0.04,
              phase: -t + 2.0,
              color: AppColors.primaryGreen,
              fillAlpha: 0.04 * intensity,
              strokeAlpha: 0.07 * intensity,
            ),
          ]
        : [
            (
              baseY: 0.64,
              amp: 0.055,
              phase: t,
              color: const Color(0xFF38BDF8),
              fillAlpha: 0.06 * intensity,
              strokeAlpha: 0.11 * intensity,
            ),
            (
              baseY: 0.76,
              amp: 0.045,
              phase: -t + 2.2,
              color: const Color(0xFF06B6D4),
              fillAlpha: 0.05 * intensity,
              strokeAlpha: 0.09 * intensity,
            ),
          ];

    const steps = 28;
    for (final cfg in waveConfigs) {
      final path = Path();
      final crestPath = Path();
      final baseOffset = size.height * (cfg.baseY + py * 0.03);
      final amplitude = size.height * cfg.amp;

      for (int i = 0; i <= steps; i++) {
        final nx = i / steps;
        final x = nx * size.width;
        final y =
            baseOffset +
            math.sin(nx * 2 * math.pi + cfg.phase) * amplitude +
            math.cos(nx * 4 * math.pi - cfg.phase) * (amplitude * 0.35);

        if (i == 0) {
          path.moveTo(x, y);
          crestPath.moveTo(x, y);
        } else {
          path.lineTo(x, y);
          crestPath.lineTo(x, y);
        }
      }

      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              cfg.color.withValues(alpha: cfg.fillAlpha.clamp(0.0, 1.0)),
              cfg.color.withValues(alpha: 0.0),
            ],
          ).createShader(Offset.zero & size),
      );

      canvas.drawPath(
        crestPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = cfg.color.withValues(alpha: cfg.strokeAlpha.clamp(0.0, 1.0)),
      );
    }
  }

  void _drawParticles(Canvas canvas, Size size, double px, double py) {
    final count = isDark ? 22 : 16;
    final palette = isDark
        ? const [
            AppColors.primaryCyan,
            Colors.white,
            AppColors.primaryGreen,
          ]
        : const [
            Color(0xFF38BDF8),
            Color(0xFF06B6D4),
            Color(0xFF60A5FA),
          ];

    for (int i = 0; i < count; i++) {
      final seed = i * 1.6180339;
      final speed = (i % 2) + 1;
      final baseX = ((seed * 19.37) % 1.0);
      final baseY = ((seed * 31.73) % 1.0);

      final yNorm = (baseY - progress * speed) % 1.0;
      final xNorm =
          (baseX +
                  0.025 * math.sin(progress * 2 * math.pi + seed) +
                  px * 0.03) %
              1.0;
      final yPos = ((yNorm + py * 0.02) % 1.0) * size.height;
      final xPos = xNorm * size.width;

      // Smooth fade at top & bottom boundaries so loop wrap is imperceptible.
      final edgeFade = math.sin(yNorm * math.pi).clamp(0.0, 1.0);
      final baseAlpha = isDark
          ? (0.14 + (i % 4) * 0.05) * intensity
          : (0.12 + (i % 4) * 0.035) * intensity;
      final alpha = (baseAlpha * edgeFade).clamp(0.0, 1.0);
      if (alpha <= 0.005) continue;

      final radius = isDark ? (1.4 + (i % 3) * 0.8) : (2.2 + (i % 4) * 1.1);
      final color = palette[i % palette.length];

      canvas.drawCircle(
        Offset(xPos, yPos),
        radius,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientBackgroundPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.intensity != intensity ||
        oldDelegate.showParticles != showParticles ||
        oldDelegate.pointerOffset != pointerOffset;
  }
}
