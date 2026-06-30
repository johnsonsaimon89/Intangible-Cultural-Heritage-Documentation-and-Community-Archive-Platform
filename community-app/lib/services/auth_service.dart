import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AuthService {
  const AuthService(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(email: email, password: password);
    await _updateFcmTokenAfterLogin();
  }

  Future<void> signInWithGoogle() async {
    // google_sign_in v7 API
    await GoogleSignIn.instance.initialize(
      clientId: '593846252366-ga06ilveqvt7i57hpuieru39p9nta278.apps.googleusercontent.com',
    );
    GoogleSignInAccount googleUser;
    try {
      googleUser = await GoogleSignIn.instance.authenticate();
    } catch (e) {
      // User canceled or other error
      return;
    }
    
    // google_sign_in v7: authentication is a synchronous getter (not a Future),
    // and only provides idToken. accessToken is no longer part of it.
    final googleAuth = googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );
    
    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user != null) {
      final doc = await _db.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        await _db.collection('users').doc(user.uid).set({
          'id': user.uid,
          'uid': user.uid,
          'full_name': user.displayName ?? '',
          'username': user.displayName ?? 'Google User',
          'email': user.email ?? '',
          'country_code': '',
          'phone': '',
          'intentions': [],
          'nationality': '',
          'residence': '',
          'resident_in_same_country': true,
          'age_range': '',
          'role': 'user',
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    }
    await _updateFcmTokenAfterLogin();
  }

  Future<void> signInWithApple() async {
    final appleCredential = await SignInWithApple.getAppleIDCredential(
      scopes: [
        AppleIDAuthorizationScopes.email,
        AppleIDAuthorizationScopes.fullName,
      ],
    );

    final oauthCredential = OAuthProvider('apple.com').credential(
      idToken: appleCredential.identityToken,
      accessToken: appleCredential.authorizationCode,
    );

    final userCredential = await _auth.signInWithCredential(oauthCredential);
    final user = userCredential.user;
    
    if (user != null) {
      final doc = await _db.collection('users').doc(user.uid).get();
      if (!doc.exists) {
        // Apple may only provide name on first sign-in
        final givenName = appleCredential.givenName ?? '';
        final familyName = appleCredential.familyName ?? '';
        final fullName = '$givenName $familyName'.trim();
        final finalName = fullName.isNotEmpty ? fullName : 'Apple User';
        
        await _db.collection('users').doc(user.uid).set({
          'id': user.uid,
          'uid': user.uid,
          'full_name': finalName,
          'username': finalName,
          'email': user.email ?? appleCredential.email ?? '',
          'country_code': '',
          'phone': '',
          'intentions': [],
          'nationality': '',
          'residence': '',
          'resident_in_same_country': true,
          'age_range': '',
          'role': 'user',
          'created_at': FieldValue.serverTimestamp(),
        });
      }
    }
    await _updateFcmTokenAfterLogin();
  }

  Future<void> _updateFcmTokenAfterLogin() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await updateFcmToken(token);
    } catch (_) {}
  }

  Future<void> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
    required String countryCode,
    required String phone,
    required List<String> intentions,
    required String nationality,
    required String residence,
    required bool residentInSameCountry,
    required String ageRange,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) return;
    await user.updateDisplayName(username);
    await _db.collection('users').doc(user.uid).set({
      'id': user.uid,
      'uid': user.uid,
      'full_name': fullName,
      'username': username,
      'email': email,
      'country_code': countryCode,
      'phone': phone,
      'intentions': intentions,
      'nationality': nationality,
      'residence': residence,
      'resident_in_same_country': residentInSameCountry,
      'age_range': ageRange,
      'role': 'user',
      'created_at': FieldValue.serverTimestamp(),
    });
    await _updateFcmTokenAfterLogin();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<String> fetchRole(String userId) async {
    final snapshot = await _db.collection('users').doc(userId).get();
    return snapshot.data()?['role'] as String? ?? 'user';
  }

  Future<void> updateFcmToken(String token) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).set(
        {'fcm_token': token},
        SetOptions(merge: true),
      );
    }
  }
}
