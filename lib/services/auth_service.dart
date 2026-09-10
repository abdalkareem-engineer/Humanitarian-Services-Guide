import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;

/// Handles all authentication logic (email/password + Google) and keeps
/// the corresponding user document in Firestore in sync.
///
/// Keeping this logic outside the UI (screens/) means the screens only
/// call these methods and never talk to Firebase directly.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // On iOS, the native Google Sign-In SDK normally reads its client ID
  // from a GoogleService-Info.plist bundled into the app. This project
  // doesn't have that file checked in yet, so the iOS client ID is
  // passed explicitly here instead (copied from firebase_options.dart's
  // `ios` FirebaseOptions block — `iosClientId`). Android doesn't need
  // this: it resolves its client config through the Android build
  // process instead. If GoogleService-Info.plist is added to
  // ios/Runner/ later, this explicit clientId can be removed safely.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
        ? '464932901487-v371cbm8kb0tckv0ogb4el4lp9baumr8.apps.googleusercontent.com'
        : null,
  );

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Signs an existing user in with email and password.
  Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return credential.user;
  }

  /// Creates a new account with email and password, then creates the
  /// matching document in the `users` collection.
  Future<User?> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      await user.updateDisplayName(fullName);
      await _createUserDocument(
        uid: user.uid,
        fullName: fullName,
        email: email.trim(),
      );
    }
    return user;
  }

  /// Signs the user in with their Google account. If it is their first
  /// time, a matching `users` document is created automatically.
  ///
  /// Returns null if the user cancels — consistently across platforms.
  /// On mobile, GoogleSignIn.signIn() itself returns null for a
  /// cancellation. On web, closing the popup instead *throws* (the
  /// underlying Google Identity Services JS library reports it as a
  /// `popup_closed` error rather than a clean cancellation), so we
  /// catch that specific case here and treat it the same way, instead
  /// of letting it surface as a generic "something went wrong" error
  /// for what is really just the user changing their mind.
  Future<User?> signInWithGoogle() async {
    GoogleSignInAccount? googleUser;
    try {
      googleUser = await _googleSignIn.signIn();
    } catch (e) {
      final message = e.toString().toLowerCase();
      if (message.contains('popup_closed') || message.contains('canceled') || message.contains('cancelled')) {
        return null;
      }
      rethrow;
    }

    if (googleUser == null) {
      // User cancelled the Google sign-in flow (mobile path).
      return null;
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;

    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        await _createUserDocument(
          uid: user.uid,
          fullName: user.displayName ?? '',
          email: user.email ?? '',
        );
      }
    }
    return user;
  }

  Future<void> _createUserDocument({
    required String uid,
    required String fullName,
    required String email,
  }) async {
    await _firestore.collection('users').doc(uid).set({
      'fullName': fullName,
      'email': email,
      'role': 'user',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  /// Reads the signed-in user's own `role` field to decide whether to
  /// show admin-only UI (e.g. Approve/Reject/Remove on service cards).
  /// A one-time read is enough here — `role` isn't expected to change
  /// mid-session, and this keeps things simpler than a live stream.
  /// The real enforcement always happens server-side via Firestore
  /// Security Rules regardless of what this returns.
  Future<bool> isCurrentUserAdmin() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    return doc.data()?['role'] == 'admin';
  }
}