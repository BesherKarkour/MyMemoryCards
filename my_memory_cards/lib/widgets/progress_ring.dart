import 'package:flutter/material.dart';

/// Circular progress ring with a "done / total" label in the center.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 56,
  });

  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: total == 0 ? 0 : done / total,
            strokeWidth: 4,
            strokeCap: StrokeCap.round,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: FittedBox(
                child: Text('$done / $total', style: theme.textTheme.labelSmall),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
