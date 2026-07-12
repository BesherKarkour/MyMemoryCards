import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/card_designs.dart';

/// Generic tap-to-flip container (3D Y-axis rotation with perspective).
/// Duration and springy curve come from the design handoff.
class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    this.duration = kFlipDuration,
    this.curve = kFlipCurve,
  });

  final Widget front;
  final Widget back;
  final Duration duration;
  final Curve curve;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    switch (_controller.status) {
      case AnimationStatus.dismissed || AnimationStatus.reverse:
        _controller.forward();
      case AnimationStatus.completed || AnimationStatus.forward:
        _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(parent: _controller, curve: widget.curve);
    return GestureDetector(
      onTap: _toggle,
      child: AnimatedBuilder(
        animation: curved,
        builder: (context, _) {
          // Swap the face at 90°; the overshooting curve can exceed 1.0,
          // which just springs a little past 180° and settles back.
          final showBack = curved.value >= 0.5;
          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..rotateY(curved.value * pi);
          Widget face = showBack ? widget.back : widget.front;
          if (showBack) {
            // Pre-rotate the back face so its text isn't mirrored.
            face = Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(pi),
              child: face,
            );
          }
          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: face,
          );
        },
      ),
    );
  }
}
