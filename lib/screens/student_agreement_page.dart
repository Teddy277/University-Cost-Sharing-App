import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class StudentAgreementPage extends StatefulWidget {
  const StudentAgreementPage({super.key});

  @override
  State<StudentAgreementPage> createState() => _StudentAgreementPageState();
}

class _StudentAgreementPageState extends State<StudentAgreementPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();

  bool _isSubmitting = false;
  bool _alreadySubmitted = false;
  Map<String, dynamic>? _semesterData;
  Map<String, dynamic>? _userData;
  String? _studentId;
  String? _email;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _fetchActiveSemester();
  }

  Future<void> _fetchUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('user_data')
        .doc(user.uid)
        .get();

    if (userDoc.exists) {
      setState(() {
        _userData = userDoc.data();
        _studentId = _userData?['studentId'];
        _email = _userData?['email'];
      });
      _checkIfAlreadySubmitted();
    }
  }

  Future<void> _fetchActiveSemester() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('semesters')
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      setState(() {
        _semesterData = snapshot.docs.first.data();
      });
    }
  }

  Future<void> _checkIfAlreadySubmitted() async {
    if (_studentId == null) return;

    final snapshot = await FirebaseFirestore.instance
        .collection('cost_agreements')
        .doc(_studentId)
        .get();

    if (snapshot.exists) {
      setState(() {
        _alreadySubmitted = true;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate() ||
        _semesterData == null ||
        _studentId == null) return;

    setState(() => _isSubmitting = true);

    await FirebaseFirestore.instance
        .collection('cost_agreements')
        .doc(_studentId)
        .set({
      'studentId': _studentId,
      'email': _email,
      'fullName': _fullNameController.text,
      'semester': _semesterData?['semesterName'],
      'costs': _semesterData?['costs'],
      'totalCost': _semesterData?['totalCost'],
      'submittedAt': FieldValue.serverTimestamp(),
    });

    setState(() {
      _alreadySubmitted = true;
      _isSubmitting = false;
    });
  }

  Future<void> _downloadPdf() async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text("Student Agreement Form",
                  style: pw.TextStyle(
                      fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 20),
              pw.Text("Full Name: ${_userData?['fullName'] ?? _fullNameController.text}"),
              pw.Text("Student ID: $_studentId"),
              pw.Text("Email: $_email"),
              pw.Text("Semester: ${_semesterData?['semesterName']}"),
              pw.SizedBox(height: 20),
              pw.Text("Costs:", style: pw.TextStyle(fontSize: 18)),
              pw.Table(
                border: pw.TableBorder.all(),
                children: [
                  pw.TableRow(children: [
                    pw.Text("Bed"),
                    pw.Text("${_semesterData?['costs']['bed']}"),
                  ]),
                  pw.TableRow(children: [
                    pw.Text("Education"),
                    pw.Text("${_semesterData?['costs']['education']}"),
                  ]),
                  pw.TableRow(children: [
                    pw.Text("Food"),
                    pw.Text("${_semesterData?['costs']['food']}"),
                  ]),
                  pw.TableRow(children: [
                    pw.Text("Health"),
                    pw.Text("${_semesterData?['costs']['health']}"),
                  ]),
                  pw.TableRow(children: [
                    pw.Text("Total"),
                    pw.Text("${_semesterData?['totalCost']}"),
                  ]),
                ],
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_semesterData == null) {
      return const Scaffold(
        body: Center(child: Text("No active semester. Please contact admin.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Student Agreement"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.of(context)
                    .pushNamedAndRemoveUntil('/login', (route) => false);
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _alreadySubmitted
            ? Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle,
                color: Colors.green, size: 80),
            const SizedBox(height: 20),
            const Text("You have successfully submitted the form!",
                style:
                TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _downloadPdf,
              icon: const Icon(Icons.download),
              label: const Text("Download PDF"),
            ),
          ],
        )
            : Form(
          key: _formKey,
          child: ListView(
            children: [
              Text("Semester: ${_semesterData?['semesterName']}",
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextFormField(
                controller: _fullNameController,
                decoration:
                const InputDecoration(labelText: "Full Name"),
                validator: (value) =>
                value == null || value.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 20),
              const Text("Costs:", style: TextStyle(fontSize: 18)),
              DataTable(columns: const [
                DataColumn(label: Text("Item")),
                DataColumn(label: Text("Amount")),
              ], rows: [
                DataRow(cells: [
                  const DataCell(Text("Bed")),
                  DataCell(Text("${_semesterData?['costs']['bed']}")),
                ]),
                DataRow(cells: [
                  const DataCell(Text("Education")),
                  DataCell(Text("${_semesterData?['costs']['education']}")),
                ]),
                DataRow(cells: [
                  const DataCell(Text("Food")),
                  DataCell(Text("${_semesterData?['costs']['food']}")),
                ]),
                DataRow(cells: [
                  const DataCell(Text("Health")),
                  DataCell(Text("${_semesterData?['costs']['health']}")),
                ]),
                DataRow(cells: [
                  const DataCell(Text("Total")),
                  DataCell(Text("${_semesterData?['totalCost']}")),
                ]),
              ]),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitForm,
                child: _isSubmitting
                    ? const CircularProgressIndicator()
                    : const Text("Submit Agreement"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
