import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';

// 👇 1. استيرادات الترجمة الضرورية
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'firebase_options.dart';
import 'domain/entities/user_doc.dart';
import 'presentation/pages/auth/calm_sign_in_page.dart';
import 'presentation/providers/fake_auth_provider.dart';
import 'presentation/pages/auth/pending_page.dart';
import 'presentation/pages/admin/admin_home_page.dart';
import 'presentation/pages/worker/worker_home_page.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  
  // تهيئة تنسيق التواريخ للغتين
  await initializeDateFormatting('ar', null);
  await initializeDateFormatting('tr', null); // 👈 أضفنا التركية

  // إعدادات خرائط جوجل للأندرويد
  if (Platform.isAndroid) {
    AndroidGoogleMapsFlutter.useAndroidViewSurface = true;
  }

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    // توجيه المستخدم حسب حالته
    Widget home;
    if (auth == null) {
      home = const CalmSignInPage();
    } else if (auth.status == UserStatus.pending) {
      home = const PendingPage();
    } else if (auth.role == UserRole.admin) {
      home = const AdminHomePage();
    } else {
      home = const WorkerHomePage();
    }

    return MaterialApp(
      // 👇 2. استخدام هذا بدلاً من title لترجمة اسم التطبيق
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,

      // 👇 3. تفعيل نظام الترجمة
      supportedLocales: const [
        Locale('tr'), // التركية (الافتراضية لأنها الأولى)
        Locale('ar'), // العربية
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate, // المفوض الخاص بتطبيقنا
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      
      // يمكنك تغيير هذا السطر لاحقاً لربطه بإعدادات المستخدم
      //locale: const Locale('tr'), // حالياً: إجبار التطبيق على البدء بالتركية

      home: home,
    );
  }
}