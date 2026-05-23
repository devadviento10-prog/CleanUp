import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentService {
  PaymentService._();
  static final PaymentService instance = PaymentService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String initialStatusForMethod(String paymentMethod) {
    final method = paymentMethod.toLowerCase();
    if (method == 'cash') return 'pay_on_service';
    return 'pending';
  }

  Future<void> createPayment({
    required String bookingId,
    required String customerId,
    required String cleanerId,
    required double amount,
    required String paymentMethod,
    String? referenceNumber,
    String? screenshotUrl,
    String? serviceType,
    String? bookingDate,
    String? bookingTime,
    String? customerName,
  }) async {
    final platformFee = amount * 0.20;
    final cleanerEarnings = amount - platformFee;
    final paymentStatus = initialStatusForMethod(paymentMethod);

    final paymentData = {
      'bookingId': bookingId,
      'customerId': customerId,
      'cleanerId': cleanerId,
      'amount': amount,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'referenceNumber': referenceNumber ?? '',
      'screenshotUrl': screenshotUrl ?? '',
      'serviceType': serviceType ?? '',
      'bookingDate': bookingDate ?? '',
      'bookingTime': bookingTime ?? '',
      'customerName': customerName ?? '',
      'platformFee': platformFee,
      'cleanerEarnings': cleanerEarnings,
      'createdAt': FieldValue.serverTimestamp(),
      'paidAt': null,
    };

    await _firestore.collection('payments').doc(bookingId).set(paymentData);

    await _firestore.collection('bookings').doc(bookingId).update({
      'price': amount,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'platformFee': platformFee,
      'cleanerEarnings': cleanerEarnings,
      'paymentCreatedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markPaymentPaid(String bookingId) async {
    final paidData = {
      'paymentStatus': 'paid',
      'paidAt': FieldValue.serverTimestamp(),
    };

    await _firestore.collection('payments').doc(bookingId).set(
      paidData,
      SetOptions(merge: true),
    );

    await _firestore.collection('bookings').doc(bookingId).update({
      ...paidData,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> rejectPayment(String bookingId) async {
    await _firestore.collection('payments').doc(bookingId).set({
      'paymentStatus': 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore.collection('bookings').doc(bookingId).update({
      'paymentStatus': 'rejected',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamPayment(String bookingId) {
    return _firestore.collection('payments').doc(bookingId).snapshots();
  }
}
