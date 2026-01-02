import 'dart:async';
import 'package:flutter/material.dart';

/// أداة لتحويل الثواني إلى نص
class TimeUtils {
  static String formatHmsFromSeconds(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    return '${h.toString().padLeft(2, '0')}:'
           '${m.toString().padLeft(2, '0')}:'
           '${s.toString().padLeft(2, '0')}';
  }

  static String formatHmFromSeconds(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    return '${h.toString().padLeft(2, '0')}:'
           '${m.toString().padLeft(2, '0')}';
  }
}

class LiveTimer extends StatefulWidget {
  final int baseSeconds;           // من المستودع (effectiveSeconds الحالي)
  final DateTime? runningSince;    // null إذا ليست Running
  final bool showSeconds;          // HH:MM:SS بدل HH:MM
  final TextStyle? style;

  const LiveTimer({
    super.key,
    required this.baseSeconds,
    required this.runningSince,
    this.showSeconds = true,
    this.style,
  });

  @override
  State<LiveTimer> createState() => _LiveTimerState();
}

class _LiveTimerState extends State<LiveTimer> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (widget.runningSince != null) _start();
  }

  @override
  void didUpdateWidget(covariant LiveTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.runningSince == null && widget.runningSince != null) {
      _start();
    } else if (oldWidget.runningSince != null && widget.runningSince == null) {
      _stop();
    }
  }

  void _start() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  void _stop() {
    _t?.cancel();
    _t = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  int _seconds() {
    final base = widget.baseSeconds;
    if (widget.runningSince == null) return base;
    final extra = DateTime.now().difference(widget.runningSince!).inSeconds;
    return base + (extra > 0 ? extra : 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = _seconds();
    final text = widget.showSeconds
        ? TimeUtils.formatHmsFromSeconds(s)
        : TimeUtils.formatHmFromSeconds(s);
    return Text(text, style: widget.style);
  }
}
