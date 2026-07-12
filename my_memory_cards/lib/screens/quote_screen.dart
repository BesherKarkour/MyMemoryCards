import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/language.dart';
import '../models/upload_job.dart';
import '../providers/credits_provider.dart';
import '../providers/upload_providers.dart';
import 'credit_store_screen.dart';
import 'processing_screen.dart';

/// One screen, one confirm button (plan §10.4): detected language and target
/// language are editable, and nothing is charged before confirm.
class QuoteScreen extends ConsumerWidget {
  const QuoteScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(uploadFlowProvider);
    final credits = ref.watch(creditsProvider);
    final notifier = ref.read(uploadFlowProvider.notifier);
    final theme = Theme.of(context);
    if (job == null) return const Scaffold(body: SizedBox.shrink());

    final conflict = notifier.languagesConflict;
    final price = job.quotedCredits;
    final priceLabel = '$price credit${price == 1 ? '' : 's'}';
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Leaving without paying abandons the quote; after payment the job
        // lives on for the processing screen.
        if (didPop && job.status == JobStatus.quoted) notifier.reset();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Your quote')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(job.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              job.fileName,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.outline),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<AppLanguage>(
              key: const Key('sourceLanguage'),
              initialValue: job.sourceLanguage,
              decoration: const InputDecoration(
                labelText: 'Book language (detected)',
                border: OutlineInputBorder(),
              ),
              items: _languageItems,
              onChanged: (language) {
                if (language != null) notifier.setSourceLanguage(language);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<AppLanguage>(
              key: const Key('targetLanguage'),
              initialValue: job.targetLanguage,
              decoration: const InputDecoration(
                labelText: 'Translate into',
                border: OutlineInputBorder(),
              ),
              items: _languageItems,
              onChanged: (language) {
                if (language != null) notifier.setTargetLanguage(language);
              },
            ),
            if (conflict) ...[
              const SizedBox(height: 8),
              Text(
                'This book is already in ${job.sourceLanguage.displayName} — '
                'choose a different translation language.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              '${_count(job.chapterTitles.length, 'chapter')} · '
              '${_count(job.normalizedPages, 'page')}',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              job.normalizedPages < 50
                  ? 'Price: $priceLabel (minimum 1 credit)'
                  : 'Price: $priceLabel',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Your balance: '
                    '${_count(credits, 'credit')}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => const CreditStoreScreen()),
                  ),
                  child: const Text('Get credits'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed:
                  conflict ? null : () => _confirm(context, ref, priceLabel),
              child: Text('Confirm & pay $priceLabel'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(
      BuildContext context, WidgetRef ref, String priceLabel) async {
    final paid = await ref.read(uploadFlowProvider.notifier).confirm();
    if (!context.mounted) return;
    if (paid) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const ProcessingScreen()),
      );
    } else {
      // The only refusal reachable from an enabled button is a short balance.
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CreditStoreScreen()),
      );
    }
  }

  static final _languageItems = [
    for (final language in AppLanguage.values)
      DropdownMenuItem(value: language, child: Text(language.displayName)),
  ];
}

String _count(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';
