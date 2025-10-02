import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});
  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _bedController = TextEditingController(text: '1500');
  final TextEditingController _eduController = TextEditingController(text: '2000');
  final TextEditingController _healthController = TextEditingController(text: '1000');
  final TextEditingController _foodController = TextEditingController(text: '1500');

  bool loading = false;

  Future<void> _createSemester() async {
    if (!_formKey.currentState!.validate()) return;
    setState(()=>loading=true);

    try {
      final id = _idController.text.trim(); // e.g., 2025-1
      final bed = int.parse(_bedController.text);
      final edu = int.parse(_eduController.text);
      final health = int.parse(_healthController.text);
      final food = int.parse(_foodController.text);
      final total = bed + edu + health + food;

      // deactivate other semesters
      final batch = FirebaseFirestore.instance.batch();
      final activeSnapshot = await FirebaseFirestore.instance.collection('semesters').where('isActive', isEqualTo: true).get();
      for (final d in activeSnapshot.docs) {
        batch.update(d.reference, {'isActive': false});
      }

      final newRef = FirebaseFirestore.instance.collection('semesters').doc(id);
      batch.set(newRef, {
        'isActive': true,
        'costs': {'Bed': bed, 'Education': edu, 'Health': health, 'Food': food},
        'totalCost': total,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Created & activated semester')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(()=>loading=false);
    }
  }

  Future<void> _closeAllSemesters() async {
    final snapshot = await FirebaseFirestore.instance.collection('semesters').where('isActive', isEqualTo: true).get();
    final batch = FirebaseFirestore.instance.batch();
    for (final d in snapshot.docs) batch.update(d.reference, {'isActive': false});
    await batch.commit();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Closed active semesters')));
  }

  Future<void> _logout() async {
    final should = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Confirm Logout'),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), ElevatedButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Logout'))],
    ));
    if (should == true) await AuthService().signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [IconButton(onPressed: _logout, icon: const Icon(Icons.logout))],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Form(key: _formKey, child: Column(children: [
            TextFormField(controller: _idController, decoration: const InputDecoration(labelText: 'Semester ID (e.g. 2025-1)'), validator: (v) => v==null || v.isEmpty?'Enter id':null),
            Row(children: [
              Expanded(child: TextFormField(controller: _bedController, decoration: const InputDecoration(labelText: 'Bed'))),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(controller: _eduController, decoration: const InputDecoration(labelText: 'Education'))),
            ]),
            Row(children: [
              Expanded(child: TextFormField(controller: _healthController, decoration: const InputDecoration(labelText: 'Health'))),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(controller: _foodController, decoration: const InputDecoration(labelText: 'Food'))),
            ]),
            const SizedBox(height: 12),
            loading ? const CircularProgressIndicator() : ElevatedButton(onPressed: _createSemester, child: const Text('Create & Activate Semester')),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _closeAllSemesters, child: const Text('Close Active Semester(s)')),
          ])),
          const SizedBox(height: 20),
          const Text('Existing Semesters', style: TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: StreamBuilder(
            stream: FirebaseFirestore.instance.collection('semesters').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snap) {
              if (!snap.hasData) return const SizedBox();
              final docs = snap.data!.docs;
              return ListView.builder(itemCount: docs.length, itemBuilder: (c,i){
                final d = docs[i];
                final data = d.data();
                return ListTile(
                  title: Text(d.id),
                  subtitle: Text('Active: ${data['isActive'] == true} • Total: ${data['totalCost'] ?? '-'}'),
                );
              });
            },
          ))
        ]),
      ),
    );
  }
}
