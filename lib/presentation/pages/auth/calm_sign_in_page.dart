import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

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

  // استخدام نصوص الترجمة للتحقق
  String? _validateEmail(String? v, AppLocalizations l10n) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return l10n.fieldRequired;
    final ok = RegExp(r'^\S+@\S+\.\S+$').hasMatch(s);
    if (!ok) return 'Format Error'; // يفضل إضافة invalidEmail للترجمة
    return null;
  }

  String? _validatePassword(String? v, AppLocalizations l10n) {
    final s = (v ?? '');
    if (s.length < 6) return 'Min 6 chars'; // يفضل إضافة shortPassword للترجمة
    return null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    HapticFeedback.lightImpact();

    // نحتاج الترجمة داخل الـ submit لرسائل الخطأ
    final l10n = AppLocalizations.of(context)!;

    try {
      await ref
          .read(authControllerProvider.notifier)
          .signIn(_email.text.trim(), _password.text.trim());
      // لا نوجّه يدويًا — MyApp يراقب الحالة
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l10n.error}: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!; // 👈 تعريف المتغير

    return AuthScaffold(
      title: l10n.welcomeBack, // 'أهلاً بك 👋'
      subtitle: l10n.signInToContinue, // 'سجّل الدخول لمتابعة...'
      // ignore: sort_child_properties_last
      child: Form(
        key: _form,
        child: Column(
          children: [
            AuthTextField(
              controller: _email,
              label: l10n.email, // 'البريد الإلكتروني'
              keyboard: TextInputType.emailAddress,
              validator: (v) => _validateEmail(v, l10n),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _password,
              label: l10n.password, // 'كلمة السر'
              isPassword: true,
              validator: (v) => _validatePassword(v, l10n),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.login),
                label: _loading 
                    ? const Text('...') 
                    : Text(l10n.loginBtn), // 'تسجيل الدخول'
                onPressed: _loading ? null : _submit,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.recoverLater)), // 'استرجاع لاحقًا'
                );
              },
              child: Text(l10n.forgotPassword), // 'نسيت كلمة السر؟'
            ),
          ],
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(l10n.firstTimeHere, style: TextStyle(color: cs.onSurfaceVariant)), // 'أول مرة هنا؟'
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FirstTimeSignupPage()),
              );
            },
            child: Text(l10n.requestJoinBtn), // 'اطلب الانضمام'
          ),
        ],
      ),
    );
  }
}