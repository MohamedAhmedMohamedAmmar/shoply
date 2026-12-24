import 'package:firebase_auth/firebase_auth.dart';

class AuthRepository {
  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in before updating your profile.');
    await user.updateDisplayName(displayName.trim());
    await user.reload();
    await user.getIdToken(true);
  }

  static String normalizeLogin(String input) {
    final value = input.trim();
    return value.contains('@') ? value : '$value@shoply.com';
  }

  Future<UserCredential> signIn(String usernameOrEmail, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: AuthRepository.normalizeLogin(usernameOrEmail),
      password: password,
    );
    await credential.user?.getIdTokenResult(true);
    return credential;
  }

  Future<UserCredential> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(displayName.trim());
    await credential.user?.reload();
    await credential.user?.getIdToken(true);
    // credential.user?.sendEmailVerification();
    return credential;
  }

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: AuthRepository.normalizeLogin(email));

  Future<bool> isAdmin({bool forceRefresh = false}) async {
    final user = _auth.currentUser;
    if (user == null) return false;
    final token = await user.getIdTokenResult(forceRefresh);
    return token.claims?['admin'] == true;
  }

  Future<void> signOut() => _auth.signOut();
}
