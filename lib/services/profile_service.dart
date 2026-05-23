import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  User? get currentUser => _auth.currentUser;

  Future<Map<String, dynamic>> getCurrentUserProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user is signed in.');
    }

    final doc = await _firestore.collection('users').doc(user.uid).get();
    final data = doc.data() ?? <String, dynamic>{};

    return {
      'uid': user.uid,
      'email': user.email ?? '',
      'firstName': data['firstName'] ?? '',
      'lastName': data['lastName'] ?? '',
      'phone': data['phone'] ?? '',
      'role': data['role'] ?? 'customer',
      'photoUrl': data['photoUrl'] ?? '',
      'serviceArea': data['serviceArea'] ?? '',
      'experience': data['experience'] ?? '',
      'cleaningRate': data['cleaningRate'] ?? '',
      'availabilityStatus': data['availabilityStatus'] ?? 'offline',
      'liveLat': data['liveLat'],
      'liveLng': data['liveLng'],
      'adminApprovalStatus': data['adminApprovalStatus'] ?? 'approved',
      'workDays': data['workDays'] ?? const <String, dynamic>{},
      'startTime': data['startTime'] ?? '',
      'endTime': data['endTime'] ?? '',
    };
  }

  Future<void> updateCurrentUserProfile({
    required String firstName,
    required String lastName,
    required String phone,
    String? serviceArea,
    String? experience,
    String? cleaningRate,
    String? availabilityStatus,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user is signed in.');
    }

    final payload = <String, dynamic>{
      'uid': user.uid,
      'email': user.email ?? '',
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'phone': phone.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (serviceArea != null) payload['serviceArea'] = serviceArea.trim();
    if (experience != null) payload['experience'] = experience.trim();
    if (cleaningRate != null) payload['cleaningRate'] = cleaningRate.trim();
    if (availabilityStatus != null) {
      payload['availabilityStatus'] = availabilityStatus.trim();
    }

    await _firestore.collection('users').doc(user.uid).set(payload, SetOptions(merge: true));
  }


  Future<void> updateAvailabilityStatus(String status) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user is signed in.');
    await _firestore.collection('users').doc(user.uid).set({
      'availabilityStatus': status.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateCleanerLiveLocation({required double lat, required double lng}) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user is signed in.');
    await _firestore.collection('users').doc(user.uid).set({
      'liveLat': lat,
      'liveLng': lng,
      'locationUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }


  Future<void> updateCleanerSchedule({
    required Map<String, bool> workDays,
    required String startTime,
    required String endTime,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user is signed in.');
    await _firestore.collection('users').doc(user.uid).set({
      'workDays': workDays,
      'startTime': startTime,
      'endTime': endTime,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateCleanerApprovalStatus(String status) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user is signed in.');
    await _firestore.collection('users').doc(user.uid).set({
      'adminApprovalStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> uploadProfilePhoto(File imageFile) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user is signed in.');
    }

    final ref = _storage.ref().child('profile_photos/${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    final task = await ref.putFile(imageFile);
    final photoUrl = await task.ref.getDownloadURL();

    await _firestore.collection('users').doc(user.uid).set({
      'photoUrl': photoUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return photoUrl;
  }

  Future<void> removeProfilePhoto() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user is signed in.');
    }

    await _firestore.collection('users').doc(user.uid).set({
      'photoUrl': '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
