import 'package:flutter/material.dart';

class StatsCard extends StatelessWidget {
  final String label;
  final int? value;                 // null = جار التحميل
  final IconData icon;
  final Color? color;
  final VoidCallback? onTap;

  const StatsCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = color ?? cs.primary;

    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.withOpacity(.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: c, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: cs.onSurfaceVariant)),
                const SizedBox(height: 6),
                value == null
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        value.toString(),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_left, color: cs.onSurfaceVariant),
        ],
      ),
    );

    return onTap == null
        ? card
        : InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: card);
  }
}
