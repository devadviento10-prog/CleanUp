import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  ChatService._();
  static final ChatService instance = ChatService._();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  String conversationIdForBooking(String bookingId) => 'booking_$bookingId';

  Future<void> ensureConversationForBooking({
    required String bookingId,
    required String customerId,
    required String customerName,
    required String cleanerId,
    required String cleanerName,
    required String serviceType,
  }) async {
    if (bookingId.trim().isEmpty || customerId.trim().isEmpty || cleanerId.trim().isEmpty) {
      throw Exception('Missing booking/customer/cleaner id for chat conversation.');
    }

    final conversationId = conversationIdForBooking(bookingId);

    await _firestore.collection('conversations').doc(conversationId).set({
      'bookingId': bookingId,
      'customerId': customerId,
      'customerName': customerName.trim().isEmpty ? 'Customer' : customerName.trim(),
      'cleanerId': cleanerId,
      'cleanerName': cleanerName.trim().isEmpty ? 'Cleaner' : cleanerName.trim(),
      'participantIds': [customerId, cleanerId],
      'serviceType': serviceType.trim().isEmpty ? 'Cleaning' : serviceType.trim(),
      'lastMessage': 'Conversation started',
      'lastMessageAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<Map<String, dynamic>>> streamMyConversations() {
    final user = _auth.currentUser;
    if (user == null) return const Stream.empty();

    // IMPORTANT: this query matches the Firestore rules. Do not read the whole
    // conversations collection, because Firestore will deny that query.
    return _firestore
        .collection('conversations')
        .where('participantIds', arrayContains: user.uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      list.sort((a, b) {
        final aTime = a['lastMessageAt'];
        final bTime = b['lastMessageAt'];

        if (aTime is Timestamp && bTime is Timestamp) {
          return bTime.compareTo(aTime);
        }
        return 0;
      });

      return list;
    });
  }

  Stream<List<Map<String, dynamic>>> streamMessages(String conversationId) {
    return _firestore
        .collection('conversations')
        .doc(conversationId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  Future<void> sendMessage({
    required String conversationId,
    required String text,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('No user is signed in.');
    }

    final cleanText = text.trim();
    if (cleanText.isEmpty) return;

    final conversationRef =
        _firestore.collection('conversations').doc(conversationId);

    final conversationDoc = await conversationRef.get();
    if (!conversationDoc.exists) {
      throw Exception('Conversation does not exist yet. Accept the booking first.');
    }

    final conversationData = conversationDoc.data() ?? {};
    final participants = (conversationData['participantIds'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];

    if (!participants.contains(user.uid)) {
      throw Exception('You are not a participant in this conversation.');
    }

    await conversationRef.collection('messages').add({
      'senderId': user.uid,
      'text': cleanText,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await conversationRef.set({
      'lastMessage': cleanText,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
