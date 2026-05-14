import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static User?         get currentUser       => _auth.currentUser;
  static Stream<User?> get authStateChanges   => _auth.authStateChanges();
  static bool          get isLoggedIn         => _auth.currentUser != null;

  // ── Sign Up ────────────────────────────────────────────────────────────────

  /// Creates a new account. Returns null on success, error message on failure.
  static Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email:    email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      return null; // success
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  // ── Sign In ────────────────────────────────────────────────────────────────

  /// Signs in an existing user. Returns null on success, error message on failure.
  static Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email:    email.trim(),
        password: password,
      );
      return null; // success
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Something went wrong. Please try again.';
    }
  }

  // ── Sign Out ───────────────────────────────────────────────────────────────

  static Future<void> signOut() async {
    await _auth.signOut();
  }

  // ── Password Reset ─────────────────────────────────────────────────────────

  static Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null; // success
    } on FirebaseAuthException catch (e) {
      return _message(e.code);
    } catch (_) {
      return 'Could not send reset email. Please try again.';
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
