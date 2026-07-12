import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/deck.dart';
import '../providers/settings_providers.dart';
import '../theme/card_designs.dart';
import 'design_card.dart';
import 'flip_card.dart';

/// Study flashcard styled with the card design chosen in Settings.
/// Front = word + original sentence; back = translation + definition +
/// sentence translation. Tap to flip.
class StudyCard extends ConsumerWidget {
  const StudyCard({super.key, required this.card});

  final Flashcard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spec = ref.watch(cardDesignProvider).spec;
    return FlipCard(
      front: _WordFace(card: card, spec: spec),
      back: _TranslationFace(card: card, spec: spec),
    );
  }
}

/// Front: the design's front-face treatment around the word and sentence.
class _WordFace extends StatelessWidget {
  const _WordFace({required this.card, required this.spec});

  final Flashcard card;
  final CardDesignSpec spec;

  @override
  Widget build(BuildContext context) {
    return CardFace(
      spec: spec,
      isBack: false,
      child: _FaceContent(
        children: [
          Text(
            card.word,
            textAlign: TextAlign.center,
            style: GoogleFonts.fredoka(
              fontWeight: FontWeight.w700,
              fontSize: 34,
              letterSpacing: 2,
              color: spec.wordColor,
              shadows: spec.wordGlow,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            card.pos,
            style: GoogleFonts.nunito(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: spec.mutedColor,
            ),
          ),
          const SizedBox(height: 16),
          CardOrnament(spec: spec.ornament),
          const SizedBox(height: 24),
          Text(
            card.sentence,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontStyle: FontStyle.italic,
              color: spec.bodyColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Back: same front background so the text stays readable, with the design's
/// pattern subdued behind it.
class _TranslationFace extends StatelessWidget {
  const _TranslationFace({required this.card, required this.spec});

  final Flashcard card;
  final CardDesignSpec spec;

  @override
  Widget build(BuildContext context) {
    return CardFace(
      spec: spec,
      isBack: true,
      // Wash the patterned back with the front background so the design
      // shows through subtly but the translation stays readable.
      patternScrim: spec.frontBackground.withValues(alpha: 0.85),
      ringsOverride: spec.frontRings,
      child: _FaceContent(
        children: [
          Text(
            card.translation,
            textAlign: TextAlign.center,
            style: GoogleFonts.fredoka(
              fontWeight: FontWeight.w700,
              fontSize: 30,
              letterSpacing: 1,
              color: spec.wordColor,
              shadows: spec.wordGlow,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            card.definition,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(fontSize: 15, color: spec.bodyColor),
          ),
          const SizedBox(height: 24),
          Text(
            card.sentenceTranslation,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontStyle: FontStyle.italic,
              color: spec.bodyColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaceContent extends StatelessWidget {
  const _FaceContent({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }
}
