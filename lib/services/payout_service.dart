import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PayoutService {
  PayoutService._();
  static final PayoutService instance = PayoutService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  double _estimateAmount(String serviceType) {
    final key = serviceType.toLowerCase();
    if (key.contains('deep')) return 1200;
    if (key.contains('office')) return 1500;
    if (key.contains('move')) return 1800;
    return 800;
  }

  Future<void> createPayoutForBooking({
    required String bookingId,
    required String cleanerId,
    required String cleanerName,
    required String serviceType,
  }) async {
    if (cleanerId.isEmpty) return;
    final existing = await _firestore.collection('payouts').where('bookingId', isEqualTo: bookingId).limit(1).get();
    if (existing.docs.isNotEmpty) return;
    final amount = _estimateAmount(serviceType);
    await _firestore.collection('payouts').add({
      'bookingId': bookingId,
      'cleanerId': cleanerId,
      'cleanerName': cleanerName,
      'serviceType': serviceType,
      'amount': amount,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Map<String, dynamic>>> streamMyPayouts() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _firestore.collection('payouts').where('cleanerId', isEqualTo: user.uid).snapshots().map((snapshot) {
      final list = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      list.sort((a, b) {
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];
        if (aTime is Timestamp && bTime is Timestamp) return bTime.compareTo(aTime);
        return 0;
      });
      return list;
    });
  }

  Stream<Map<String, dynamic>> streamEarningsSummary() {
    return streamMyPayouts().map((payouts) {
      double pending = 0;
      double paid = 0;
      for (final payout in payouts) {
        final amount = (payout['amount'] as num?)?.toDouble() ?? 0;
        final status = (payout['status'] ?? 'pending').toString();
        if (status == 'paid') {
          paid += amount;
        } else {
          pending += amount;
        }
      }
      return {
        'pending': pending,
        'paid': paid,
        'total': pending + paid,
      };
    });
  }

  Future<void> saveBankMethod({
    required String bankName,
    required String accountName,
    required String accountNumber,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No cleaner is signed in.');
    await _firestore.collection('payout_methods').doc(user.uid).set({
      'bankName': bankName.trim(),
      'accountName': accountName.trim(),
      'accountNumber': accountNumber.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<Map<String, dynamic>?> streamMyPayoutMethod() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();
    return _firestore.collection('payout_methods').doc(user.uid).snapshots().map((doc) {
      return doc.data();
    });
  }
}
