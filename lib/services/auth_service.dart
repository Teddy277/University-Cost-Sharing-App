// Fixed registration (token refresh) + sign in/out
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get user => _auth.authStateChanges();

  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } on FirebaseAuthException {
      rethrow;
    }
  }

  // registerStudent ensures studentId exists in roster and claims it
  Future<User?> registerStudent(String email, String password, String studentId) async {
    // Read roster doc
    final doc = await _firestore.collection('valid_student_ids').doc(studentId).get();
    if (!doc.exists || (doc.data() as Map<String, dynamic>)['claimed'] != false) {
      throw FirebaseAuthException(code: 'invalid-student-id', message: 'Invalid or already claimed Student ID.');
    }

    // Create user
    final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final user = result.user;
    if (user == null) return null;

    // Force token refresh (critical)
    await user.getIdTokenResult(true);

    // Claim roster and create user_data
    await _firestore.collection('valid_student_ids').doc(studentId).set({
      'claimed': true,
      'userId': user.uid,
    }, SetOptions(merge: true));

    // Create user_data doc with minimal fields
    await _firestore.collection('user_data').doc(user.uid).set({
      'studentId': studentId,
      'email': email,
      // 'role': 'student' // optional
    }, SetOptions(merge: true));

    return user;
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
