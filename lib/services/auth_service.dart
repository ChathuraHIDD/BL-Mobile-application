import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../config.dart';
import '../models/user_profile.dart';
import 'auth_errors.dart';
import 'history_service.dart';

/// Sign up / sign in with email + password or phone number + password.
///
/// Phone accounts: the number is verified once by SMS code at sign-up, then a
/// password credential (on an internal address derived from the number) is linked
/// to the same Firebase user. Afterwards the user signs in with phone + password,
/// and can reset the password by verifying the phone again.
class AuthService extends ChangeNotifier {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? db})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance {
    _sub = _auth.userChanges().listen((u) {
      _user = u;
      _watchProfile(u);
      notifyListeners();
    });
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  late final StreamSubscription<User?> _sub;
  StreamSubscription? _profileSub;

  User? _user;
  User? get user => _user;
  UserProfile? profile;
  bool get initialised => _initialised;
  bool _initialised = false;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  void _watchProfile(User? u) {
    _profileSub?.cancel();
    profile = null;
    if (u == null) {
      _initialised = true;
      return;
    }
    _profileSub = _doc(u.uid).snapshots().listen((d) {
      profile = d.exists
          ? UserProfile.fromDoc(d)
          : UserProfile(uid: u.uid, displayName: u.displayName ?? '', email: visibleEmail(u));
      _initialised = true;
      notifyListeners();
    }, onError: (_) {});
  }

  // ---------- phone helpers ----------

  /// "+94", "077 123 4567" -> "+94771234567"
  static String normalizePhone(String countryCode, String number) {
    var cc = countryCode.trim().replaceAll(RegExp(r'[^0-9+]'), '');
    if (!cc.startsWith('+')) cc = '+$cc';
    var n = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (n.startsWith('0')) n = n.substring(1);
    return '$cc$n';
  }

  static bool isValidE164(String phone) => RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone);

  static String phoneToEmail(String e164) =>
      'p${e164.replaceAll('+', '')}@${AppConfig.phoneEmailDomain}';

  /// The user's real email, or null for phone accounts.
  static String? visibleEmail(User u) {
    final e = u.email;
    if (e == null || e.endsWith('@${AppConfig.phoneEmailDomain}')) return null;
    return e;
  }

  bool get isPhoneAccount =>
      _user?.email?.endsWith('@${AppConfig.phoneEmailDomain}') ?? false;

  // ---------- sign in ----------

  Future<void> signInWithEmail(String email, String password) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  Future<void> signInWithPhone(String e164, String password) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: phoneToEmail(e164), password: password));

  // ---------- sign up ----------

  Future<void> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
            email: email.trim(), password: password);
        final u = cred.user!;
        await u.updateDisplayName(name.trim());
        await _doc(u.uid).set({
          'displayName': name.trim(),
          'email': email.trim(),
          'phone': null,
          'createdAt': FieldValue.serverTimestamp(),
        });
        unawaited(u.sendEmailVerification().catchError((_) {}));
      });

  /// Sends an SMS code. [onAutoVerified] fires on Android when the code is read
  /// automatically, so the user doesn't need to type it.
  Future<void> sendPhoneCode({
    required String e164,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(PhoneAuthCredential credential) onAutoVerified,
    required void Function(String message) onError,
    int? resendToken,
  }) =>
      _auth.verifyPhoneNumber(
        phoneNumber: e164,
        forceResendingToken: resendToken,
        timeout: const Duration(seconds: 60),
        verificationCompleted: onAutoVerified,
        verificationFailed: (e) => onError(authErrorMessage(e)),
        codeSent: onCodeSent,
        codeAutoRetrievalTimeout: (_) {},
      );

  static PhoneAuthCredential credentialFromCode(String verificationId, String code) =>
      PhoneAuthProvider.credential(verificationId: verificationId, smsCode: code.trim());

  Future<void> completePhoneSignUp({
    required String name,
    required String e164,
    required String password,
    required PhoneAuthCredential credential,
  }) =>
      _guard(() async {
        final cred = await _auth.signInWithCredential(credential);
        final u = cred.user!;
        if (u.providerData.any((p) => p.providerId == 'password')) {
          await _auth.signOut();
          throw const AuthFailure(
              'An account already exists for this phone number. Please sign in instead.');
        }
        await u.linkWithCredential(
            EmailAuthProvider.credential(email: phoneToEmail(e164), password: password));
        await u.updateDisplayName(name.trim());
        await _doc(u.uid).set({
          'displayName': name.trim(),
          'email': null,
          'phone': e164,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

  // ---------- password reset ----------

  Future<void> sendPasswordResetEmail(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  /// After verifying the phone by SMS, sets a new password and leaves the user signed in.
  Future<void> resetPasswordWithPhone({
    required PhoneAuthCredential credential,
    required String newPassword,
  }) =>
      _guard(() async {
        final cred = await _auth.signInWithCredential(credential);
        final u = cred.user!;
        if (!u.providerData.any((p) => p.providerId == 'password')) {
          await u.delete(); // a brand-new, empty account was just created; remove it
          throw const AuthFailure('No account found for this phone number. Please sign up.');
        }
        await u.updatePassword(newPassword);
      });

  // ---------- profile ----------

  Future<void> updateName(String name) => _guard(() async {
        final u = _requireUser();
        await u.updateDisplayName(name.trim());
        await _doc(u.uid).set({'displayName': name.trim()}, SetOptions(merge: true));
      });

  Future<void> changePassword(String current, String next) => _guard(() async {
        final u = _requireUser();
        await u.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: u.email!, password: current));
        await u.updatePassword(next);
      });

  Future<void> sendVerificationEmail() => _guard(() => _requireUser().sendEmailVerification());

  /// Permanently deletes the account and all of its data (required by App Store / Play).
  Future<void> deleteAccount(String password) => _guard(() async {
        final u = _requireUser();
        await u.reauthenticateWithCredential(
            EmailAuthProvider.credential(email: u.email!, password: password));
        await HistoryService(_db).clearAll(u.uid);
        await _doc(u.uid).delete();
        await u.delete();
      });

  Future<void> signOut() => _auth.signOut();

  // ---------- internals ----------

  User _requireUser() {
    final u = _auth.currentUser;
    if (u == null) throw const AuthFailure('Please sign in again.');
    return u;
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(authErrorMessage(e));
    }
  }

  @override
  void dispose() {
    _sub.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
