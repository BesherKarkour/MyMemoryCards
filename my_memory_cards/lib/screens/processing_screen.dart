import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/upload_job.dart';
import '../providers/upload_providers.dart';
import 'deck_screen.dart';

/// Simulated pipeline progress (plan §10.5). In the real product the job
/// runs server-side and survives the app (plan P2); here the mock run is
/// shielded from back-navigation until it finishes, and starts over on the
/// next launch if the app is closed.
class ProcessingScreen extends ConsumerStatefulWidget {
  const ProcessingScreen({super.key});

  @override
  ConsumerState<ProcessingScreen> createState() => _ProcessingScreenState();
}

class _ProcessingScreenState extends ConsumerState<ProcessingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(uploadFlowProvider.notifier).runProcessing();
    });
  }

  @override
  Widget build(BuildContext context) {
    final job = ref.watch(uploadFlowProvider);
    final theme = Theme.of(context);
    if (job == null) return const Scaffold(body: SizedBox.shrink());

    final ready = job.status == JobStatus.ready;
    return PopScope(
      canPop: ready,
      child: Scaffold(
        appBar: AppBar(
          title: Text(job.title),
          automaticallyImplyLeading: ready,
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            for (final stage in _Stage.values) _StageRow(stage: stage, job: job),
            const SizedBox(height: 24),
            if (ready) ...[
              Text(
                '“${job.title}” is ready!',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _openDeck(context),
                child: const Text('Open deck'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => _done(context),
                child: const Text('Done'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openDeck(BuildContext context) {
    final notifier = ref.read(uploadFlowProvider.notifier);
    final deckId = notifier.readyDeckId;
    notifier.reset();
    if (deckId == null) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => DeckScreen(deckId: deckId)),
    );
  }

  void _done(BuildContext context) {
    ref.read(uploadFlowProvider.notifier).reset();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}

enum _Stage {
  analyzing('Analyzing', [JobStatus.paid, JobStatus.analyzing]),
  extracting('Extracting text', [JobStatus.extracting]),
  generating('Generating cards', [JobStatus.generating]),
  filtering('Filtering', [JobStatus.filtering]);

  const _Stage(this.label, this.activeStatuses);

  final String label;
  final List<JobStatus> activeStatuses;

  /// Pipeline position used to mark earlier stages as done.
  static const _order = [
    JobStatus.paid,
    JobStatus.analyzing,
    JobStatus.extracting,
    JobStatus.generating,
    JobStatus.filtering,
    JobStatus.ready,
  ];

  bool isActive(JobStatus status) => activeStatuses.contains(status);

  bool isDone(JobStatus status) =>
      _order.indexOf(status) > _order.indexOf(activeStatuses.last);
}

class _StageRow extends StatelessWidget {
  const _StageRow({required this.stage, required this.job});

  final _Stage stage;
  final UploadJob job;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = stage.isActive(job.status);
    final done = stage.isDone(job.status);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (done)
            Icon(Icons.check_circle, color: theme.colorScheme.primary)
          else if (active)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          else
            Icon(Icons.circle_outlined, color: theme.colorScheme.outline),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stage.label, style: theme.textTheme.titleMedium),
                if (stage == _Stage.generating &&
                    job.status == JobStatus.generating) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Generating chapter ${job.generatingChapter} '
                    'of ${job.chapterTitles.length}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: job.generatingChapter / job.chapterTitles.length,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
