import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/pricing.dart';
import '../providers/credits_provider.dart';

/// Mock credit store (plan §10.9). Purchases are faked with a short delay;
/// real IAP arrives with the payments slice.
class CreditStoreScreen extends ConsumerStatefulWidget {
  const CreditStoreScreen({super.key});

  @override
  ConsumerState<CreditStoreScreen> createState() => _CreditStoreScreenState();
}

class _CreditStoreScreenState extends ConsumerState<CreditStoreScreen> {
  int? _buyingIndex;

  Future<void> _buy(int index, CreditPack pack) async {
    setState(() => _buyingIndex = index);
    // Fake store round-trip.
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    await ref.read(creditsProvider.notifier).add(pack.credits);
    if (!mounted) return;
    setState(() => _buyingIndex = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${pack.credits} credits added')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final credits = ref.watch(creditsProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Credit store'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                const Icon(Icons.toll),
                const SizedBox(width: 4),
                Text('$credits', style: theme.textTheme.titleMedium),
              ],
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            '1 credit processes up to 50 pages of a book.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.outline),
          ),
          const SizedBox(height: 12),
          for (final (index, pack) in creditPacks.indexed) ...[
            Card(
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: const Icon(Icons.toll),
                title: Text(
                    '${pack.credits} credit${pack.credits == 1 ? '' : 's'}'),
                trailing: FilledButton(
                  onPressed:
                      _buyingIndex == null ? () => _buy(index, pack) : null,
                  child: _buyingIndex == index
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(pack.priceLabel),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}
