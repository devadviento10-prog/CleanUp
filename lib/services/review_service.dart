import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReviewService {
  ReviewService._();
  static final ReviewService instance = ReviewService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<void> submitReview({
    required String bookingId,
    required String cleanerId,
    required double rating,
    required String comment,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user is signed in.');

    final reviewId = '${bookingId}_${user.uid}';

    await _firestore.collection('reviews').doc(reviewId).set({
      'id': reviewId,
      'bookingId': bookingId,
      'cleanerId': cleanerId,
      'customerId': user.uid,
      'rating': rating,
      'comment': comment.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await _firestore.collection('bookings').doc(bookingId).set({
      'hasReview': true,
      'rating': rating,
      'reviewComment': comment.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<Map<String, dynamic>?> streamBookingReview(String bookingId) {
    return _firestore
        .collection('reviews')
        .where('bookingId', isEqualTo: bookingId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      final data = snapshot.docs.first.data();
      data['id'] = snapshot.docs.first.id;
      return data;
    });
  }

  Stream<Map<String, dynamic>> streamCleanerRatingSummary(String cleanerId) {
    return _firestore
        .collection('reviews')
        .where('cleanerId', isEqualTo: cleanerId)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return {'average': 0.0, 'count': 0};
      }

      double total = 0;
      for (final doc in snapshot.docs) {
        final rating = doc.data()['rating'];
        if (rating is num) total += rating.toDouble();
      }

      return {
        'average': total / snapshot.docs.length,
        'count': snapshot.docs.length,
      };
    });
  }
}
