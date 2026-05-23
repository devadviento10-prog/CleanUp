import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'chat_service.dart';
import 'payment_service.dart';

class BookingService {
  BookingService._();
  static final BookingService instance = BookingService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<List<Map<String, dynamic>>> streamCustomerBookings() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('customerId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      items.sort((a, b) {
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];
        if (aTime is Timestamp && bTime is Timestamp) {
          return bTime.compareTo(aTime);
        }
        return 0;
      });

      return items;
    });
  }

  Stream<List<Map<String, dynamic>>> streamCleanerBookings() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    return _firestore
        .collection('bookings')
        .where('cleanerId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      items.sort((a, b) {
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];
        if (aTime is Timestamp && bTime is Timestamp) {
          return bTime.compareTo(aTime);
        }
        return 0;
      });

      return items;
    });
  }

  Stream<Map<String, dynamic>?> streamBookingById(String bookingId) {
    return _firestore.collection('bookings').doc(bookingId).snapshots().map(
      (doc) {
        if (!doc.exists) return null;

        final data = doc.data();
        if (data == null) return null;

        data['id'] = doc.id;
        return data;
      },
    );
  }

  Future<void> _notifyCustomer({
    required String bookingId,
    required Map<String, dynamic> bookingData,
    required String title,
    required String body,
  }) async {
    final customerId = (bookingData['customerId'] ?? '').toString();

    if (customerId.isEmpty) return;

    await _firestore.collection('notifications').add({
      'targetUserId': customerId,
      'targetRole': 'customer',
      'title': title,
      'body': body,
      'bookingId': bookingId,
      'type': 'booking',
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _updateStatus({
    required String bookingId,
    required String status,
    required String notificationTitle,
    required String notificationBody,
    Map<String, dynamic>? extraData,
  }) async {
    final bookingRef = _firestore.collection('bookings').doc(bookingId);
    final bookingDoc = await bookingRef.get();
    final bookingData = bookingDoc.data() ?? {};

    final updateData = <String, dynamic>{
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      ...?extraData,
    };

    if (status == 'accepted') {
      updateData['acceptedAt'] = FieldValue.serverTimestamp();
    }

    if (status == 'on_the_way') {
      updateData['onTheWayAt'] = FieldValue.serverTimestamp();
    }

    if (status == 'arrived') {
      updateData['arrivedAt'] = FieldValue.serverTimestamp();
    }

    if (status == 'cleaning') {
      updateData['startedCleaningAt'] = FieldValue.serverTimestamp();
    }

    if (status == 'completed') {
      updateData['completedAt'] = FieldValue.serverTimestamp();
    }

    if (status == 'rejected') {
      updateData['rejectedAt'] = FieldValue.serverTimestamp();
    }

    if (status == 'cancelled') {
      updateData['cancelledAt'] = FieldValue.serverTimestamp();
    }

    await bookingRef.update(updateData);

    await _notifyCustomer(
      bookingId: bookingId,
      bookingData: bookingData,
      title: notificationTitle,
      body: notificationBody,
    );
  }

  Future<void> acceptBooking(String bookingId) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No cleaner signed in.');

    final cleanerDoc = await _firestore.collection('users').doc(user.uid).get();
    final cleanerData = cleanerDoc.data() ?? {};

    final cleanerName =
        '${cleanerData['firstName'] ?? ''} ${cleanerData['lastName'] ?? ''}'
            .trim();

    final finalCleanerName = cleanerName.isEmpty ? 'Cleaner' : cleanerName;

    await _updateStatus(
      bookingId: bookingId,
      status: 'accepted',
      notificationTitle: 'Booking Accepted',
      notificationBody: '$finalCleanerName accepted your booking.',
      extraData: {
        'cleanerId': user.uid,
        'cleanerName': finalCleanerName,
        'cleanerPhone': cleanerData['phone'] ?? '',
      },
    );

    final bookingDoc =
        await _firestore.collection('bookings').doc(bookingId).get();

    final bookingData = bookingDoc.data() ?? {};

    final customerId = (bookingData['customerId'] ?? '').toString();

    if (customerId.isEmpty) {
      throw Exception('Booking has no customerId.');
    }

    await ChatService.instance.ensureConversationForBooking(
      bookingId: bookingId,
      customerId: customerId,
      customerName: (bookingData['customerName'] ?? 'Customer').toString(),
      cleanerId: user.uid,
      cleanerName: finalCleanerName,
      serviceType: (bookingData['serviceType'] ?? 'Cleaning').toString(),
    );
  }

  Future<void> rejectBooking(String bookingId) async {
    await _updateStatus(
      bookingId: bookingId,
      status: 'rejected',
      notificationTitle: 'Booking Rejected',
      notificationBody: 'Your booking request was rejected.',
    );
  }

  Future<void> startOnTheWay(String bookingId) async {
    await _updateStatus(
      bookingId: bookingId,
      status: 'on_the_way',
      notificationTitle: 'Cleaner On The Way',
      notificationBody: 'Your cleaner is now on the way.',
    );
  }

  Future<void> markArrived(String bookingId) async {
    await _updateStatus(
      bookingId: bookingId,
      status: 'arrived',
      notificationTitle: 'Cleaner Arrived',
      notificationBody: 'Your cleaner has arrived at your location.',
    );
  }

  Future<void> startCleaning(String bookingId) async {
    await _updateStatus(
      bookingId: bookingId,
      status: 'cleaning',
      notificationTitle: 'Cleaning Started',
      notificationBody: 'Your cleaning service has started.',
    );
  }

  Future<void> completeBooking(String bookingId) async {
    final bookingRef = _firestore.collection('bookings').doc(bookingId);
    final bookingDoc = await bookingRef.get();
    final bookingData = bookingDoc.data() ?? {};

    await bookingRef.update({
      'status': 'completed',
      'completedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final paymentStatus = (bookingData['paymentStatus'] ?? '').toString();
    final paymentMethod = (bookingData['paymentMethod'] ?? '').toString();

    if (paymentMethod.toLowerCase() == 'cash' ||
        paymentStatus == 'pay_on_service') {
      await PaymentService.instance.markPaymentPaid(bookingId);
    }

    await _notifyCustomer(
      bookingId: bookingId,
      bookingData: bookingData,
      title: 'Booking Completed',
      body: 'Your cleaning service has been marked as completed.',
    );
  }

  Future<void> cancelBooking(String bookingId) async {
    final bookingRef = _firestore.collection('bookings').doc(bookingId);
    final bookingDoc = await bookingRef.get();
    final bookingData = bookingDoc.data() ?? {};

    await bookingRef.update({
      'status': 'cancelled',
      'cancelledAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final cleanerId = (bookingData['cleanerId'] ?? '').toString();

    if (cleanerId.isNotEmpty) {
      await _firestore.collection('notifications').add({
        'targetUserId': cleanerId,
        'targetRole': 'cleaner',
        'title': 'Booking Cancelled',
        'body': 'A customer cancelled a booking.',
        'bookingId': bookingId,
        'type': 'booking',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }
}