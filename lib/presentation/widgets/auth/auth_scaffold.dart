import 'dart:ui';
import 'package:flutter/material.dart';

class AuthScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;

  const AuthScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // خلفية هادئة
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: isDark
                      ? [cs.surface, cs.surfaceContainerHighest]
                      : [cs.surface, cs.surfaceContainerHighest],
                ),
              ),
            ),
          ),
          // فقاعات لطيفة
          Positioned(top: -60, right: -40, child: _Blob(color: cs.primary.withOpacity(.15), size: 180)),
          Positioned(bottom: -70, left: -30, child: _Blob(color: cs.tertiary.withOpacity(.12), size: 220)),

          // بطاقة المحتوى
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surface.withOpacity(.88),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: cs.outlineVariant),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                          child: LayoutBuilder(
                            builder: (context, box) {
                              // ارتفاع أقصى للبطاقة = ارتفاع متاح داخل الشاشة (مع هامش بسيط)
                              final maxH = box.maxHeight; // يساوي تقريباً ارتفاع SafeArea
                              return ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: maxH),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // العنوان
                                    Text(
                                      title,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                                    ),
                                    if (subtitle != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        subtitle!,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: cs.onSurfaceVariant),
                                      ),
                                    ],
                                    const SizedBox(height: 12),

                                    // ✅ محتوى قابل للتمرير لمنع Overflow
                                    Flexible(
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.only(bottom: 8),
                                        child: child,
                                      ),
                                    ),

                                    if (footer != null) ...[
                                      const SizedBox(height: 12),
                                      Divider(color: cs.outlineVariant, height: 24),
                                      // اجعل الفوتر ثابتًا أسفل البطاقة
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 4),
                                        child: footer!,
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  final double size;
  const _Blob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        color: color, shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: color, blurRadius: 40, spreadRadius: 10)],
      ),
    );
  }
}
