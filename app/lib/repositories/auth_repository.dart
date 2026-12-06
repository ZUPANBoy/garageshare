import 'package:firebase_auth/firebase_auth.dart';
import '../l10n/lang.dart';

/// Thrown with a Slovenian message that can be shown to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// Emits the uid of the signed-in user, or null.
  Stream<String?> uidChanges();
  String? get currentEmail;
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password);
  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  @override
  Stream<String?> uidChanges() => _auth.authStateChanges().map((u) => u?.uid);

  @override
  String? get currentEmail => _auth.currentUser?.email;

  @override
  Future<void> signIn(String email, String password) =>
      _guard(() => _auth.signInWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> register(String email, String password) =>
      _guard(() => _auth.createUserWithEmailAndPassword(email: email.trim(), password: password));

  @override
  Future<void> signOut() => _auth.signOut();

  Future<void> _guard(Future<Object?> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(authMessage(e.code));
    }
  }
}

/// Maps Firebase Auth error codes to Slovenian messages.
String authMessage(String code) => switch (code) {
  'network-request-failed' => tr('Ni povezave z internetom', 'No internet connection'),
  'invalid-email' => tr('Vnesite veljaven e-naslov', 'Enter a valid email address'),
  'weak-password' => tr('Geslo mora imeti vsaj 8 znakov', 'Password must have at least 8 characters'),
  'email-already-in-use' => tr('Račun s tem e-naslovom že obstaja', 'An account with this email already exists'),
  'invalid-credential' || 'wrong-password' || 'user-not-found' => tr('Napačen e-naslov ali geslo', 'Wrong email or password'),
  'too-many-requests' => tr('Preveč poskusov. Poskusite pozneje.', 'Too many attempts. Try again later.'),
  'user-disabled' => tr('Račun je onemogočen', 'The account is disabled'),
  _ => tr('Prišlo je do napake. Poskusite znova.', 'Something went wrong. Try again.'),
};
