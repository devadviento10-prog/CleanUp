import 'package:flutter/material.dart';

import 'chat_detail_page.dart';
import 'services/booking_service.dart';
import 'services/chat_service.dart';
import 'services/review_service.dart';
import 'services/pricing_service.dart';

class BookingDetailPage extends StatefulWidget {
  const BookingDetailPage({
    super.key,
    required this.bookingId,
    required this.isCleaner,
  });

  final String bookingId;
  final bool isCleaner;

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  Future<void> _showReviewDialog(
    String bookingId,
    String cleanerId,
  ) async {
    double rating = 5;

    final commentController = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Rate your cleaner'),

              content: Column(
                mainAxisSize: MainAxisSize.min,

                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,

                    children: List.generate(5, (index) {
                      final star = index + 1;

                      return IconButton(
                        onPressed: () {
                          setDialogState(() {
                            rating = star.toDouble();
                          });
                        },

                        icon: Icon(
                          Icons.star,
                          color: star <= rating
                              ? Colors.amber
                              : Colors.grey.shade400,
                        ),
                      );
                    }),
                  ),

                  TextField(
                    controller: commentController,
                    maxLines: 3,

                    decoration: const InputDecoration(
                      hintText: 'Write a short review',
                    ),
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),

                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );

    if (submitted == true) {
      await ReviewService.instance.submitReview(
        bookingId: bookingId,
        cleanerId: cleanerId,
        rating: rating,
        comment: commentController.text,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review submitted'),
        ),
      );
    }
  }

  int _timelineStep(String status) {
    switch (status) {
      case 'pending':
        return 0;

      case 'accepted':
        return 1;

      case 'on_the_way':
        return 2;

      case 'arrived':
        return 3;

      case 'cleaning':
        return 4;

      case 'completed':
        return 5;

      default:
        return 0;
    }
  }

  Widget _timeline(String status) {
    final step = _timelineStep(status);

    final items = [
      'Booking Confirmed',
      'Cleaner Accepted',
      'On The Way',
      'Arrived',
      'Cleaning',
      'Completed',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          const Text(
            'Booking Timeline',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 18),

          ...List.generate(items.length, (index) {
            final completed = index <= step;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Column(
                  children: [
                    Icon(
                      completed
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: completed ? Colors.green : Colors.grey,
                    ),

                    if (index != items.length - 1)
                      Container(
                        width: 2,
                        height: 32,
                        color: completed
                            ? Colors.green
                            : Colors.grey.shade300,
                      ),
                  ],
                ),

                const SizedBox(width: 14),

                Padding(
                  padding: const EdgeInsets.only(top: 2),

                  child: Text(
                    items[index],

                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          completed ? FontWeight.bold : FontWeight.normal,
                      color: completed ? Colors.black : Colors.grey,
                    ),
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _detailTile(
    IconData icon,
    String label,
    String value,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Icon(icon, color: Colors.black54),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  label,

                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value.isEmpty ? '—' : value,

                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.green;

      case 'completed':
        return Colors.blue;

      case 'rejected':
        return Colors.red;

      case 'on_the_way':
        return Colors.orange;

      case 'arrived':
        return Colors.teal;

      case 'cleaning':
        return Colors.purple;

      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),

      appBar: AppBar(
        title: const Text('Booking Details'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),

      body: StreamBuilder<Map<String, dynamic>?>(
        stream: BookingService.instance.streamBookingById(
          widget.bookingId,
        ),

        builder: (context, bookingSnapshot) {
          if (bookingSnapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final booking = bookingSnapshot.data;

          if (booking == null) {
            return const Center(
              child: Text('Booking not found.'),
            );
          }

          final status =
              (booking['status'] ?? 'pending').toString();

          final cleanerId =
              (booking['cleanerId'] ?? '').toString();

          final conversationId =
              ChatService.instance.conversationIdForBooking(
            widget.bookingId,
          );

          final price =
              (booking['price'] is num)
                  ? (booking['price'] as num).toDouble()
                  : double.tryParse(
                          (booking['price'] ?? '0')
                              .toString()
                              .replaceAll(RegExp(r'[^0-9.]'), ''),
                        ) ??
                      0;

          final platformFee =
              (booking['platformFee'] is num)
                  ? (booking['platformFee'] as num).toDouble()
                  : PricingService.platformFee(price);

          final cleanerEarnings =
              (booking['cleanerEarnings'] is num)
                  ? (booking['cleanerEarnings'] as num).toDouble()
                  : PricingService.cleanerEarnings(price);

          final paymentMethod =
              (booking['paymentMethod'] ?? 'Not selected')
                  .toString();

          final paymentStatus =
              (booking['paymentStatus'] ?? 'unpaid')
                  .toString();

          return StreamBuilder<Map<String, dynamic>?>(
            stream: ReviewService.instance.streamBookingReview(
              widget.bookingId,
            ),

            builder: (context, reviewSnapshot) {
              final review = reviewSnapshot.data;
              final reviewExists = review != null;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),

                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,

                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  (booking['serviceType'] ??
                                          'Booking')
                                      .toString(),

                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              Container(
                                padding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),

                                decoration: BoxDecoration(
                                  color: _statusColor(status)
                                      .withOpacity(0.12),

                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),

                                child: Text(
                                  status
                                      .replaceAll('_', ' ')
                                      .toUpperCase(),

                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _statusColor(status),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          Text(
                            'Booking ID: ${widget.bookingId}',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    _timeline(status),

                    const SizedBox(height: 18),

                    _detailTile(
                      Icons.location_on_outlined,
                      'Address',
                      (booking['address'] ?? '').toString(),
                    ),

                    _detailTile(
                      Icons.calendar_today_outlined,
                      'Date',
                      (booking['bookingDate'] ?? '').toString(),
                    ),

                    _detailTile(
                      Icons.access_time,
                      'Time',
                      (booking['bookingTime'] ?? '').toString(),
                    ),

                    _detailTile(
                      Icons.note_alt_outlined,
                      'Notes',
                      (booking['notes'] ?? '').toString(),
                    ),

                    _detailTile(
                      Icons.person_outline,
                      widget.isCleaner
                          ? 'Customer'
                          : 'Cleaner',
                      widget.isCleaner
                          ? (booking['customerName'] ?? '')
                              .toString()
                          : (booking['cleanerName'] ?? '')
                              .toString(),
                    ),

                    _detailTile(
                      Icons.payments_outlined,
                      'Total Price',
                      PricingService.money(price),
                    ),

                    _detailTile(
                      Icons.account_balance_wallet_outlined,
                      'Payment',
                      '$paymentMethod • ${paymentStatus.toUpperCase()}',
                    ),

                    if (widget.isCleaner)
                      _detailTile(
                        Icons.savings_outlined,
                        'Cleaner Earnings',
                        PricingService.money(cleanerEarnings),
                      ),

                    if (!widget.isCleaner)
                      _detailTile(
                        Icons.receipt_long_outlined,
                        'Platform Fee',
                        PricingService.money(platformFee),
                      ),

                    const SizedBox(height: 18),

                    if (!widget.isCleaner &&
                        status == 'completed' &&
                        !reviewExists)
                      SizedBox(
                        width: double.infinity,

                        child: ElevatedButton(
                          onPressed: cleanerId.isEmpty
                              ? null
                              : () => _showReviewDialog(
                                    widget.bookingId,
                                    cleanerId,
                                  ),

                          child: const Text('Rate Cleaner'),
                        ),
                      ),

                    if (!widget.isCleaner &&
                        status == 'pending')
                      SizedBox(
                        width: double.infinity,

                        child: OutlinedButton(
                          onPressed: () async {
                            await BookingService.instance
                                .cancelBooking(
                              widget.bookingId,
                            );

                            if (!mounted) return;

                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Booking cancelled'),
                              ),
                            );
                          },

                          child: const Text('Cancel Booking'),
                        ),
                      ),

                    if (status != 'pending' &&
                        status != 'rejected' &&
                        status != 'cancelled')
                      SizedBox(
                        width: double.infinity,

                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatDetailPage(
                                  conversation: {
                                    'id': conversationId,
                                    'customerId':
                                        booking['customerId'],
                                    'customerName':
                                        booking['customerName'],
                                    'cleanerId':
                                        booking['cleanerId'],
                                    'cleanerName':
                                        booking['cleanerName'],
                                  },
                                ),
                              ),
                            );
                          },

                          icon: const Icon(
                            Icons.chat_bubble_outline,
                          ),

                          label: const Text('Open Chat'),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}