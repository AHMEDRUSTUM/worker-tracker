import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:worker_tracker/domain/entities/user_doc.dart';
import 'package:worker_tracker/presentation/pages/auth/calm_sign_in_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'presentation/providers/fake_auth_provider.dart'; // سنستبدل تنفيذه الآن ليتصل بـ Firebase
import 'presentation/pages/auth/pending_page.dart';
import 'presentation/pages/admin/admin_home_page.dart';
import 'presentation/pages/worker/worker_home_page.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // 👈 هذا السطر هو الحل، يقوم بتحميل بيانات اللغة العربية
  await initializeDateFormatting('ar', null);

  // ✅ جرّب أولاً Hybrid Composition (أكثر استقرارًا غالبًا)
  if (Platform.isAndroid) {
    AndroidGoogleMapsFlutter.useAndroidViewSurface = true;
    // لا تستدعِ warmup هنا لتجنّب أخطاء الإصدار.
  }


  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(
      authControllerProvider,
    ); // يرجع UserDoc? من Firestore

    Widget home;
    if (auth == null) {
      home = const CalmSignInPage(); // أو CalmSignInPage (انظر أدناه)
    } else if (auth.status == UserStatus.pending) {
      home = const PendingPage();
    } else if (auth.role == UserRole.admin) {
      home = const AdminHomePage();
    } else {
      home = const WorkerHomePage();
    }

    return MaterialApp(
      title: 'تعقّب العمال',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: home,
    );
  }
}
