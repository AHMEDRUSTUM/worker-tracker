import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart'; // 👈 استيراد الترجمة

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

  // تم تعديل هذه الدالة لتأخذ نص الخطأ المترجم
  String? _req(String? v, String errorMsg) {
    if ((v ?? '').trim().isEmpty) return errorMsg;
    return null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!; // الوصول للترجمة داخل الدالة

    if (!_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.termsError)), // 'يرجى قبول الشروط'
      );
      return;
    }
    if (!_form.currentState!.validate()) return;
    
    if (_pass.text != _pass2.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.passMismatch)), // 'غير متطابقتين'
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
          title: Text(l10n.requestSent), // 'تم الإرسال'
          content: Text(l10n.requestSentMsg), // 'بانتظار الموافقة...'
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.ok), // 'حسناً'
            ),
          ],
        ),
      );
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
    final l10n = AppLocalizations.of(context)!; // تعريف المتغير

    return AuthScaffold(
      title: l10n.signupTitle, // 'طلب انضمام'
      subtitle: l10n.signupSubtitle, // 'املأ بياناتك...'
      // ignore: sort_child_properties_last
      child: Form(
        key: _form,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: AuthTextField(
                    controller: _first,
                    label: l10n.firstName, // 'الاسم'
                    validator: (v) => _req(v, l10n.fieldRequired),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AuthTextField(
                    controller: _last,
                    label: l10n.lastName, // 'الكنية'
                    validator: (v) => _req(v, l10n.fieldRequired),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _email,
              label: l10n.email, // 'البريد'
              keyboard: TextInputType.emailAddress,
              validator: (v) {
                final s = (v ?? '').trim();
                if (s.isEmpty) return l10n.fieldRequired;
                // يفضل إضافة invalidEmail في ARB إذا لم تكن موجودة واستخدامها هنا
                if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(s)) return 'Format Error'; 
                return null;
              },
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _job,
              label: l10n.jobTitle, // 'المسمى الوظيفي'
              validator: (v) => _req(v, l10n.fieldRequired),
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _pass,
              label: l10n.password, // 'كلمة السر'
              isPassword: true,
              validator: (v) {
                 final s = (v ?? '');
                 // يفضل استخدام l10n.shortPassword
                 if (s.length < 6) return 'Min 6 chars'; 
                 return null;
              },
            ),
            const SizedBox(height: 12),
            AuthTextField(
              controller: _pass2,
              label: l10n.confirmPassword, // 'تأكيد كلمة السر'
              isPassword: true,
              validator: (v) {
                 final s = (v ?? '');
                 if (s.length < 6) return 'Min 6 chars';
                 return null;
              },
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
                    l10n.agreePolicy, // 'أوافق على السياسة...'
                    style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.send),
                label: _loading 
                    ? const Text('...') 
                    : Text(l10n.sendRequest), // 'إرسال الطلب'
                onPressed: _loading ? null : _submit,
              ),
            ),
          ],
        ),
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(l10n.haveAccount, style: TextStyle(color: cs.onSurfaceVariant)), // 'لديك حساب؟'
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.backToLogin), // 'العودة'
          ),
        ],
      ),
    );
  }
}