import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/fake_auth_provider.dart';

class PendingPage extends ConsumerWidget {
  const PendingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // استخدام ألوان الثيم الحالي للتطبيق لضمان التناسق
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      // إزالة الـ AppBar لجعله تصميم صفحة كاملة (Full Screen design) أنظف
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 2), // دفع المحتوى للمنتصف العلوي قليلاً

              // --- 1. الأيقونة المحسنة ---
              Container(
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  // خلفية دائرية فاتحة بلون الثيم الأساسي
                  color: colorScheme.primaryContainer.withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.hourglass_top_rounded, // أيقونة أجمل
                  size: 80,
                  color: colorScheme.primary,
                ),
              ),

              const SizedBox(height: 32),

              // --- 2. النصوص بتسلسل هرمي ---
              Text(
                'طلبك قيد المراجعة',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'تم إرسال بياناتك إلى المسؤول بنجاح.\nيرجى الانتظار حتى تتم الموافقة على حسابك وتعيين موقع العمل الخاص بك.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant, // لون خط أفتح قليلاً
                  height: 1.5, // مسافة بين الأسطر للقراءة المريحة
                ),
                textAlign: TextAlign.center,
              ),

              const Spacer(flex: 3), // مساحة مرنة لدفع الزر للأسفل

              // --- 3. زر تسجيل الخروج المحسن ---
              SizedBox(
                width: double.infinity, // الزر يأخذ كامل العرض
                height: 54,
                child: OutlinedButton.icon(
                   // استخدمنا OutlinedButton بدلاً من Filled ليكون أقل حدة
                   // ويمكنك تغييره لـ FilledButton إذا أردت
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    side: const BorderSide(color: Colors.redAccent),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => ref.read(authControllerProvider.notifier).logout(),
                ),
              ),
                 const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}