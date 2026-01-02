import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class StatusBadge extends StatelessWidget {
  final String label;          // مثال: pending, approved, rejected, running, paused, grace, ended
  final EdgeInsetsGeometry? padding;
  final IconData? icon;
  final Color? color;

  const StatusBadge({
    super.key,
    required this.label,
    this.padding,
    this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = label.toLowerCase();

    final (IconData ic, Color base) = switch (l) {
      'pending' || 'بانتظار' => (Icons.hourglass_top, cs.tertiary),
      'approved' || 'موافق'  => (Icons.verified, cs.primary),
      'rejected' || 'مرفوض'  => (Icons.block, cs.error),
      'running'              => (Icons.play_arrow, cs.primary),
      'paused'               => (Icons.pause, Colors.deepOrange),
      'grace' || 'outside'   => (Icons.timer, Colors.orange),
      'ended'                => (Icons.stop, Colors.grey),
      _                      => (Icons.info_outline, cs.secondary),
    };

    final c = color ?? base;
    final textColor = _bestTextOn(c);
    final labelText = _localizedLabel(AppLocalizations.of(context), l) ?? label;
    return Container(
      padding: padding ?? const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: c.withOpacity(.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withOpacity(.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? ic, size: 16, color: textColor),
          const SizedBox(width: 6),
          Text(labelText, style: TextStyle(fontWeight: FontWeight.w600, color: textColor)),
        ],
      ),
    );
  }

  String? _localizedLabel(AppLocalizations? l10n, String l) {
    if (l10n == null) return null;
    return switch (l) {
      'pending' => l10n.statusBadgePending,
      'approved' => l10n.statusBadgeApproved,
      'rejected' => l10n.statusBadgeRejected,
      'running' => l10n.statusBadgeRunning,
      'paused' => l10n.statusBadgePaused,
      'grace' || 'outside' => l10n.statusBadgeGrace,
      'ended' => l10n.statusBadgeEnded,
      _ => null,
    };
  }

  Color _bestTextOn(Color c) {
    final dark = (0.299 * c.red + 0.587 * c.green + 0.114 * c.blue) < 160;
    return dark ? Colors.white : Colors.black87;
  }
}
