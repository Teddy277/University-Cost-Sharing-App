// lib/screens/admin/admin_dashboard.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _bedController = TextEditingController(text: "1500");
  final _educationController = TextEditingController(text: "2000");
  final _healthController = TextEditingController(text: "1000");
  final _foodController = TextEditingController(text: "1500");

  Future<void> _createSemester() async {
    if (!_formKey.currentState!.validate()) return;

    final total = int.parse(_bedController.text) +
        int.parse(_educationController.text) +
        int.parse(_healthController.text) +
        int.parse(_foodController.text);

    // set all existing semesters inactive
    final snap = await FirebaseFirestore.instance.collection('semesters').get();
    for (final doc in snap.docs) {
      await doc.reference.update({"isActive": false});
    }

    // create new active semester
    await FirebaseFirestore.instance.collection('semesters').add({
      "name": _nameController.text,
      "isActive": true,
      "costs": {
        "Bed": int.parse(_bedController.text),
        "Education": int.parse(_educationController.text),
        "Health": int.parse(_healthController.text),
        "Food": int.parse(_foodController.text),
      },
      "totalCost": total,
      "createdAt": FieldValue.serverTimestamp(),
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("New semester created and activated ✅")),
    );

    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Admin Dashboard")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Text("Create New Semester", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: "Semester Name"),
                  validator: (v) => v!.isEmpty ? "Enter name" : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bedController,
                  decoration: const InputDecoration(labelText: "Bed Cost"),
                  keyboardType: TextInputType.number,
                ),
                TextFormField(
                  controller: _educationController,
                  decoration: const InputDecoration(labelText: "Education Cost"),
                  keyboardType: TextInputType.number,
                ),
                TextFormField(
                  controller: _healthController,
                  decoration: const InputDecoration(labelText: "Health Cost"),
                  keyboardType: TextInputType.number,
                ),
                TextFormField(
                  controller: _foodController,
                  decoration: const InputDecoration(labelText: "Food Cost"),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _createSemester,
                  child: const Text("Create & Activate Semester"),
                ),
                const SizedBox(height: 24),
                const Divider(),
                const Text("Existing Semesters", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('semesters').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData) return const CircularProgressIndicator();
                    final docs = snap.data!.docs;
                    return Column(
                      children: docs.map((d) {
                        final data = d.data() as Map<String, dynamic>;
                        return ListTile(
                          title: Text(data['name']),
                          subtitle: Text("Total: ${data['totalCost']} birr"),
                          trailing: data['isActive'] == true
                              ? const Icon(Icons.check_circle, color: Colors.green)
                              : const Icon(Icons.remove_circle, color: Colors.grey),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
