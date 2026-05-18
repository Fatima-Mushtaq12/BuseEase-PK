import 'package:firebase_auth/firebase_auth.dart';
import 'storage_service.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User?         get currentUser       => _auth.currentUser;
  static Stream<User?> get authStateChanges   => _auth.authStateChanges();
  static bool          get isLoggedIn         => _auth.currentUser != null;

  // ── Sign Up ────────────────────────────────────────────────────────────────

  /// Creates a new account. Returns null on success, error message on failure.
  /// Automatically retries once if the first attempt times out.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    for (int attempt = 1; attempt <= 2; attempt++) {
      try {
        final cred = await _auth.createUserWithEmailAndPassword(
          email:    email.trim(),
          password: password,
        ).timeout(const Duration(seconds: 30));
        await cred.user?.updateDisplayName(name.trim());
        // Reload so currentUser immediately reflects the new displayName
        await cred.user?.reload();
        // Also persist name to Firestore as reliable fallback
        await StorageService.saveUserName(name.trim());
        return null; // success
      } on FirebaseAuthException catch (e) {
        return _message(e.code); // real auth error — don't retry
      } catch (_) {
        if (attempt == 2) {
          return 'Connection timed out. Check your internet and try again.';
        }
        // First attempt timed out — wait briefly then retry automatically
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    return 'Connection timed out. Check your internet and try again.';
  }

  // ── Sign In ────────────────────────────────────────────────────────────────

  /// Signs in an existing user. Returns null on success, error message on failure.
  /// Automatically retries once if the first attempt times out (Firebase Auth
  /// is slow on its very first request after a cold start).
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    for (int attempt = 1; attempt <= 2; attempt++) {
      try {
        final cred = await _auth.signInWithEmailAndPassword(
          email:    email.trim(),
          password: password,
        ).timeout(const Duration(seconds: 30));
        // Reload so displayName is immediately available after sign-in
        await cred.user?.reload();
        // Seed the local cache so the drawer/profile show the name instantly
        final name = _auth.currentUser?.displayName;
        if (name != null && name.isNotEmpty) {
          await StorageService.saveUserName(name);
        }
        return null; // success
      } on FirebaseAuthException catch (e) {
        return _message(e.code); // real auth error — don't retry
      } catch (_) {
        if (attempt == 2) {
          return 'Connection timed out. Check your internet and try again.';
        }
        // First attempt timed out — wait briefly then retry automatically
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    return 'Connection timed out. Check your internet and try again.';
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  // ── Password Reset ─────────────────────────────────────────────────────────

  static Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth
          .sendPasswordResetEmail(email: email.trim())
          .timeout(const Duration(seconds: 30));
      return null; // success
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Could not send reset email. Switch to mobile data and try again.';
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  static String _message(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}
