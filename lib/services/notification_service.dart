import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
      NotificationService._();

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<void> createCleanerNotification({
    required String title,
    required String body,
    required String bookingId,
    String? cleanerId,
  }) async {
    await _firestore.collection('notifications').add({
      'targetRole': 'cleaner',
      'targetUserId': cleanerId ?? '',
      'title': title,
      'body': body,
      'bookingId': bookingId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      'type': 'booking',
    });
  }

  Future<void> createCustomerNotification({
    required String customerId,
    required String title,
    required String body,
    required String bookingId,
    String type = 'booking',
  }) async {
    if (customerId.trim().isEmpty) return;

    await _firestore.collection('notifications').add({
      'targetRole': 'customer',
      'targetUserId': customerId,
      'title': title,
      'body': body,
      'bookingId': bookingId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      'type': type,
    });
  }

  Stream<List<Map<String, dynamic>>> _streamFor({
    required String role,
    required String userId,
  }) {
    return _firestore
        .collection('notifications')
        .snapshots()
        .map((snapshot) {

      final docs = snapshot.docs.where((doc) {
        final data = doc.data();

        final targetRole =
            (data['targetRole'] ?? '').toString();

        final targetUserId =
            (data['targetUserId'] ?? '').toString();

        if (targetRole != role) {
          return false;
        }

        if (role == 'cleaner') {
          return targetUserId.isEmpty ||
              targetUserId == userId;
        }

        return targetUserId == userId;

      }).toList();

      final items = docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      items.sort((a, b) {
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];

        if (aTime is Timestamp &&
            bTime is Timestamp) {
          return bTime.compareTo(aTime);
        }

        return 0;
      });

      return items;
    });
  }

  Stream<List<Map<String, dynamic>>>
      streamCleanerNotifications() {

    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _streamFor(
      role: 'cleaner',
      userId: user.uid,
    );
  }

  Stream<List<Map<String, dynamic>>>
      streamCustomerNotifications() {

    final user = _auth.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return _streamFor(
      role: 'customer',
      userId: user.uid,
    );
  }

  Stream<int> streamUnreadCleanerCount() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return _streamFor(
      role: 'cleaner',
      userId: user.uid,
    ).map((items) {
      return items.where((item) {
        return (item['isRead'] ?? false) != true;
      }).length;
    });
  }

  Stream<int> streamUnreadCustomerCount() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return _streamFor(
      role: 'customer',
      userId: user.uid,
    ).map((items) {
      return items.where((item) {
        return (item['isRead'] ?? false) != true;
      }).length;
    });
  }

  Future<void> markNotificationRead(
    String notificationId,
  ) async {

    if (notificationId.isEmpty) return;

    await _firestore
        .collection('notifications')
        .doc(notificationId)
        .set({
      'isRead': true,
      'readAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> markCleanerNotificationRead(
    String notificationId,
  ) {
    return markNotificationRead(notificationId);
  }

  Future<void> markAllCleanerNotificationsRead() async {
    final user = _auth.currentUser;

    if (user == null) return;

    final snapshot =
        await _firestore
            .collection('notifications')
            .get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final targetRole =
          (data['targetRole'] ?? '').toString();

      final targetUserId =
          (data['targetUserId'] ?? '').toString();

      final isRead =
          (data['isRead'] ?? false) == true;

      if (targetRole == 'cleaner' &&
          !isRead &&
          (
            targetUserId.isEmpty ||
            targetUserId == user.uid
          )) {

        await doc.reference.set({
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }
  }

  Future<void> markAllCustomerNotificationsRead() async {
    final user = _auth.currentUser;

    if (user == null) return;

    final snapshot =
        await _firestore
            .collection('notifications')
            .get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final targetRole =
          (data['targetRole'] ?? '').toString();

      final targetUserId =
          (data['targetUserId'] ?? '').toString();

      final isRead =
          (data['isRead'] ?? false) == true;

      if (targetRole == 'customer' &&
          targetUserId == user.uid &&
          !isRead) {

        await doc.reference.set({
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    }
  }
}