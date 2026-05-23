import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'account_cleaner.dart';
import 'dashboard_cleaner.dart';
import 'messages_cleaner.dart';
import 'services/review_service.dart';

class EarningCleaner extends StatelessWidget {
  const EarningCleaner({super.key});

  double _parsePrice(dynamic value) {
    if (value == null) return 0;
    final raw = value.toString().replaceAll(RegExp(r'[^0-9.]'), '');
    return double.tryParse(raw) ?? 0;
  }

  String _money(double value) => '₱${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Earnings', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: user == null
          ? const Center(child: Text('Please sign in first.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('payments')
                  .where('cleanerId', isEqualTo: user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];
                double total = 0;
                double pending = 0;
                final bookings = docs.map((doc) {
                  final data = doc.data();
                  data['id'] = doc.id;
                  final earnings = _parsePrice(data['cleanerEarnings']);
                  final status = (data['paymentStatus'] ?? '').toString();

                  if (status == 'paid') {
                    total += earnings;
                  } else {
                    pending += earnings;
                  }

                  return data;
                }).toList();

                bookings.sort((a, b) {
                  final aTime = a['paidAt'] ?? a['createdAt'];
                  final bTime = b['paidAt'] ?? b['createdAt'];
                  if (aTime is Timestamp && bTime is Timestamp) return bTime.compareTo(aTime);
                  return 0;
                });

                return StreamBuilder<Map<String, dynamic>>(
                  stream: ReviewService.instance.streamCleanerRatingSummary(user.uid),
                  builder: (context, ratingSnapshot) {
                    final ratingData = ratingSnapshot.data ?? {'average': 0.0, 'count': 0};
                    final average = (ratingData['average'] as num).toDouble();
                    final reviewCount = ratingData['count'] as int;

                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: const Color(0xFF34C759),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Paid Earnings', style: TextStyle(color: Colors.white70, fontSize: 15)),
                                const SizedBox(height: 8),
                                Text(_money(total), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(child: _summaryTile(title: 'Pending', value: _money(pending))),
                                    const SizedBox(width: 12),
                                    Expanded(child: _summaryTile(title: 'Rating', value: reviewCount == 0 ? 'No reviews' : '${average.toStringAsFixed(1)} ★')),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Text('Payment History', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          if (bookings.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                              child: const Text('No payment records yet.'),
                            )
                          else
                            ...bookings.map((booking) {
                              final price = _parsePrice(booking['cleanerEarnings']);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))],
                                ),
                                child: Row(
                                  children: [
                                    const CircleAvatar(backgroundColor: Color(0xFFDDF2D6), child: Icon(Icons.cleaning_services, color: Colors.black87)),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text((booking['serviceType'] ?? 'Cleaning Job').toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                          const SizedBox(height: 4),
                                          Text('${booking['bookingDate'] ?? ''} • ${booking['bookingTime'] ?? ''}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                                          Text('Payment: ${(booking['paymentStatus'] ?? '').toString().toUpperCase()} • ${(booking['paymentMethod'] ?? '').toString()}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                                          Text((booking['customerName'] ?? 'Customer').toString(), style: const TextStyle(color: Colors.black54, fontSize: 13)),
                                        ],
                                      ),
                                    ),
                                    Text(_money(price), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF34C759))),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        currentIndex: 3,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.black,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Schedule'),
          BottomNavigationBarItem(icon: Icon(Icons.send), label: 'Messages'),
          BottomNavigationBarItem(icon: Icon(Icons.home, size: 28), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.attach_money), label: 'Earning'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Account'),
        ],
        onTap: (index) {
          if (index == 0 || index == 2) {
            Navigator.pushReplacement(context, PageRouteBuilder(pageBuilder: (_, __, ___) => const DashboardCleaner(), transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero));
          }
          if (index == 1) {
            Navigator.pushReplacement(context, PageRouteBuilder(pageBuilder: (_, __, ___) => const MessagesCleaner(), transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero));
          }
          if (index == 4) {
            Navigator.pushReplacement(context, PageRouteBuilder(pageBuilder: (_, __, ___) => const AccountCleaner(), transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero));
          }
        },
      ),
    );
  }

  Widget _summaryTile({required String title, required String value}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17)),
        ],
      ),
    );
  }
}
