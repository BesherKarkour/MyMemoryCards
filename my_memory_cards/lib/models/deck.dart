/// Domain models mirroring the planned Firestore schema (plan §7) so a
/// Firestore-backed repository can replace the mock without UI changes.
library;

enum CardStatus {
  newCard('new'),
  known('known'),
  hidden('hidden');

  const CardStatus(this.wireName);

  final String wireName;

  static CardStatus fromWire(String value) =>
      CardStatus.values.firstWhere((s) => s.wireName == value);
}

class Flashcard {
  const Flashcard({
    required this.id,
    required this.chapterId,
    required this.chapterIndex,
    required this.word,
    required this.lemma,
    required this.pos,
    required this.difficulty,
    required this.translation,
    required this.definition,
    required this.sentence,
    required this.sentenceTranslation,
    required this.status,
    required this.order,
  });

  factory Flashcard.fromJson(
    Map<String, dynamic> json, {
    required String chapterId,
    required int chapterIndex,
  }) {
    return Flashcard(
      id: json['id'] as String,
      chapterId: chapterId,
      chapterIndex: chapterIndex,
      word: json['word'] as String,
      lemma: json['lemma'] as String,
      pos: json['pos'] as String,
      difficulty: json['difficulty'] as int,
      translation: json['translation'] as String,
      definition: json['definition'] as String,
      sentence: json['sentence'] as String,
      sentenceTranslation: json['sentenceTranslation'] as String,
      status: CardStatus.fromWire(json['status'] as String),
      order: json['order'] as int,
    );
  }

  final String id;
  final String chapterId;
  final int chapterIndex;
  final String word;
  final String lemma;
  final String pos;
  final int difficulty;
  final String translation;
  final String definition;
  final String sentence;
  final String sentenceTranslation;
  final CardStatus status;
  final int order;

  /// Chapter fields are omitted: [Chapter.fromJson] supplies them.
  Map<String, dynamic> toJson() => {
        'id': id,
        'word': word,
        'lemma': lemma,
        'pos': pos,
        'difficulty': difficulty,
        'translation': translation,
        'definition': definition,
        'sentence': sentence,
        'sentenceTranslation': sentenceTranslation,
        'status': status.wireName,
        'order': order,
      };

  Flashcard copyWith({CardStatus? status}) => Flashcard(
        id: id,
        chapterId: chapterId,
        chapterIndex: chapterIndex,
        word: word,
        lemma: lemma,
        pos: pos,
        difficulty: difficulty,
        translation: translation,
        definition: definition,
        sentence: sentence,
        sentenceTranslation: sentenceTranslation,
        status: status ?? this.status,
        order: order,
      );
}

class Chapter {
  const Chapter({
    required this.id,
    required this.index,
    required this.title,
    required this.cards,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final index = json['index'] as int;
    return Chapter(
      id: id,
      index: index,
      title: json['title'] as String,
      cards: [
        for (final card in json['cards'] as List)
          Flashcard.fromJson(
            card as Map<String, dynamic>,
            chapterId: id,
            chapterIndex: index,
          ),
      ],
    );
  }

  final String id;
  final int index;
  final String title;
  final List<Flashcard> cards;

  Map<String, dynamic> toJson() => {
        'id': id,
        'index': index,
        'title': title,
        'cards': [for (final card in cards) card.toJson()],
      };

  int get cardCount => cards.length;

  int get knownCount =>
      cards.where((c) => c.status == CardStatus.known).length;

  Chapter copyWith({List<Flashcard>? cards}) =>
      Chapter(id: id, index: index, title: title, cards: cards ?? this.cards);
}

class Deck {
  const Deck({
    required this.id,
    required this.title,
    required this.sourceLanguage,
    required this.targetLanguage,
    required this.isRTLSource,
    required this.normalizedPages,
    required this.chapters,
  });

  factory Deck.fromJson(Map<String, dynamic> json) {
    return Deck(
      id: json['id'] as String,
      title: json['title'] as String,
      sourceLanguage: json['sourceLanguage'] as String,
      targetLanguage: json['targetLanguage'] as String,
      isRTLSource: json['isRTLSource'] as bool,
      normalizedPages: json['normalizedPages'] as int,
      chapters: [
        for (final chapter in json['chapters'] as List)
          Chapter.fromJson(chapter as Map<String, dynamic>),
      ],
    );
  }

  final String id;
  final String title;
  final String sourceLanguage;
  final String targetLanguage;
  final bool isRTLSource;
  final int normalizedPages;
  final List<Chapter> chapters;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'sourceLanguage': sourceLanguage,
        'targetLanguage': targetLanguage,
        'isRTLSource': isRTLSource,
        'normalizedPages': normalizedPages,
        'chapters': [for (final chapter in chapters) chapter.toJson()],
      };

  int get cardCount =>
      chapters.fold(0, (sum, chapter) => sum + chapter.cardCount);

  int get knownCount =>
      chapters.fold(0, (sum, chapter) => sum + chapter.knownCount);

  Deck copyWith({List<Chapter>? chapters}) => Deck(
        id: id,
        title: title,
        sourceLanguage: sourceLanguage,
        targetLanguage: targetLanguage,
        isRTLSource: isRTLSource,
        normalizedPages: normalizedPages,
        chapters: chapters ?? this.chapters,
      );

  /// This deck with the given cards' statuses replaced, keyed by card id.
  Deck withCardStatuses(Map<String, CardStatus> statuses) =>
      copyWith(chapters: [
        for (final chapter in chapters)
          chapter.copyWith(cards: [
            for (final card in chapter.cards)
              card.copyWith(status: statuses[card.id]),
          ]),
      ]);
}
