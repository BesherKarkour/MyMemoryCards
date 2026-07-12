import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_memory_cards/models/deck.dart';

const _deckJson = '''
{
  "id": "d1",
  "title": "Test Book",
  "sourceLanguage": "en",
  "targetLanguage": "de",
  "isRTLSource": false,
  "normalizedPages": 12,
  "chapters": [
    {
      "id": "ch-1",
      "index": 0,
      "title": "First",
      "cards": [
        {
          "id": "c1",
          "word": "bank",
          "lemma": "bank",
          "pos": "noun",
          "difficulty": 3,
          "translation": "das Ufer",
          "definition": "flaches Land am Fluss",
          "sentence": "She sat on the bank.",
          "sentenceTranslation": "Sie saß am Ufer.",
          "status": "new",
          "order": 0
        },
        {
          "id": "c2",
          "word": "shelf",
          "lemma": "shelf",
          "pos": "noun",
          "difficulty": 2,
          "translation": "das Regal",
          "definition": "ein Brett an der Wand",
          "sentence": "A jar stood on the shelf.",
          "sentenceTranslation": "Ein Glas stand im Regal.",
          "status": "known",
          "order": 1
        }
      ]
    },
    {
      "id": "ch-2",
      "index": 1,
      "title": "Second",
      "cards": [
        {
          "id": "c3",
          "word": "fan",
          "lemma": "fan",
          "pos": "noun",
          "difficulty": 3,
          "translation": "der Fächer",
          "definition": "wedelt Luft zu",
          "sentence": "He held a large fan.",
          "sentenceTranslation": "Er hielt einen großen Fächer.",
          "status": "new",
          "order": 0
        }
      ]
    }
  ]
}
''';

void main() {
  group('Deck.fromJson', () {
    late Deck deck;

    setUp(() {
      deck = Deck.fromJson(jsonDecode(_deckJson) as Map<String, dynamic>);
    });

    test('parses deck fields', () {
      expect(deck.id, 'd1');
      expect(deck.title, 'Test Book');
      expect(deck.sourceLanguage, 'en');
      expect(deck.targetLanguage, 'de');
      expect(deck.isRTLSource, false);
      expect(deck.normalizedPages, 12);
      expect(deck.chapters, hasLength(2));
    });

    test('parses chapters in order with their cards', () {
      expect(deck.chapters[0].title, 'First');
      expect(deck.chapters[0].index, 0);
      expect(deck.chapters[0].cards, hasLength(2));
      expect(deck.chapters[1].title, 'Second');
      expect(deck.chapters[1].cards, hasLength(1));
    });

    test('cards inherit chapterId and chapterIndex from their chapter', () {
      final card = deck.chapters[1].cards.first;
      expect(card.chapterId, 'ch-2');
      expect(card.chapterIndex, 1);
    });

    test('parses card fields including status', () {
      final card = deck.chapters[0].cards.first;
      expect(card.word, 'bank');
      expect(card.lemma, 'bank');
      expect(card.pos, 'noun');
      expect(card.difficulty, 3);
      expect(card.translation, 'das Ufer');
      expect(card.definition, 'flaches Land am Fluss');
      expect(card.sentence, 'She sat on the bank.');
      expect(card.sentenceTranslation, 'Sie saß am Ufer.');
      expect(card.status, CardStatus.newCard);
      expect(deck.chapters[0].cards[1].status, CardStatus.known);
    });

    test('computes card and known counts per chapter and per deck', () {
      expect(deck.chapters[0].cardCount, 2);
      expect(deck.chapters[0].knownCount, 1);
      expect(deck.chapters[1].knownCount, 0);
      expect(deck.cardCount, 3);
      expect(deck.knownCount, 1);
    });
  });
}
