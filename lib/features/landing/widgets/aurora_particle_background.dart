import 'package:flutter/material.dart';

import '../../../shared/widgets/animated_ambient_background.dart';

export '../../../shared/widgets/animated_ambient_background.dart';

/// Backward-compatible landing background wrapper delegating to [AnimatedAmbientBackground].
class AuroraParticleBackground extends StatelessWidget {
  final Widget child;

  const AuroraParticleBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedAmbientBackground(child: child);
  }
}
