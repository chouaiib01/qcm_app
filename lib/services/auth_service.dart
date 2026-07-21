import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firestore_service.dart';
import '../models/student.dart';

class AuthService {
  static const _webClientId =
      '1036476794439-05a9arkh7f5n9g77erkp0kd0dhj7r38m.apps.googleusercontent.com';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _db = FirestoreService();

  // Get the currently logged-in user (null if guest)
  User? get currentUser => _auth.currentUser;
  bool get isGuest => _auth.currentUser == null;

  // ─── Email / Password ─────────────────────────────

  Future<String?> register(String email, String password) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _db.createStudent(Student(
        id: result.user!.uid,
        email: email,
      ));
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // ─── Google Sign In ───────────────────────────────

  Future<String?> signInWithGoogle() async {
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        clientId: _webClientId,
        scopes: ['email', 'profile'],
      );

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return 'Sign in cancelled';

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final String? accessToken = googleAuth.accessToken;
      final String? idToken = googleAuth.idToken;

      if (accessToken == null || idToken == null) {
        return 'Could not get authentication tokens';
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: accessToken,
        idToken: idToken,
      );

      final UserCredential result =
          await _auth.signInWithCredential(credential);
      final User user = result.user!;

      // Create student doc if first time
      final Student? existing = await _db.getStudent(user.uid);
      if (existing == null) {
        await _db.createStudent(Student(
          id: user.uid,
          email: user.email ?? '',
        ));
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  // ─── Phone Auth Step 1: Send OTP ──────────────────

  Future<void> sendOtp({
    required String phoneNumber,
    required Function(String verificationId) onCodeSent,
    required Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        onError(e.message ?? 'Verification failed');
      },
      codeSent: (String verificationId, int? resendToken) {
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (_) {},
    );
  }

  // ─── Phone Auth Step 2: Verify OTP ────────────────

  Future<String?> verifyOtp({
    required String verificationId,
    required String otp,
  }) async {
    try {
      final PhoneAuthCredential credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      );
      final UserCredential result =
          await _auth.signInWithCredential(credential);
      final User user = result.user!;

      final Student? existing = await _db.getStudent(user.uid);
      if (existing == null) {
        await _db.createStudent(Student(
          id: user.uid,
          email: user.phoneNumber ?? '',
        ));
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // ─── Logout ───────────────────────────────────────

  Future<void> logout() async {
    final GoogleSignIn googleSignIn = GoogleSignIn(clientId: _webClientId);
    await googleSignIn.signOut();
    await _auth.signOut();
  }
}