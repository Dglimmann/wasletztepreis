import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // --- Stream: Wird aufgerufen, sobald sich der User ein- oder ausloggt ---
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // --- Registrieren ---
  Future<String?> registerWithEmail(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return null; // null = success
    } on FirebaseAuthException catch (e) {
      return e.message; // Fehlertext zurückgeben
    } catch (e) {
      return "Unbekannter Fehler: $e";
    }
  }

  // --- Login ---
  Future<String?> loginWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return "Unbekannter Fehler: $e";
    }
  }

  // --- Logout ---
  Future<void> logout() async {
    await _auth.signOut();
  }
}
