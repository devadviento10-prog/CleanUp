import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<void> _ensureUserDocument({
    required User user,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final snapshot = await userRef.get();
    final data = snapshot.data() ?? <String, dynamic>{};
    final existingRoles = (data['roles'] as List?)?.map((e) => e.toString()).toList();
    final fallbackRole = (data['role'] ?? 'customer').toString();
    final roles = existingRoles != null && existingRoles.isNotEmpty ? existingRoles : <String>[fallbackRole];

    await userRef.set({
      'uid': user.uid,
      'email': data['email'] ?? user.email ?? '',
      'firstName': (data['firstName'] ?? '').toString().isNotEmpty
          ? data['firstName']
          : (firstName ?? user.displayName ?? ''),
      'lastName': data['lastName'] ?? (lastName ?? ''),
      'phone': data['phone'] ?? (phone ?? ''),
      'photoUrl': data['photoUrl'] ?? user.photoURL ?? '',
      'roles': roles,
      'activeRole': data['activeRole'] ?? fallbackRole,
      'availabilityStatus': data['availabilityStatus'] ?? 'offline',
      'adminApprovalStatus': data['adminApprovalStatus'] ?? (fallbackRole == 'cleaner' ? 'pending' : 'approved'),
      'serviceArea': data['serviceArea'] ?? '',
      'experience': data['experience'] ?? '',
      'cleaningRate': data['cleaningRate'] ?? '',
      'workDays': data['workDays'] ?? const <String, bool>{},
      'startTime': data['startTime'] ?? '',
      'endTime': data['endTime'] ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
      if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user != null) {
      await _ensureUserDocument(user: user);
    }
    return credential;
  }

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String role,
    String? firstName,
    String? lastName,
    String? phone,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': user.email ?? '',
        'firstName': firstName ?? '',
        'lastName': lastName ?? '',
        'phone': phone ?? '',
        'photoUrl': user.photoURL ?? '',
        'roles': [role],
        'activeRole': role,
        'availabilityStatus': 'offline',
        'adminApprovalStatus': role == 'cleaner' ? 'pending' : 'approved',
        'serviceArea': '',
        'experience': '',
        'cleaningRate': '',
        'workDays': const <String, bool>{},
        'startTime': '',
        'endTime': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    return credential;
  }

  Future<UserCredential?> signInWithGoogle() async {
    await _googleSignIn.signOut();
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user != null) {
      final userRef = _firestore.collection('users').doc(user.uid);
      final snapshot = await userRef.get();
      if (!snapshot.exists) {
        await userRef.set({
          'uid': user.uid,
          'email': user.email ?? '',
          'firstName': user.displayName ?? '',
          'lastName': '',
          'phone': '',
          'photoUrl': user.photoURL ?? '',
          'roles': ['customer'],
          'activeRole': 'customer',
          'availabilityStatus': 'offline',
          'adminApprovalStatus': 'approved',
          'serviceArea': '',
          'experience': '',
          'cleaningRate': '',
          'workDays': const <String, bool>{},
          'startTime': '',
          'endTime': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        await _ensureUserDocument(user: user);
      }
    }
    return userCredential;
  }

  Future<String> getUserRole(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return 'customer';
      final data = doc.data();
      if (data == null) return 'customer';
      return (data['activeRole'] as String?) ?? (data['role'] as String?) ?? 'customer';
    } catch (_) {
      return 'customer';
    }
  }

  Future<List<String>> getUserRoles(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return ['customer'];
      final rolesRaw = data['roles'];
      if (rolesRaw is List) {
        return rolesRaw.map((e) => e.toString()).toList();
      }
      return [(data['role'] as String?) ?? 'customer'];
    } catch (_) {
      return ['customer'];
    }
  }

  Future<void> switchActiveRole(String role) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user is signed in.');
    }
    await _firestore.collection('users').doc(user.uid).set({
      'activeRole': role,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> getAdminApprovalStatus(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return 'approved';
      return (data['adminApprovalStatus'] as String?) ?? 'approved';
    } catch (_) {
      return 'approved';
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
  }
}
