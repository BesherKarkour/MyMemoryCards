import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/deck.dart';
import '../providers/providers.dart';
import '../widgets/progress_ring.dart';
import 'card_player_screen.dart';

class DeckScreen extends ConsumerWidget {
  const DeckScreen({super.key, required this.deckId});

  final String deckId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(decksProvider);
    return decks.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) =>
          Scaffold(body: Center(child: Text('Could not load deck: $error'))),
      data: (decks) {
        final deck = decks.firstWhere((d) => d.id == deckId);
        final chapters = [...deck.chapters]
          ..sort((a, b) => a.index.compareTo(b.index));
        final firstUnfinished = chapters
            .where((c) =>
                c.cards.any((card) => card.status == CardStatus.newCard))
            .firstOrNull;
        return Scaffold(
          appBar: AppBar(title: Text(deck.title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.menu_book),
                      label: const Text('Study whole book'),
                      onPressed: () => _startSession(context, chapterId: null),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Continue'),
                      onPressed: firstUnfinished == null
                          ? null
                          : () => _startSession(context,
                              chapterId: firstUnfinished.id),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              for (final chapter in chapters)
                _ChapterTile(
                  chapter: chapter,
                  onTap: () => _startSession(context, chapterId: chapter.id),
                ),
            ],
          ),
        );
      },
    );
  }

  void _startSession(BuildContext context, {required String? chapterId}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CardPlayerScreen(deckId: deckId, chapterId: chapterId),
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({required this.chapter, required this.onTap});

  final Chapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final allKnown = chapter.knownCount == chapter.cardCount;
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.secondaryContainer,
          child: Text('${chapter.index + 1}'),
        ),
        title: Text(chapter.title),
        subtitle: allKnown ? const Text('No new words') : null,
        trailing: ProgressRing(
          done: chapter.knownCount,
          total: chapter.cardCount,
          size: 48,
        ),
        onTap: onTap,
      ),
    );
  }
}
