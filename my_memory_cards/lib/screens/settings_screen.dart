import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/language.dart';
import '../providers/settings_providers.dart';
import '../theme/card_designs.dart';
import '../widgets/design_card.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(cardDesignProvider);
    final targetLanguage = ref.watch(defaultTargetLanguageProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Translation language', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'New books are translated into this language by default. '
            'Existing decks keep their language pair.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<AppLanguage>(
            key: const Key('defaultTargetLanguage'),
            initialValue: targetLanguage,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              for (final language in AppLanguage.values)
                DropdownMenuItem(
                  value: language,
                  child: Text(language.displayName),
                ),
            ],
            onChanged: (language) {
              if (language != null) {
                ref
                    .read(defaultTargetLanguageProvider.notifier)
                    .select(language);
              }
            },
          ),
          const SizedBox(height: 24),
          Text('Card design', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Choose how your flashcards look in the study player.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 12),
          for (final design in CardDesign.values) ...[
            _DesignTile(
              design: design,
              selected: design == selected,
              onTap: () =>
                  ref.read(cardDesignProvider.notifier).select(design),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _DesignTile extends StatelessWidget {
  const _DesignTile({
    required this.design,
    required this.selected,
    required this.onTap,
  });

  final CardDesign design;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spec = design.spec;
    return Material(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? theme.colorScheme.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              _MiniCard(child: DesignPreviewCard(design: design, faceUp: false)),
              const SizedBox(width: 8),
              _MiniCard(child: DesignPreviewCard(design: design, faceUp: true)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(spec.name, style: theme.textTheme.titleMedium),
              ),
              if (selected)
                Icon(Icons.check_circle, color: theme.colorScheme.primary)
              else
                Icon(Icons.circle_outlined, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

/// Scales the 220×300 preview card down to a thumbnail.
class _MiniCard extends StatelessWidget {
  const _MiniCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 81,
      height: 110,
      child: FittedBox(fit: BoxFit.contain, child: child),
    );
  }
}
