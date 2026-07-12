import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/providers.dart';
import '../widgets/study_card.dart';

class CardPlayerScreen extends ConsumerWidget {
  const CardPlayerScreen({super.key, required this.deckId, this.chapterId});

  final String deckId;

  /// Null studies the whole book, walking chapters in order.
  final String? chapterId;

  StudySessionKey get _key => (deckId: deckId, chapterId: chapterId);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(studySessionProvider(_key));
    final notifier = ref.read(studySessionProvider(_key).notifier);
    return Scaffold(
      appBar: AppBar(title: Text(session.currentChapter.title)),
      body: switch (session.phase) {
        SessionPhase.studying =>
          _StudyView(session: session, notifier: notifier),
        SessionPhase.chapterSummary ||
        SessionPhase.finished =>
          _SummaryView(session: session, notifier: notifier),
      },
    );
  }
}

class _StudyView extends StatelessWidget {
  const _StudyView({required this.session, required this.notifier});

  final StudySessionState session;
  final StudySessionNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = session.currentCard!;
    final lastCard = session.queue.length == 1;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            '${session.chapterProgressDone} of '
            '${session.chapterProgressTotal} known',
            style: theme.textTheme.labelLarge,
          ),
          Expanded(
            child: Center(
              child: SizedBox(
                width: 340,
                height: 440,
                child: Dismissible(
                  key: ValueKey(card.id),
                  // The last card can only leave to the right (known);
                  // "again" would re-show the same card.
                  direction: lastCard
                      ? DismissDirection.startToEnd
                      : DismissDirection.horizontal,
                  onDismissed: (direction) {
                    if (direction == DismissDirection.startToEnd) {
                      notifier.markKnown();
                    } else {
                      notifier.markAgain();
                    }
                  },
                  background: const _SwipeHint(
                    alignment: Alignment.centerLeft,
                    icon: Icons.check_circle,
                    label: 'Known',
                    color: Colors.green,
                  ),
                  secondaryBackground: const _SwipeHint(
                    alignment: Alignment.centerRight,
                    icon: Icons.replay_circle_filled,
                    label: 'Not Known',
                    color: Colors.orange,
                  ),
                  child:
                      StudyCard(key: ValueKey('flip-${card.id}'), card: card),
                ),
              ),
            ),
          ),
          Text(
            'Tap the card to flip · swipe right if you know it',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.replay),
                label: const Text('Not Known'),
                onPressed: lastCard ? null : notifier.markAgain,
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                icon: const Icon(Icons.check),
                label: const Text('Known'),
                onPressed: notifier.markKnown,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.alignment,
    required this.icon,
    required this.label,
    required this.color,
  });

  final Alignment alignment;
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryView extends StatelessWidget {
  const _SummaryView({required this.session, required this.notifier});

  final StudySessionState session;
  final StudySessionNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final known = session.knownThisChapter;
    final next = session.nextChapter;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.celebration,
              size: 64, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            '$known new ${known == 1 ? 'word' : 'words'} known',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          if (next != null)
            FilledButton.icon(
              icon: const Icon(Icons.arrow_forward),
              label: Text('Next: ${next.title}'),
              onPressed: notifier.continueToNextChapter,
            )
          else
            FilledButton.icon(
              icon: const Icon(Icons.done),
              label: const Text('Done'),
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}
