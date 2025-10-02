// lib/screens/payment_info_screen.dart

import 'package:flutter/material.dart';

class PaymentInfoScreen extends StatelessWidget {
  final String agreementDocId;

  const PaymentInfoScreen({super.key, required this.agreementDocId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Payment Information')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.credit_card, size: 80, color: Colors.blueAccent),
              const SizedBox(height: 20),
              const Text(
                'Action Required: Total Cost-Sharing Due',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
              ),
              const Text(
                'USD \$4500.00',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.green),
              ),
              const SizedBox(height: 30),

              const Text(
                'Next Steps:',
                style: TextStyle(fontSize: 16, decoration: TextDecoration.underline),
              ),
              const SizedBox(height: 10),
              const Text(
                'This information is for guidance. Your actual payment will be processed via the official University Payment Gateway (not yet integrated).',
                textAlign: TextAlign.center,
              ),
              const Text(
                'Please proceed to the external portal using your Student ID to finalize the payment.',
                textAlign: TextAlign.center,
                style: TextStyle(fontStyle: FontStyle.italic, color: Colors.red),
              ),

              const SizedBox(height: 40),
              Text('Reference Agreement ID: $agreementDocId', style: const TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}