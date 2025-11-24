import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../widgets/auth/auth_scaffold.dart';
import '../../widgets/auth/auth_text_field.dart';
import '../../providers/fake_auth_provider.dart';
import 'first_time_signup_page.dart';

class CalmSignInPage extends ConsumerStatefulWidget {
  const CalmSignInPage({super.key});

  @override
  ConsumerState<CalmSignInPage> createState() => _CalmSignInPageState();
}

class _CalmSignInPageState extends ConsumerState<CalmSignInPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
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
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    HapticFeedback.lightImpact();

    try {
      await ref
          .read(authControllerProvider.notifier)
          .signIn(_email.text.trim(), _password.text.trim());
      // لا نوجّه يدويًا — MyApp يراقب الحالة وينقلك تلقائيًا
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('فشل تسجيل الدخول: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return AuthScaffold(
      title: 'أهلًا بك 👋',
      subtitle: 'سجّل الدخول لمتابعة تعقّب الوردية',
      child: Form(
        key: _form,
        child: Column(
          children: [
            AuthTextField(
              controller: _email,
              label: 'البريد الإلكتروني',
              keyboard: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _password,
              label: 'كلمة السر',
              isPassword: true,
              validator: _validatePassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.login),
                label: _loading ? const Text('...') : const Text('تسجيل الدخول'),
                onPressed: _loading ? null : _submit,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('استرجاع كلمة السر لاحقًا')),
                );
              },
              child: const Text('نسيت كلمة السر؟'),
            ),
          ],
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('أول مرة هنا؟', style: TextStyle(color: cs.onSurfaceVariant)),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FirstTimeSignupPage()),
              );
            },
            child: const Text('اطلب الانضمام'),
          ),
        ],
      ),
    );
  }
}
