import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/auth/auth_scaffold.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../providers/fake_auth_provider.dart';

class FirstTimeSignupPage extends ConsumerStatefulWidget {
  const FirstTimeSignupPage({super.key});

  @override
  ConsumerState<FirstTimeSignupPage> createState() => _FirstTimeSignupPageState();
}

class _FirstTimeSignupPageState extends ConsumerState<FirstTimeSignupPage> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _job = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _loading = false;
  bool _accepted = true;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _email.dispose();
    _job.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  String? _req(String? v, String label) {
    if ((v ?? '').trim().isEmpty) return 'أدخل $label';
    return null;
  }

  String? _validateEmail(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'أدخل البريد الإلكتروني';
    final ok = RegExp(r'^\S+@\S+\.\S+$').hasMatch(s);
    if (!ok) return 'صيغة بريد غير صحيحة';
    return null;
  }

  String? _validatePassword(String? v) {
    final s = (v ?? '');
    if (s.length < 6) return 'كلمة السر لا تقل عن 6 محارف';
    return null;
  }

  Future<void> _submit() async {
    if (!_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى قبول الشروط أولًا.')),
      );
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_pass.text != _pass2.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('كلمتا السر غير متطابقتين')),
      );
      return;
    }

    setState(() => _loading = true);
    HapticFeedback.lightImpact();

    try {
      await ref.read(authControllerProvider.notifier).requestJoin(
            firstName: _first.text.trim(),
            lastName: _last.text.trim(),
            email: _email.text.trim(),
            jobTitle: _job.text.trim(),
            password: _pass.text,
          );

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('تم إرسال الطلب'),
          content: const Text('حسابك الآن بانتظار موافقة الأدمن.\nيمكنك محاولة تسجيل الدخول لاحقًا.'),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('حسنًا'),
            ),
          ],
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر إنشاء الحساب: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AuthScaffold(
      title: 'طلب انضمام',
      subtitle: 'املأ بياناتك لإرسال طلبك إلى الأدمن',
      child: Form(
        key: _form,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AuthTextField(
                    controller: _first,
                    label: 'الاسم',
                    validator: (v) => _req(v, 'الاسم'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AuthTextField(
                    controller: _last,
                    label: 'الكنية',
                    validator: (v) => _req(v, 'الكنية'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _email,
              label: 'البريد الإلكتروني',
              keyboard: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _job,
              label: 'المسمّى الوظيفي',
              validator: (v) => _req(v, 'المسمّى'),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _pass,
              label: 'كلمة السر',
              isPassword: true,
              validator: _validatePassword,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _pass2,
              label: 'تأكيد كلمة السر',
              isPassword: true,
              validator: _validatePassword,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Checkbox(
                  value: _accepted,
                  onChanged: (v) => setState(() => _accepted = v ?? false),
                ),
                Expanded(
                  child: Text(
                    'أوافق على سياسة الاستخدام وحفظ الموقع أثناء الوردية.',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.send),
                label: _loading ? const Text('...') : const Text('إرسال الطلب'),
                onPressed: _loading ? null : _submit,
              ),
            ),
          ],
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('لديك حساب؟', style: TextStyle(color: cs.onSurfaceVariant)),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('العودة لتسجيل الدخول'),
          ),
        ],
      ),
    );
  }
}
