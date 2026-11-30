import 'package:flutter/material.dart';

import 'animated_ambient_background.dart';

export 'animated_ambient_background.dart';

/// Backward-compatible wrapper delegating to [AnimatedAmbientBackground].
class AnimatedAuroraBackground extends StatelessWidget {
  final Widget child;
  final double intensity;
  final bool showParticles;

  const AnimatedAuroraBackground({
    super.key,
    required this.child,
    this.intensity = 1.0,
    this.showParticles = true,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedAmbientBackground(
      intensity: intensity,
      showParticles: showParticles,
      child: child,
    );
  }
}
