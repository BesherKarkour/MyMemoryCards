import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/deck.dart';
import '../models/upload_job.dart';
import '../providers/credits_provider.dart';
import '../providers/providers.dart';
import '../providers/upload_providers.dart';
import '../widgets/progress_ring.dart';
import 'credit_store_screen.dart';
import 'deck_screen.dart';
import 'processing_screen.dart';
import 'quote_screen.dart';
import 'settings_screen.dart';

const _maxUploadBytes = 50 * 1024 * 1024;
const _supportedExtensions = {'pdf', 'epub', 'docx'};

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Finish a paid book that the app was closed on.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(uploadFlowProvider)?.status != JobStatus.paid) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ProcessingScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final decks = ref.watch(decksProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('MyMemoryCards'),
        actions: [
          const _CreditBadge(),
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
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Add book'),
        onPressed: () => _addBook(context, ref),
      ),
    );
  }

  Future<void> _addBook(BuildContext context, WidgetRef ref) async {
    final picked = await ref.read(filePickerProvider)();
    if (picked == null || !context.mounted) return;

    // Re-validate in Dart: the picker's filter is advisory (Android SAF can
    // ignore it). Extension-only by design in the mock slice; the real
    // pipeline validates by magic bytes (plan D4).
    final name = picked.fileName;
    final extension =
        name.contains('.') ? name.split('.').last.toLowerCase() : '';
    if (!_supportedExtensions.contains(extension)) {
      return _showRejection(
          context, 'Only PDF, EPUB and DOCX files are supported.');
    }
    if (picked.sizeBytes > _maxUploadBytes) {
      return _showRejection(
          context, "Files larger than 50 MB aren't supported.");
    }

    final rejection = ref.read(uploadFlowProvider.notifier).start(picked);
    if (!context.mounted) return;
    if (rejection != null) {
      return _showRejection(context, rejection.reason);
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const QuoteScreen()),
    );
  }

  void _showRejection(BuildContext context, String reason) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Can't add this book"),
        content: Text(reason),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _CreditBadge extends ConsumerWidget {
  const _CreditBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credits = ref.watch(creditsProvider);
    return TextButton.icon(
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CreditStoreScreen()),
      ),
      icon: const Icon(Icons.toll),
      label: Text('$credits'),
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
