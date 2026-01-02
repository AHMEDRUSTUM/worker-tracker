import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/user_doc.dart';
import 'repository_providers.dart';
import '../../core/constants/app_constants.dart';

final authControllerProvider =
    StateNotifierProvider<AuthController, UserDoc?>((ref) => AuthController(ref));

class AuthController extends StateNotifier<UserDoc?> {
  final Ref ref;
  StreamSubscription<User?>? _sub;

  AuthController(this.ref) : super(null) {
    _sub = FirebaseAuth.instance.authStateChanges().listen((user) async {
      if (user == null) {
        state = null;
        return;
      }

      final usersRepo = ref.read(usersRepoProvider);
      var doc = await usersRepo.getUser(user.uid);

      // 👇 لو ما عنده وثيقة في Firestore، ننشئها تلقائيًا
      if (doc == null) {
        final email = user.email ?? '';
        final isAdmin = AppConstants.adminEmails.contains(email);

        await usersRepo.createPendingUser(
          uid: user.uid,
          email: email,
          firstName: (user.displayName ?? '').split(' ').firstIfEmpty('—'),
          lastName:  (user.displayName ?? '').split(' ').skip(1).join(' '),
          jobTitle:  '—',
        );

        // لو من قائمة الأدمن، نعدّل الدور والحالة فورًا
        if (isAdmin) {
          await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
            'role': 'admin',
            'status': 'approved',
          });
        }
        doc = await usersRepo.getUser(user.uid);
      }

      state = doc;
    });
  }

  Future<void> logout() => FirebaseAuth.instance.signOut();

  Future<void> signIn(String email, String password) async {
    await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> requestJoin({
    required String firstName,
    required String lastName,
    required String email,
    required String jobTitle,
    required String password,
  }) async {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email, password: password,
    );
    final uid = cred.user!.uid;

    final usersRepo = ref.read(usersRepoProvider);
    await usersRepo.createPendingUser(
      uid: uid,
      email: email,
      firstName: firstName,
      lastName: lastName,
      jobTitle: jobTitle,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

// امتداد صغير لمساعدة الاسم الافتراضي
extension on List<String> {
  String firstIfEmpty(String fallback) => isEmpty ? fallback : this[0];
}
