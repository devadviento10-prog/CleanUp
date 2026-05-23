import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import 'account_cleaner.dart';
import 'booking_detail_page.dart';
import 'earning_cleaner.dart';
import 'messages_cleaner.dart';
import 'notifications_cleaner.dart';
import 'services/booking_service.dart';
import 'services/notification_service.dart';
import 'services/profile_service.dart';

class DashboardCleaner extends StatefulWidget {
  const DashboardCleaner({super.key});

  @override
  State<DashboardCleaner> createState() => _DashboardCleanerState();
}

class _DashboardCleanerState extends State<DashboardCleaner> {
  int selectedTab = 0;

  final List<String> tabs = [
    'All',
    'Pending',
    'Active',
    'Completed',
    'Rejected',
    'Cancelled',
  ];

  bool _isOnline = false;
  bool _isTogglingOnline = false;

  @override
  void initState() {
    super.initState();
    _loadAvailability();
  }

  Future<void> _loadAvailability() async {
    try {
      final profile = await ProfileService.instance.getCurrentUserProfile();
      final availability =
          (profile['availabilityStatus'] ?? 'offline').toString().toLowerCase();

      if (!mounted) return;

      setState(() {
        _isOnline = availability == 'online';
      });

      if (_isOnline) {
        await _updateLiveLocationIfOnline();
      }
    } catch (_) {}
  }

  Future<void> _updateLiveLocationIfOnline() async {
    try {
      if (!_isOnline) return;

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final pos = await Geolocator.getCurrentPosition();

      await ProfileService.instance.updateCleanerLiveLocation(
        lat: pos.latitude,
        lng: pos.longitude,
      );
    } catch (_) {}
  }

  Future<void> _toggleOnline(bool value) async {
    if (_isTogglingOnline) return;

    setState(() {
      _isTogglingOnline = true;
    });

    try {
      await ProfileService.instance.updateAvailabilityStatus(
        value ? 'online' : 'offline',
      );

      if (!mounted) return;

      setState(() {
        _isOnline = value;
      });

      if (value) {
        await _updateLiveLocationIfOnline();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value ? 'You are now online' : 'You are now offline'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update status: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isTogglingOnline = false;
        });
      }
    }
  }

  Stream<List<Map<String, dynamic>>> _streamCleanerBookings() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('bookings')
        .where('cleanerId', isEqualTo: user.uid)
        .snapshots()
        .map((snapshot) {
      final jobs = snapshot.docs.map((doc) {
        final data = doc.data();

        return {
          'id': doc.id,
          ...data,
        };
      }).toList();

      jobs.sort((a, b) {
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];

        if (aTime is Timestamp && bTime is Timestamp) {
          return bTime.compareTo(aTime);
        }

        return 0;
      });

      return jobs;
    });
  }

  List<Map<String, dynamic>> _filterJobs(List<Map<String, dynamic>> jobs) {
    final selected = tabs[selectedTab].toLowerCase();

    if (selected == 'all') {
      return jobs;
    }

    if (selected == 'active') {
      return jobs.where((job) {
        final status = (job['status'] ?? '').toString().toLowerCase().trim();

        return status == 'accepted' ||
            status == 'on_the_way' ||
            status == 'arrived' ||
            status == 'cleaning';
      }).toList();
    }

    return jobs.where((job) {
      final status = (job['status'] ?? '').toString().toLowerCase().trim();
      return status == selected;
    }).toList();
  }

  Future<void> _runAction(
    String successMessage,
    Future<void> Function() action,
  ) async {
    try {
      await action();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Action failed: $e')),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return Colors.green;
      case 'on_the_way':
        return Colors.orange;
      case 'arrived':
        return Colors.teal;
      case 'cleaning':
        return Colors.purple;
      case 'completed':
        return Colors.blue;
      case 'rejected':
        return Colors.red;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  String _statusLabel(String status) {
    return status.replaceAll('_', ' ').toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(40),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AccountCleaner(),
                          ),
                        );
                      },
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              child: Icon(Icons.person),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Cleaner',
                              style: TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  StreamBuilder<int>(
                    stream:
                        NotificationService.instance.streamUnreadCleanerCount(),
                    builder: (context, snapshot) {
                      final unreadCount = snapshot.data ?? 0;

                      return Stack(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.notifications_none,
                              size: 30,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const NotificationsCleaner(),
                                ),
                              );
                            },
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 18),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: _isOnline ? Colors.green : Colors.grey,
                        shape: BoxShape.circle,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isOnline ? 'You are online' : 'You are offline',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            _isOnline
                                ? 'Customers can see you on the map and send bookings.'
                                : 'Turn online to appear on the map and receive bookings.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Switch(
                      value: _isOnline,
                      onChanged: _isTogglingOnline ? null : _toggleOnline,
                      activeColor: const Color(0xFF34C759),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(
                    tabs.length,
                    (index) {
                      final selected = selectedTab == index;

                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedTab = index;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selected ? Colors.green : Colors.grey[350],
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              tabs[index],
                              style: TextStyle(
                                color: selected ? Colors.white : Colors.black,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 25),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'My Jobs',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (currentUser != null)
                    Text(
                      'UID: ${currentUser.uid.substring(0, 6)}...',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 15),

              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _streamCleanerBookings(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'Failed to load jobs:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final allJobs = snapshot.data ?? [];
                    final jobs = _filterJobs(allJobs);

                    if (allJobs.isEmpty) {
                      return _emptyState(
                        title: 'No jobs found.',
                        subtitle:
                            'No booking is assigned to your cleaner account yet. Check if booking cleanerId matches your current user UID.',
                      );
                    }

                    if (jobs.isEmpty) {
                      return _emptyState(
                        title: 'No ${tabs[selectedTab]} jobs.',
                        subtitle:
                            'You have ${allJobs.length} job(s), but none under this tab.',
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () async {
                        setState(() {});
                      },
                      child: ListView.builder(
                        itemCount: jobs.length,
                        itemBuilder: (context, index) {
                          final job = jobs[index];

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 15),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BookingDetailPage(
                                      bookingId:
                                          (job['id'] ?? '').toString(),
                                      isCleaner: true,
                                    ),
                                  ),
                                );
                              },
                              child: _jobCard(job),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),

      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        currentIndex: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.black,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.send),
            label: 'Messages',
          ),
          BottomNavigationBarItem(
            icon: Icon(
              Icons.home,
              size: 28,
              color: Colors.green,
            ),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.attach_money),
            label: 'Earning',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Account',
          ),
        ],
        onTap: (index) {
          if (index == 1) {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => const MessagesCleaner(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          }

          if (index == 3) {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => const EarningCleaner(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          }

          if (index == 4) {
            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_, __, ___) => const AccountCleaner(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );
          }
        },
      ),
    );
  }

  Widget _emptyState({
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.work_outline,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jobCard(Map<String, dynamic> job) {
    final status = (job['status'] ?? 'pending').toString().toLowerCase();
    final color = _statusColor(status);
    final price = job['price'];

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: color.withOpacity(0.6),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
            blurRadius: 5,
            color: Colors.black12,
            offset: Offset(0, 3),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job['serviceType']?.toString() ?? 'Cleaning Job',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _statusLabel(status),
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Text(
            job['customerName']?.toString() ?? 'Customer',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            job['address']?.toString() ?? '',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black87,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '${job['bookingDate'] ?? ''} • ${job['bookingTime'] ?? ''}',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            'Payment: ${job['paymentMethod'] ?? 'N/A'} • ${job['paymentStatus'] ?? 'N/A'}',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
            ),
          ),

          if (price != null) ...[
            const SizedBox(height: 6),
            Text(
              'Price: ₱$price',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ],

          if ((job['notes'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Notes: ${job['notes']}',
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
          ],

          const SizedBox(height: 14),

          _actionButtons(job, status),
        ],
      ),
    );
  }

  Widget _actionButtons(Map<String, dynamic> job, String status) {
    final bookingId = (job['id'] ?? '').toString();

    if (status == 'pending') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () {
                _runAction(
                  'Booking rejected',
                  () => BookingService.instance.rejectBooking(bookingId),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
              ),
              child: const Text('Reject'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton(
              onPressed: () {
                _runAction(
                  'Booking accepted',
                  () => BookingService.instance.acceptBooking(bookingId),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              child: const Text('Accept'),
            ),
          ),
        ],
      );
    }

    if (status == 'accepted') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            _runAction(
              'You are now on the way',
              () => BookingService.instance.startOnTheWay(bookingId),
            );
          },
          icon: const Icon(Icons.navigation),
          label: const Text('Start Navigation'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
          ),
        ),
      );
    }

    if (status == 'on_the_way') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            _runAction(
              'Marked as arrived',
              () => BookingService.instance.markArrived(bookingId),
            );
          },
          icon: const Icon(Icons.location_on),
          label: const Text('Arrived'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
          ),
        ),
      );
    }

    if (status == 'arrived') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            _runAction(
              'Cleaning started',
              () => BookingService.instance.startCleaning(bookingId),
            );
          },
          icon: const Icon(Icons.cleaning_services),
          label: const Text('Start Cleaning'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple,
            foregroundColor: Colors.white,
          ),
        ),
      );
    }

    if (status == 'cleaning') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            _runAction(
              'Job completed',
              () => BookingService.instance.completeBooking(bookingId),
            );
          },
          icon: const Icon(Icons.check_circle),
          label: const Text('Complete Job'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}