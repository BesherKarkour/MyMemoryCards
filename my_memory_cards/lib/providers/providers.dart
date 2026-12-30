import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/deck_repository.dart';
import '../data/local_deck_repository.dart';
import '../models/deck.dart';
import 'settings_providers.dart';

final deckRepositoryProvider = Provider<DeckRepository>(
    (ref) => LocalDeckRepository(ref.watch(sharedPreferencesProvider)));

final decksProvider =
    AsyncNotifierProvider<DecksNotifier, List<Deck>>(DecksNotifier.new);

class DecksNotifier extends AsyncNotifier<List<Deck>> {
  @override
  Future<List<Deck>> build() => ref.watch(deckRepositoryProvider).loadDecks();

  Future<void> setCardStatus(
    String deckId,
    String cardId,
    CardStatus status,
  ) async {
    final repo = ref.read(deckRepositoryProvider);
    await repo.setCardStatus(deckId, cardId, status);
    state = AsyncData(await repo.loadDecks());
  }

  Future<void> addDeck(Deck deck) async {
    final repo = ref.read(deckRepositoryProvider);
    await repo.addDeck(deck);
    state = AsyncData(await repo.loadDecks());
  }
}

/// `chapterId == null` studies the whole book, walking chapters in order.
typedef StudySessionKey = ({String deckId, String? chapterId});

enum SessionPhase { studying, chapterSummary, finished }

class StudySessionState {
  const StudySessionState({
    required this.chapters,
    required this.chapterPos,
    required this.queue,
    required this.knownThisChapter,
    required this.phase,
  });

  final List<Chapter> chapters;
  final int chapterPos;
  final List<Flashcard> queue;
  final int knownThisChapter;
  final SessionPhase phase;

  Chapter get currentChapter => chapters[chapterPos];

  Flashcard? get currentCard => queue.firstOrNull;

  Chapter? get nextChapter =>
      chapterPos + 1 < chapters.length ? chapters[chapterPos + 1] : null;

  /// Cards dealt with in the current chapter vs. the total it started with.
  int get chapterProgressDone => knownThisChapter;

  int get chapterProgressTotal => knownThisChapter + queue.length;

  StudySessionState copyWith({
    int? chapterPos,
    List<Flashcard>? queue,
    int? knownThisChapter,
    SessionPhase? phase,
  }) =>
      StudySessionState(
        chapters: chapters,
        chapterPos: chapterPos ?? this.chapterPos,
        queue: queue ?? this.queue,
        knownThisChapter: knownThisChapter ?? this.knownThisChapter,
        phase: phase ?? this.phase,
      );
}

final studySessionProvider = NotifierProvider.autoDispose
    .family<StudySessionNotifier, StudySessionState, StudySessionKey>(
  StudySessionNotifier.new,
);

class StudySessionNotifier extends Notifier<StudySessionState> {
  StudySessionNotifier(this.key);

  final StudySessionKey key;

  @override
  StudySessionState build() {
    // Read once: the session must not reset when card statuses change.
    final decks = ref.read(decksProvider).requireValue;
    final deck = decks.firstWhere((d) => d.id == key.deckId);
    final ordered = [...deck.chapters]
      ..sort((a, b) => a.index.compareTo(b.index));
    final chapters = key.chapterId == null
        ? ordered
        : [ordered.firstWhere((c) => c.id == key.chapterId)];
    return _enterChapter(chapters, 0);
  }

  static StudySessionState _enterChapter(List<Chapter> chapters, int pos) {
    final queue = chapters[pos]
        .cards
        .where((c) => c.status == CardStatus.newCard)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return StudySessionState(
      chapters: chapters,
      chapterPos: pos,
      queue: queue,
      knownThisChapter: 0,
      phase:
          queue.isEmpty ? SessionPhase.chapterSummary : SessionPhase.studying,
    );
  }

  /// Swipe right: mark the current card known and advance.
  Future<void> markKnown() async {
    final card = state.currentCard;
    if (card == null) return;
    // Advance synchronously so the dismissed card leaves the tree at once.
    final queue = state.queue.sublist(1);
    state = state.copyWith(
      queue: queue,
      knownThisChapter: state.knownThisChapter + 1,
      phase:
          queue.isEmpty ? SessionPhase.chapterSummary : SessionPhase.studying,
    );
    await ref
        .read(decksProvider.notifier)
        .setCardStatus(key.deckId, card.id, CardStatus.known);
  }

  /// Swipe left: requeue the current card at the end of the chapter.
  void markAgain() {
    if (state.queue.length < 2) return;
    state = state.copyWith(
      queue: [...state.queue.sublist(1), state.queue.first],
    );
  }

  void continueToNextChapter() {
    if (state.nextChapter == null) {
      state = state.copyWith(phase: SessionPhase.finished);
    } else {
      state = _enterChapter(state.chapters, state.chapterPos + 1);
    }
  }
}
