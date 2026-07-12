import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/card_designs.dart';

/// Painter for a design's procedural back pattern. All parameters are the
/// handoff spec values; the painter is meant to be clipped to the card shape.
CustomPainter patternPainter(CardPattern pattern) => switch (pattern) {
      CardPattern.polkaDots => const PolkaDotsPainter(),
      CardPattern.candyStripes => const CandyStripesPainter(),
      CardPattern.fishScales => const FishScalesPainter(),
      CardPattern.starfield => const StarfieldPainter(),
      CardPattern.gingham => const GinghamPainter(),
    };

/// 1A back: white 40% dots (8px diameter) centered on a 30px grid — per the
/// HTML reference's `radial-gradient(rgba(255,255,255,.4) 4px, …) 30px 30px`.
class PolkaDotsPainter extends CustomPainter {
  const PolkaDotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x66FFFFFF);
    const cell = 30.0;
    for (var y = cell / 2; y < size.height + cell; y += cell) {
      for (var x = cell / 2; x < size.width + cell; x += cell) {
        canvas.drawCircle(Offset(x, y), 4, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 1B back: 45° candy stripes, 16px each, #F06595 / #E64980.
class CandyStripesPainter extends CustomPainter {
  const CandyStripesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paintA = Paint()..color = const Color(0xFFF06595);
    final paintB = Paint()..color = const Color(0xFFE64980);
    canvas.drawRect(Offset.zero & size, paintA);
    // Rotate the canvas and draw wide vertical stripes across the diagonal.
    final diagonal = size.width + size.height;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(pi / 4);
    const step = 16.0;
    for (var x = -diagonal; x < diagonal; x += step * 2) {
      canvas.drawRect(Rect.fromLTWH(x, -diagonal, step, diagonal * 2), paintB);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 1C back: fish-scale waves — the HTML reference tiles 52×26 cells with two
/// ring bands (`radial-gradient(circle at 100%/0% 50%, …)`): a white 28% ring
/// centered on each tile's right edge and a white 16% ring on its left edge,
/// ring band at 21–34% of the ~53.6px gradient radius.
class FishScalesPainter extends CustomPainter {
  const FishScalesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const tileW = 52.0;
    const tileH = 26.0;
    // Band 21%..34% of the farthest-corner radius sqrt(52² + 13²) ≈ 53.6.
    const ringRadius = 53.6 * 0.275;
    const ringWidth = 53.6 * 0.13;
    final strong = Paint()
      ..color = const Color(0x47FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth;
    final soft = Paint()
      ..color = const Color(0x29FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringWidth;
    for (var y = 0.0; y < size.height + tileH; y += tileH) {
      final cy = y + tileH / 2;
      for (var x = -tileW; x < size.width + tileW; x += tileW) {
        canvas.drawCircle(Offset(x + tileW, cy), ringRadius, strong);
        canvas.drawCircle(Offset(x, cy), ringRadius, soft);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 1D back: starfield — white 55% 3px dots on a 34px grid plus gold 50%
/// 5px dots on a 74px grid offset by (18, 26).
class StarfieldPainter extends CustomPainter {
  const StarfieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final white = Paint()..color = const Color(0x8CFFFFFF);
    for (var y = 17.0; y < size.height + 34; y += 34) {
      for (var x = 17.0; x < size.width + 34; x += 34) {
        canvas.drawCircle(Offset(x, y), 1.5, white);
      }
    }
    final gold = Paint()..color = const Color(0x80FFD43B);
    for (var y = 26.0; y < size.height + 74; y += 74) {
      for (var x = 18.0; x < size.width + 74; x += 74) {
        canvas.drawCircle(Offset(x, y), 2.5, gold);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 1E back: gingham check — horizontal + vertical 12px bands at
/// rgba(102,168,15,0.28) on a 26px period (overlaps read darker).
class GinghamPainter extends CustomPainter {
  const GinghamPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x4766A80F);
    const band = 12.0;
    const period = 26.0;
    for (var x = 0.0; x < size.width; x += period) {
      canvas.drawRect(Rect.fromLTWH(x, 0, band, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += period) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, band), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dashed rounded-rect border (1D frame) — drawn instead of a solid
/// `Border` so no `dotted_border` dependency is needed.
class DashedRRectBorderPainter extends CustomPainter {
  const DashedRRectBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
    this.dashLength = 7,
    this.gapLength = 5,
  });

  final Color color;
  final double strokeWidth;
  final BorderRadius radius;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    // Center the stroke inside the bounds so nothing is clipped away.
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = Path()..addRRect(radius.toRRect(rect));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(
          metric.extractPath(distance, min(distance + dashLength, metric.length)),
          paint,
        );
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedRRectBorderPainter oldDelegate) =>
      color != oldDelegate.color ||
      strokeWidth != oldDelegate.strokeWidth ||
      radius != oldDelegate.radius;
}

/// Vertical stripes for the pill ornaments (1B/1C/1E); clip to a stadium
/// shape before painting.
class StripedPillPainter extends CustomPainter {
  const StripedPillPainter({
    required this.colorA,
    required this.colorB,
    required this.step,
  });

  final Color colorA;
  final Color colorB;
  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final paintA = Paint()..color = colorA;
    final paintB = Paint()..color = colorB;
    var even = true;
    for (var x = 0.0; x < size.width; x += step, even = !even) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, step, size.height),
        even ? paintA : paintB,
      );
    }
  }

  @override
  bool shouldRepaint(covariant StripedPillPainter oldDelegate) =>
      colorA != oldDelegate.colorA ||
      colorB != oldDelegate.colorB ||
      step != oldDelegate.step;
}
