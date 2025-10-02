// lib/screens/student/agreement_form_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../services/auth_service.dart';

class AgreementFormScreen extends StatefulWidget {
  const AgreementFormScreen({super.key});
  @override
  State<AgreementFormScreen> createState() => _AgreementFormScreenState();
}

class _AgreementFormScreenState extends State<AgreementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _departmentController = TextEditingController();
  final _sectionController = TextEditingController();
  String? _gender;

  bool loading = true;
  bool submittedForActive = false;
  Map<String, dynamic>? userProfile;
  Map<String, dynamic>? agreementDoc;
  Map<String, dynamic>? activeSemester;

  @override
  void initState() {
    super.initState();
    _initialLoad();
  }

  Future<void> _initialLoad() async {
    final user = FirebaseAuth.instance.currentUser!;
    final uid = user.uid;

    // 1) load user profile
    final profileSnap = await FirebaseFirestore.instance.collection('user_data').doc(uid).get();
    if (!profileSnap.exists) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Missing user profile. Contact admin.')));
      setState(() => loading = false);
      return;
    }
    userProfile = profileSnap.data();

    // 2) get active semester (the one with isActive == true). If none, students can't submit.
    final semSnap = await FirebaseFirestore.instance.collection('semesters')
        .where('isActive', isEqualTo: true).limit(1).get();

    if (semSnap.docs.isEmpty) {
      activeSemester = null;
    } else {
      activeSemester = semSnap.docs.first.data();
      activeSemester!['id'] = semSnap.docs.first.id; // ensure id available
    }

    // 3) check if cost_agreements/{uid}_{semesterId} exists
    if (activeSemester != null) {
      final key = '${uid}_${activeSemester!['id']}';
      final doc = await FirebaseFirestore.instance.collection('cost_agreements').doc(key).get();
      if (doc.exists) {
        agreementDoc = doc.data();
        submittedForActive = true;
      }
    }

    // If fullName exists in profile, prefill fullName field
    if ((userProfile?['fullName'] ?? '').isNotEmpty) {
      _fullNameController.text = userProfile!['fullName'];
    }

    setState(() => loading = false);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (activeSemester == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No active semester.')));
      return;
    }

    setState(() => loading = true);
    final user = FirebaseAuth.instance.currentUser!;
    final uid = user.uid;
    final semesterId = activeSemester!['id'];
    final docId = '${uid}_$semesterId';

    // build data
    final data = {
      'studentId': userProfile!['studentId'],
      'email': userProfile!['email'],
      'fullName': _fullNameController.text.trim(),
      'department': _departmentController.text.trim(),
      'section': _sectionController.text.trim(),
      'gender': _gender,
      'semesterId': semesterId,
      'paymentStatus': 'PENDING',
      'agreementDate': FieldValue.serverTimestamp(),
      'costs': activeSemester!['costs'],
      'total': activeSemester!['totalCost'],
    };

    try {
      // write agreement doc for this semester id
      await FirebaseFirestore.instance.collection('cost_agreements').doc(docId).set(data);

      // update user_data fullName if missing (so registration -> profile consistent)
      await FirebaseFirestore.instance.collection('user_data').doc(uid).set({
        'fullName': _fullNameController.text.trim()
      }, SetOptions(merge: true));

      agreementDoc = data;
      submittedForActive = true;
      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error submitting: $e')));
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> _downloadPdfFromAgreement(Map<String, dynamic> data) async {
    final pdf = pw.Document();
    final costs = (data['costs'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    final total = data['total'] ?? '---';

    pdf.addPage(pw.Page(
      margin: const pw.EdgeInsets.all(20),
      build: (pw.Context ctx) {
        return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('University Cost Sharing Agreement', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.Text('Full Name: ${data['fullName'] ?? ''}'),
          pw.Text('Student ID: ${data['studentId'] ?? ''}'),
          pw.Text('Email: ${data['email'] ?? ''}'),
          pw.Text('Department: ${data['department'] ?? ''}'),
          pw.Text('Section: ${data['section'] ?? ''}'),
          pw.Text('Gender: ${data['gender'] ?? ''}'),
          pw.SizedBox(height: 16),
          pw.Text('Cost Breakdown:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.Table.fromTextArray(
            headers: ['Item', 'Amount (Birr)'],
            data: costs.entries.map((e) => [e.key, e.value.toString()]).toList(),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Total: $total Birr', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 16),
          pw.Text('Agreement date: ${DateTime.now()}'),
        ]);
      },
    ));

    final bytes = await pdf.save();
    await Printing.layoutPdf(onLayout: (format) => bytes);
  }

  Future<void> _confirmLogout() async {
    final should = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Logout')),
        ],
      ),
    );
    if (should == true) {
      await AuthService().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final costsMap = (activeSemester?['costs'] as Map?)?.cast<String, int>() ??
        <String, int>{'Bed':1500, 'Education':2000, 'Health':1000, 'Food':1500};
    final total = activeSemester?['totalCost'] ?? 6000;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Agreement'),
        actions: [IconButton(onPressed: _confirmLogout, icon: const Icon(Icons.logout))],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: submittedForActive
            ? SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('✅ You have submitted for the active semester', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Full Name: ${agreementDoc?['fullName'] ?? userProfile?['fullName'] ?? ''}'),
                Text('Student ID: ${agreementDoc?['studentId'] ?? userProfile?['studentId'] ?? ''}'),
                Text('Email: ${agreementDoc?['email'] ?? userProfile?['email'] ?? ''}'),
                Text('Department: ${agreementDoc?['department'] ?? ''}'),
                Text('Section: ${agreementDoc?['section'] ?? ''}'),
                Text('Gender: ${agreementDoc?['gender'] ?? ''}'),
                Text('Semester: ${agreementDoc?['semesterId'] ?? activeSemester?['id'] ?? ''}'),
              ]),
            )),
            const SizedBox(height: 12),
            const Text('Cost Breakdown', style: TextStyle(fontWeight: FontWeight.bold)),
            Table(border: TableBorder.all(), children: [
              for(final e in costsMap.entries) TableRow(children: [
                Padding(padding: const EdgeInsets.all(8), child: Text(e.key)),
                Padding(padding: const EdgeInsets.all(8), child: Text('${e.value} Birr')),
              ]),
              TableRow(children: [
                const Padding(padding: EdgeInsets.all(8), child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold))),
                Padding(padding: const EdgeInsets.all(8), child: Text('$total Birr', style: const TextStyle(fontWeight: FontWeight.bold))),
              ])
            ]),
            const SizedBox(height: 12),
            ElevatedButton.icon(onPressed: () => _downloadPdfFromAgreement(agreementDoc ?? {}), icon: const Icon(Icons.download), label: const Text('Download PDF')),
          ]),
        )
            : activeSemester == null
            ? const Center(child: Text('No active semester. Please contact admin.'))
            : Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Card(child: ListTile(
                title: Text('Student ID: ${userProfile?['studentId'] ?? ''}'),
                subtitle: Text('Email: ${userProfile?['email'] ?? ''}'),
              )),
              const SizedBox(height: 12),
              TextFormField(controller: _fullNameController, decoration: const InputDecoration(labelText: 'Full Name'), validator: (v) => v == null || v.isEmpty ? 'Enter full name' : null),
              const SizedBox(height: 8),
              TextFormField(controller: _departmentController, decoration: const InputDecoration(labelText: 'Department'), validator: (v) => v == null || v.isEmpty ? 'Enter department' : null),
              const SizedBox(height: 8),
              TextFormField(controller: _sectionController, decoration: const InputDecoration(labelText: 'Section'), validator: (v) => v == null || v.isEmpty ? 'Enter section' : null),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(value: _gender, items: ['Male','Female'].map((g)=>DropdownMenuItem(value:g,child:Text(g))).toList(), onChanged: (v)=>setState(()=>_gender=v), decoration: const InputDecoration(labelText: 'Gender'), validator: (v) => v==null?'Select gender':null),
              const SizedBox(height: 12),
              const Text('Cost Breakdown', style: TextStyle(fontWeight: FontWeight.bold)),
              Table(border: TableBorder.all(), children: [
                for(final e in costsMap.entries) TableRow(children: [
                  Padding(padding: const EdgeInsets.all(8), child: Text(e.key)),
                  Padding(padding: const EdgeInsets.all(8), child: Text('${e.value} Birr')),
                ]),
                TableRow(children: [
                  const Padding(padding: EdgeInsets.all(8), child: Text('Total', style: TextStyle(fontWeight: FontWeight.bold))),
                  Padding(padding: const EdgeInsets.all(8), child: Text('$total Birr', style: const TextStyle(fontWeight: FontWeight.bold))),
                ])
              ]),
              const SizedBox(height: 12),
              loading ? const CircularProgressIndicator() : ElevatedButton(onPressed: _submit, child: const Text('Agree & Submit')),
            ]),
          ),
        ),
      ),
    );
  }
}
