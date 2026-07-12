import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/data/fake_card_generator.dart';
import 'package:my_memory_cards/models/deck.dart';
import 'package:my_memory_cards/models/language.dart';
import 'package:my_memory_cards/models/upload_job.dart';

UploadJob _job({
  AppLanguage source = AppLanguage.es,
  AppLanguage target = AppLanguage.de,
  List<String> chapters = const ['Chapter 1', 'Old Friends', 'Chapter 3'],
}) =>
    UploadJob(
      id: 'job-1',
      fileName: 'libro.pdf',
      sizeBytes: 2_000_000,
      title: 'Libro',
      sourceLanguage: source,
      targetLanguage: target,
      normalizedPages: 40,
      chapterTitles: chapters,
      status: JobStatus.paid,
    );

void main() {
  group('generateFakeDeck', () {
    test('is deterministic: same job and id yield an identical deck', () {
      final a = generateFakeDeck(_job(), deckId: 'deck-1');
      final b = generateFakeDeck(_job(), deckId: 'deck-1');
      expect(a.cardCount, b.cardCount);
      for (var c = 0; c < a.chapters.length; c++) {
        for (var i = 0; i < a.chapters[c].cards.length; i++) {
          expect(a.chapters[c].cards[i].id, b.chapters[c].cards[i].id);
          expect(a.chapters[c].cards[i].word, b.chapters[c].cards[i].word);
        }
      }
    });

    test('carries the job metadata onto the deck', () {
      final deck = generateFakeDeck(_job(), deckId: 'deck-1');
      expect(deck.id, 'deck-1');
      expect(deck.title, 'Libro');
      expect(deck.sourceLanguage, 'es');
      expect(deck.targetLanguage, 'de');
      expect(deck.isRTLSource, isFalse);
      expect(deck.normalizedPages, 40);
    });

    test('marks Arabic-source decks RTL (plan L6)', () {
      final deck = generateFakeDeck(
        _job(source: AppLanguage.ar),
        deckId: 'deck-1',
      );
      expect(deck.isRTLSource, isTrue);
    });

    test('creates one chapter per detected chapter title, 0-indexed', () {
      final deck = generateFakeDeck(_job(), deckId: 'deck-1');
      expect(deck.chapters.map((c) => c.title),
          ['Chapter 1', 'Old Friends', 'Chapter 3']);
      expect(deck.chapters.map((c) => c.index), [0, 1, 2]);
      expect(deck.chapters.map((c) => c.id).toSet(), hasLength(3));
    });

    test('fills every chapter with plausible new cards', () {
      final deck = generateFakeDeck(_job(), deckId: 'deck-1');
      final allIds = <String>{};
      for (final chapter in deck.chapters) {
        expect(chapter.cards.length, greaterThanOrEqualTo(6));
        for (var i = 0; i < chapter.cards.length; i++) {
          final card = chapter.cards[i];
          expect(allIds.add(card.id), isTrue, reason: 'duplicate id ${card.id}');
          expect(card.order, i);
          expect(card.chapterId, chapter.id);
          expect(card.chapterIndex, chapter.index);
          expect(card.status, CardStatus.newCard);
          expect(card.word, isNotEmpty);
          expect(card.translation, isNotEmpty);
          expect(card.definition, isNotEmpty);
          expect(card.difficulty, inInclusiveRange(1, 6));
          expect(card.sentence, contains(card.word));
          expect(card.sentenceTranslation, contains(card.translation));
        }
      }
    });

    test('draws words from the source language, translations from the target',
        () {
      // es→de and de→es over the same file must mirror each other's columns.
      final esDe = generateFakeDeck(_job(), deckId: 'deck-1');
      final deEs = generateFakeDeck(
        _job(source: AppLanguage.de, target: AppLanguage.es),
        deckId: 'deck-1',
      );
      final esWords =
          esDe.chapters.expand((c) => c.cards).map((c) => c.word).toSet();
      final esTranslations =
          deEs.chapters.expand((c) => c.cards).map((c) => c.translation).toSet();
      expect(esTranslations, esWords);
    });

    test('chapters differ from each other', () {
      final deck = generateFakeDeck(_job(), deckId: 'deck-1');
      final first = deck.chapters[0].cards.map((c) => c.word).toList();
      final second = deck.chapters[1].cards.map((c) => c.word).toList();
      expect(first, isNot(second));
    });
  });
}
