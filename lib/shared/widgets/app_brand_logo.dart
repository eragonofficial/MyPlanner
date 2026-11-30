import 'package:flutter/material.dart';

class AppBrandLogo extends StatelessWidget {
  final double size;
  final double borderRadius;

  const AppBrandLogo({
    super.key,
    this.size = 36,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        'assets/images/planner_ikonka.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
