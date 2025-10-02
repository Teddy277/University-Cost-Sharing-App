// lib/screens/login_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _auth = AuthService();
  final _formKey = GlobalKey<FormState>();

  String email = '';
  String password = '';
  String studentId = '';

  bool isRegistering = false;
  bool isLoading = false;

  void _submitAuthForm() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      setState(() { isLoading = true; });

      try {
        if (isRegistering) {
          await _auth.registerStudent(email, password, studentId);
        } else {
          await _auth.signInWithEmailAndPassword(email, password);
        }
      } on FirebaseAuthException catch (e) {
        String message = 'Authentication failed.';

        if (e.code == 'invalid-student-id') {
          message = '🚫 Invalid or claimed Student ID.';
        } else if (e.code == 'user-not-found' || e.code == 'wrong-password') {
          message = 'Invalid email or password.';
        } else if (e.code == 'email-already-in-use') {
          message = 'This email is already registered.';
        } else {
          message = e.message ?? 'An unknown error occurred.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      } finally {
        setState(() { isLoading = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isRegistering ? 'Student Registration' : 'University Login'),
        backgroundColor: Colors.blueAccent,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                TextFormField(
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'University Email', border: OutlineInputBorder(), prefixIcon: Icon(Icons.email)),
                  validator: (val) => val!.isEmpty || !val.contains('@') ? 'Enter a valid email' : null,
                  onSaved: (val) => email = val!.trim(),
                ),
                const SizedBox(height: 15),
                TextFormField(
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password', border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
                  validator: (val) => val!.length < 6 ? 'Password must be at least 6 characters' : null,
                  onSaved: (val) => password = val!,
                ),
                const SizedBox(height: 15),

                if (isRegistering)
                  TextFormField(
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(labelText: 'University Student ID', border: OutlineInputBorder(), prefixIcon: Icon(Icons.account_box)),
                    validator: (val) => val!.length < 5 ? 'Enter your valid Student ID' : null,
                    onSaved: (val) => studentId = val!.toUpperCase().trim(),
                  ),
                if (isRegistering) const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _submitAuthForm,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                    ),
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(isRegistering ? 'REGISTER ACCOUNT' : 'SIGN IN', style: const TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 15),

                TextButton(
                  onPressed: () {
                    if (!isLoading) {
                      setState(() {
                        isRegistering = !isRegistering;
                        _formKey.currentState?.reset();
                      });
                    }
                  },
                  child: Text(
                    isRegistering
                        ? 'Already have an account? Sign In'
                        : 'New student? Register Now',
                    style: const TextStyle(color: Colors.blueGrey),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}