import 'package:flutter/material.dart';

/// Flip animation constants from the design handoff (550ms, springy
/// overshoot). The handoff asks for these to be exposed as constants.
const kFlipDuration = Duration(milliseconds: 550);
const kFlipCurve = Cubic(0.35, 1.3, 0.4, 1);

/// The five card design directions from `design_handoff_memory_cards/`.
enum CardDesign {
  sunnyDots,
  berryStripes,
  oceanScales,
  moonlight,
  gardenGingham;

  CardDesignSpec get spec => switch (this) {
        sunnyDots => CardDesignSpec.sunnyDots,
        berryStripes => CardDesignSpec.berryStripes,
        oceanScales => CardDesignSpec.oceanScales,
        moonlight => CardDesignSpec.moonlight,
        gardenGingham => CardDesignSpec.gardenGingham,
      };
}

/// Procedural back-face pattern of a design (painters live in
/// `widgets/card_patterns.dart`).
enum CardPattern { polkaDots, candyStripes, fishScales, starfield, gingham }

/// One inset ring drawn just inside the card edge (CSS inset box-shadows in
/// the reference). Rings are drawn outermost-first.
class CardRing {
  const CardRing(this.color, this.width);

  final Color color;
  final double width;
}

/// The 76×76 "?" badge on the back face.
class EmblemSpec {
  const EmblemSpec({
    required this.background,
    required this.questionColor,
    this.borderRadius, // null = circle
    this.borderColor,
    this.borderWidth = 0,
    this.rotationDegrees = 0,
    this.glow,
  });

  final Color background;
  final Color questionColor;
  final BorderRadius? borderRadius;
  final Color? borderColor;
  final double borderWidth;
  final double rotationDegrees;
  final List<BoxShadow>? glow;
}

/// Small themed ornament under the front-face word.
sealed class OrnamentSpec {
  const OrnamentSpec();
}

/// A row of filled circles.
class DotsOrnament extends OrnamentSpec {
  const DotsOrnament({required this.sizes, required this.colors, required this.gap});

  final List<double> sizes;
  final List<Color> colors;
  final double gap;
}

/// A stadium-shaped pill filled with alternating vertical stripes.
class StripedPillOrnament extends OrnamentSpec {
  const StripedPillOrnament({
    required this.width,
    required this.height,
    required this.colorA,
    required this.colorB,
    required this.step,
  });

  final double width;
  final double height;
  final Color colorA;
  final Color colorB;
  final double step;
}

/// Full visual spec for one card design, transcribed from the handoff README.
class CardDesignSpec {
  const CardDesignSpec({
    required this.name,
    required this.sampleWord,
    required this.radius,
    this.frameColor,
    this.frameWidth = 0,
    this.frameDashed = false,
    required this.backBackground,
    required this.pattern,
    this.backRings = const [],
    this.frontRings = const [],
    required this.frontBackground,
    required this.wordColor,
    this.wordGlow,
    required this.bodyColor,
    required this.mutedColor,
    required this.shadowColor,
    required this.emblem,
    required this.ornament,
  });

  final String name;
  final String sampleWord;
  final BorderRadius radius;

  /// Outer frame border; [frameDashed] renders it as a dashed stroke.
  final Color? frameColor;
  final double frameWidth;
  final bool frameDashed;

  final Color backBackground;
  final CardPattern pattern;
  final List<CardRing> backRings;
  final List<CardRing> frontRings;

  final Color frontBackground;
  final Color wordColor;
  final List<Shadow>? wordGlow;

  /// Body/definition text on the front background.
  final Color bodyColor;

  /// Secondary text (part of speech, labels) on the front background.
  final Color mutedColor;

  final Color shadowColor;
  final EmblemSpec emblem;
  final OrnamentSpec ornament;

  /// `0 12px 26px` drop shadow in the design's themed color.
  List<BoxShadow> get cardShadow => [
        BoxShadow(color: shadowColor, offset: const Offset(0, 12), blurRadius: 26),
      ];

  // 1A — Sunny Dots
  static const sunnyDots = CardDesignSpec(
    name: 'Sunny Dots',
    sampleWord: 'SUN',
    radius: BorderRadius.all(Radius.circular(16)),
    frameColor: Color(0xFFF08C00),
    frameWidth: 6,
    backBackground: Color(0xFFFFB627),
    pattern: CardPattern.polkaDots,
    frontBackground: Color(0xFFFFF6E3),
    wordColor: Color(0xFFE8590C),
    bodyColor: Color(0xFF3E3628),
    mutedColor: Color(0xFF8A7F6B),
    shadowColor: Color(0x387A5400), // rgba(122,84,0,0.22)
    emblem: EmblemSpec(
      background: Color(0xFFF08C00),
      questionColor: Color(0xFFFFF3D6),
      borderColor: Color(0xFFFFF3D6),
      borderWidth: 4,
    ),
    ornament: DotsOrnament(
      sizes: [10, 10, 10],
      colors: [Color(0xFFFFB627), Color(0xFFF08C00), Color(0xFFE8590C)],
      gap: 8,
    ),
  );

  // 1B — Berry Stripes
  static const berryStripes = CardDesignSpec(
    name: 'Berry Stripes',
    sampleWord: 'POP',
    radius: BorderRadius.all(Radius.circular(16)),
    frameColor: Color(0xFFC2255C),
    frameWidth: 3,
    backBackground: Color(0xFFF06595),
    pattern: CardPattern.candyStripes,
    backRings: [CardRing(Color(0xFFFFF0F6), 6), CardRing(Color(0xFFF783AC), 2)],
    frontRings: [CardRing(Color(0xFFFFF0F6), 6), CardRing(Color(0xFFF783AC), 2)],
    frontBackground: Color(0xFFFFFFFF),
    wordColor: Color(0xFFD6336C),
    bodyColor: Color(0xFF3E3628),
    mutedColor: Color(0xFF8A7F6B),
    shadowColor: Color(0x38A61E4D), // rgba(166,30,77,0.22)
    emblem: EmblemSpec(
      background: Color(0xFFFFF0F6),
      questionColor: Color(0xFFC2255C),
      borderRadius: BorderRadius.all(Radius.circular(22)),
      borderColor: Color(0xFFC2255C),
      borderWidth: 3,
      rotationDegrees: -8,
    ),
    ornament: StripedPillOrnament(
      width: 56,
      height: 6,
      colorA: Color(0xFFF06595),
      colorB: Color(0xFFFFDEEB),
      step: 8,
    ),
  );

  // 1C — Ocean Scales
  static const oceanScales = CardDesignSpec(
    name: 'Ocean Scales',
    sampleWord: 'WAVE',
    radius: BorderRadius.all(Radius.circular(16)),
    backBackground: Color(0xFF1C7ED6),
    pattern: CardPattern.fishScales,
    backRings: [CardRing(Color(0xFFA5D8FF), 5), CardRing(Color(0x40FFFFFF), 4)],
    frontRings: [CardRing(Color(0xFF1C7ED6), 5), CardRing(Color(0xFFA5D8FF), 4)],
    frontBackground: Color(0xFFE7F5FF),
    wordColor: Color(0xFF1971C2),
    bodyColor: Color(0xFF3E3628),
    mutedColor: Color(0xFF8A7F6B),
    shadowColor: Color(0x481864AB), // rgba(24,100,171,0.28)
    emblem: EmblemSpec(
      background: Color(0xFFE7F5FF),
      questionColor: Color(0xFF1971C2),
      glow: [BoxShadow(color: Color(0x59E7F5FF), spreadRadius: 5)],
    ),
    ornament: StripedPillOrnament(
      width: 64,
      height: 8,
      colorA: Color(0xFF74C0FC),
      colorB: Color(0xFF1C7ED6),
      step: 10,
    ),
  );

  // 1D — Moonlight
  static const moonlight = CardDesignSpec(
    name: 'Moonlight',
    sampleWord: 'MOON',
    radius: BorderRadius.all(Radius.circular(16)),
    frameColor: Color(0xFFFFD43B),
    frameWidth: 3,
    frameDashed: true,
    backBackground: Color(0xFF322B5F),
    pattern: CardPattern.starfield,
    frontBackground: Color(0xFF3B3470),
    wordColor: Color(0xFFFFD43B),
    wordGlow: [Shadow(color: Color(0x73FFD43B), blurRadius: 18)],
    bodyColor: Color(0xFFEDEAFF),
    mutedColor: Color(0xFFB5AEDD),
    shadowColor: Color(0x661A1540), // rgba(26,21,64,0.4)
    emblem: EmblemSpec(
      background: Color(0xFFFFD43B),
      questionColor: Color(0xFF322B5F),
      glow: [BoxShadow(color: Color(0x80FFD43B), blurRadius: 24)],
    ),
    ornament: DotsOrnament(
      sizes: [6, 9, 6],
      colors: [Color(0xFFFFF3BF), Color(0xFFFFD43B), Color(0xFFFFF3BF)],
      gap: 10,
    ),
  );

  // 1E — Garden Gingham
  static const gardenGingham = CardDesignSpec(
    name: 'Garden Gingham',
    sampleWord: 'LEAF',
    radius: BorderRadius.only(
      topLeft: Radius.circular(28),
      topRight: Radius.circular(10),
      bottomRight: Radius.circular(28),
      bottomLeft: Radius.circular(10),
    ),
    frameColor: Color(0xFF66A80F),
    frameWidth: 4,
    backBackground: Color(0xFFEBFBEE),
    pattern: CardPattern.gingham,
    frontBackground: Color(0xFFF8FDF0),
    wordColor: Color(0xFF5C940D),
    bodyColor: Color(0xFF3E3628),
    mutedColor: Color(0xFF8A7F6B),
    shadowColor: Color(0x33365808), // rgba(54,88,8,0.2)
    emblem: EmblemSpec(
      background: Color(0xFF66A80F),
      questionColor: Color(0xFFF4FCE3),
      borderRadius: BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(8),
        bottomRight: Radius.circular(24),
        bottomLeft: Radius.circular(8),
      ),
    ),
    ornament: StripedPillOrnament(
      width: 56,
      height: 6,
      colorA: Color(0xFF94C748),
      colorB: Color(0xFFD8F5A2),
      step: 8,
    ),
  );
}
