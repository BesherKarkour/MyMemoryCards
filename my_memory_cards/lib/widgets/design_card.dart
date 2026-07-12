import 'dart:math';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/card_designs.dart';
import 'card_patterns.dart';

/// One styled card face: frame, inset rings, optional back pattern, themed
/// shadow — shared by the settings previews and the study cards.
class CardFace extends StatelessWidget {
  const CardFace({
    super.key,
    required this.spec,
    required this.isBack,
    this.patternScrim,
    this.ringsOverride,
    required this.child,
  });

  final CardDesignSpec spec;
  final bool isBack;

  /// Translucent wash painted over the back pattern — study cards use the
  /// front background at ~85% so the pattern shows through subtly while the
  /// translation text stays readable.
  final Color? patternScrim;

  /// Rings to draw instead of the face's own (study back faces use the
  /// front rings, which are designed for light backgrounds).
  final List<CardRing>? ringsOverride;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rings = ringsOverride ?? (isBack ? spec.backRings : spec.frontRings);
    final solidFrame = spec.frameColor != null && !spec.frameDashed;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isBack ? spec.backBackground : spec.frontBackground,
        borderRadius: spec.radius,
        border: solidFrame
            ? Border.all(color: spec.frameColor!, width: spec.frameWidth)
            : null,
        boxShadow: spec.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: spec.radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (isBack) CustomPaint(painter: patternPainter(spec.pattern)),
            if (isBack && patternScrim != null)
              ColoredBox(color: patternScrim!),
            _InsetRings(rings: rings, radius: spec.radius),
            if (spec.frameDashed)
              CustomPaint(
                painter: DashedRRectBorderPainter(
                  color: spec.frameColor!,
                  strokeWidth: spec.frameWidth,
                  radius: spec.radius,
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class _InsetRings extends StatelessWidget {
  const _InsetRings({required this.rings, required this.radius});

  final List<CardRing> rings;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    // Nested borders, outermost ring first. Reusing the card radius for the
    // inner rings is visually indistinguishable at these widths.
    Widget result = const SizedBox.expand();
    for (final ring in rings.reversed) {
      result = DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: ring.color, width: ring.width),
          borderRadius: radius,
        ),
        child: result,
      );
    }
    return IgnorePointer(child: result);
  }
}

/// The 76×76 "?" badge shown on a design's back face.
class CardEmblem extends StatelessWidget {
  const CardEmblem({super.key, required this.spec});

  final EmblemSpec spec;

  @override
  Widget build(BuildContext context) {
    Widget badge = Container(
      width: 76,
      height: 76,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: spec.background,
        shape: spec.borderRadius == null ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: spec.borderRadius,
        border: spec.borderColor != null
            ? Border.all(color: spec.borderColor!, width: spec.borderWidth)
            : null,
        boxShadow: spec.glow,
      ),
      child: Text(
        '?',
        style: GoogleFonts.fredoka(
          fontWeight: FontWeight.w700,
          fontSize: 40,
          color: spec.questionColor,
        ),
      ),
    );
    if (spec.rotationDegrees != 0) {
      badge = Transform.rotate(
        angle: spec.rotationDegrees * pi / 180,
        child: badge,
      );
    }
    return badge;
  }
}

/// The small themed ornament under the front-face word.
class CardOrnament extends StatelessWidget {
  const CardOrnament({super.key, required this.spec});

  final OrnamentSpec spec;

  @override
  Widget build(BuildContext context) {
    switch (spec) {
      case DotsOrnament(:final sizes, :final colors, :final gap):
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < sizes.length; i++) ...[
              if (i > 0) SizedBox(width: gap),
              Container(
                width: sizes[i],
                height: sizes[i],
                decoration:
                    BoxDecoration(color: colors[i], shape: BoxShape.circle),
              ),
            ],
          ],
        );
      case StripedPillOrnament(
          :final width,
          :final height,
          :final colorA,
          :final colorB,
          :final step
        ):
        return ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: CustomPaint(
            size: Size(width, height),
            painter:
                StripedPillPainter(colorA: colorA, colorB: colorB, step: step),
          ),
        );
    }
  }
}

/// Faithful 220×300 memory-match card from the handoff — back face with the
/// "?" emblem or front face with the design's sample word. Wrap in a
/// `FittedBox` to show it at reduced scale.
class DesignPreviewCard extends StatelessWidget {
  const DesignPreviewCard({
    super.key,
    required this.design,
    required this.faceUp,
  });

  final CardDesign design;
  final bool faceUp;

  @override
  Widget build(BuildContext context) {
    final spec = design.spec;
    return SizedBox(
      width: 220,
      height: 300,
      child: CardFace(
        spec: spec,
        isBack: !faceUp,
        child: Center(
          child: faceUp
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      spec.sampleWord,
                      style: GoogleFonts.fredoka(
                        fontWeight: FontWeight.w700,
                        fontSize: 44,
                        letterSpacing: 2,
                        color: spec.wordColor,
                        shadows: spec.wordGlow,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CardOrnament(spec: spec.ornament),
                  ],
                )
              : CardEmblem(spec: spec.emblem),
        ),
      ),
    );
  }
}
