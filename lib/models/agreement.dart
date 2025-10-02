// lib/models/agreement.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class CostAgreement {
  final String docId;
  final String studentId;
  final String studentName;
  final String department;
  final bool costBedAgreed;
  final bool costFoodAgreed;
  final bool costOtherAgreed;
  final Timestamp agreementDate;
  final String paymentStatus;

  CostAgreement({
    required this.docId,
    required this.studentId,
    required this.studentName,
    required this.department,
    required this.costBedAgreed,
    required this.costFoodAgreed,
    required this.costOtherAgreed,
    required this.agreementDate,
    required this.paymentStatus,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'department': department,
      'costBedAgreed': costBedAgreed,
      'costFoodAgreed': costFoodAgreed,
      'costOtherAgreed': costOtherAgreed,
      'agreementDate': agreementDate,
      'paymentStatus': paymentStatus,
    };
  }

  factory CostAgreement.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return CostAgreement(
      docId: doc.id,
      studentId: data['studentId'] ?? 'N/A',
      studentName: data['studentName'] ?? 'N/A',
      department: data['department'] ?? 'N/A',
      costBedAgreed: data['costBedAgreed'] ?? false,
      costFoodAgreed: data['costFoodAgreed'] ?? false,
      costOtherAgreed: data['costOtherAgreed'] ?? false,
      agreementDate: data['agreementDate'] ?? Timestamp.now(),
      paymentStatus: data['paymentStatus'] ?? 'PENDING',
    );
  }
}