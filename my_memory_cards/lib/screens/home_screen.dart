import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/deck.dart';
import '../providers/providers.dart';
import '../widgets/progress_ring.dart';
import 'deck_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decks = ref.watch(decksProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('MyMemoryCards'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: decks.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('Could not load decks: $error')),
        data: (decks) => ListView(
          padding: const EdgeInsets.all(16),
          children: [for (final deck in decks) _DeckTile(deck: deck)],
        ),
      ),
    );
  }
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({required this.deck});

  final Deck deck;

  @override
  Widget build(BuildContext context) {
    final pair =
        '${deck.sourceLanguage.toUpperCase()} → ${deck.targetLanguage.toUpperCase()}';
    final chapters = deck.chapters.length == 1
        ? '1 chapter'
        : '${deck.chapters.length} chapters';
    return Card(
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: ProgressRing(done: deck.knownCount, total: deck.cardCount),
        title: Text(deck.title),
        subtitle: Text('$pair · $chapters'),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DeckScreen(deckId: deck.id),
          ),
        ),
      ),
    );
  }
}
