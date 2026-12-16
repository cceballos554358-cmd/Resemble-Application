import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Exposes the current Firebase user as a Riverpod stream.
/// The stream updates automatically when the user signs in/out, and
/// Firebase keeps the session persisted across app restarts on mobile.
final firebaseUserProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});
