import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'agreement_form_screen.dart';
import 'authenticate/authenticate.dart';
import 'admin/admin_dashboard.dart';

class Wrapper extends StatelessWidget {
  const Wrapper({super.key});

  Future<Map<String, dynamic>?> _fetchProfile(String uid) async {
    final doc = await FirebaseFirestore.instance.collection('user_data').doc(uid).get();
    return doc.exists ? doc.data() : null;
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<User?>(context);

    if (user == null) return const Authenticate();

    return FutureBuilder<Map<String, dynamic>?>(
      future: _fetchProfile(user.uid),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final profile = snap.data;
        final role = profile?['role'] ?? 'student';
        if (role == 'admin') {
          return const AdminDashboard();
        } else {
          return const AgreementFormScreen();
        }
      },
    );
  }
}
