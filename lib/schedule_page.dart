import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'services/payment_service.dart';
import 'services/pricing_service.dart';
import 'stripe_checkout_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    required this.serviceType,
    required this.address,
    required this.notes,
    required this.customerLat,
    required this.customerLng,
    required this.cleaner,
  });

  final String serviceType;
  final String address;
  final String notes;
  final double customerLat;
  final double customerLng;
  final Map<String, dynamic> cleaner;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();
  bool isLoading = false;
  String paymentMethod = 'Cash';
  int extraRooms = 0;
  int extraBathrooms = 0;

  double get totalPrice => PricingService.calculatePrice(
        serviceType: widget.serviceType,
        extraRooms: extraRooms,
        extraBathrooms: extraBathrooms,
      );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 2),
    );

    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );

    if (picked != null) {
      setState(() => selectedTime = picked);
    }
  }

  Future<void> _confirmBooking() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in first.')),
      );
      return;
    }

    final cleanerId = (widget.cleaner['id'] ?? '').toString();

    if (cleanerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No cleaner selected.')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final userData = userDoc.data() ?? {};
      final firstName = (userData['firstName'] ?? '').toString();
      final lastName = (userData['lastName'] ?? '').toString();
      final customerName = '$firstName $lastName'.trim();
      final cleanerName = (widget.cleaner['name'] ?? 'Cleaner').toString();

      final initialPaymentStatus =
          paymentMethod == 'Card' ? 'pending' : PaymentService.instance.initialStatusForMethod(paymentMethod);

      final bookingRef =
          await FirebaseFirestore.instance.collection('bookings').add({
        'customerId': user.uid,
        'customerName': customerName.isEmpty ? 'Customer' : customerName,
        'customerEmail': user.email ?? '',
        'customerPhone': userData['phone'] ?? '',
        'serviceType': widget.serviceType,
        'address': widget.address,
        'notes': widget.notes,
        'bookingDate':
            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
        'bookingTime': selectedTime.format(context),
        'customerLat': widget.customerLat,
        'customerLng': widget.customerLng,
        'cleanerId': cleanerId,
        'cleanerName': cleanerName,
        'cleanerPhone': widget.cleaner['phone'] ?? '',
        'cleanerLat': widget.cleaner['lat'] ?? 0,
        'cleanerLng': widget.cleaner['lng'] ?? 0,
        'status': 'pending',
        'price': totalPrice,
        'paymentMethod': paymentMethod,
        'paymentStatus': initialPaymentStatus,
        'platformFee': PricingService.platformFee(totalPrice),
        'cleanerEarnings': PricingService.cleanerEarnings(totalPrice),
        'extraRooms': extraRooms,
        'extraBathrooms': extraBathrooms,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await PaymentService.instance.createPayment(
        bookingId: bookingRef.id,
        customerId: user.uid,
        cleanerId: cleanerId,
        amount: totalPrice,
        paymentMethod: paymentMethod,
        serviceType: widget.serviceType,
        bookingDate:
            '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
        bookingTime: selectedTime.format(context),
        customerName: customerName.isEmpty ? 'Customer' : customerName,
      );

      if (paymentMethod == 'Card') {
        final paid = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => StripeCheckoutPage(
              bookingId: bookingRef.id,
              customerId: user.uid,
              cleanerId: cleanerId,
              amount: totalPrice,
            ),
          ),
        );

        if (paid != true) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Booking created, but card payment was not completed.'),
            ),
          );
          setState(() => isLoading = false);
          return;
        }
      }

      await FirebaseFirestore.instance.collection('notifications').add({
        'targetUserId': cleanerId,
        'targetRole': 'cleaner',
        'title': 'New Booking Request',
        'body':
            '${customerName.isEmpty ? 'Customer' : customerName} booked ${widget.serviceType}',
        'bookingId': bookingRef.id,
        'type': 'booking',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Booking confirmed successfully!')),
      );

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/home',
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cleanerName = (widget.cleaner['name'] ?? 'Cleaner').toString();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F4),
      appBar: AppBar(
        title: const Text(
          'Schedule Booking',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoCard(cleanerName),
              const SizedBox(height: 20),
              _dateCard(),
              const SizedBox(height: 20),
              _timeCard(),
              const SizedBox(height: 20),
              _pricingCard(),
              const SizedBox(height: 20),
              _paymentCard(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          color: const Color(0xFFF4F4F4),
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : _confirmBooking,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF34C759),
                disabledBackgroundColor: Colors.grey.shade400,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      paymentMethod == 'Card'
                          ? 'Confirm & Pay • ${PricingService.money(totalPrice)}'
                          : 'Confirm Booking • ${PricingService.money(totalPrice)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoCard(String cleanerName) {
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
          Text(
            widget.serviceType,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.location_on_outlined),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.address,
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Cleaner: $cleanerName',
            style: const TextStyle(fontSize: 15, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _dateCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        onTap: _pickDate,
        borderRadius: BorderRadius.circular(18),
        child: Row(
          children: [
            const Icon(Icons.calendar_month_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Selected date: ${selectedDate.month}/${selectedDate.day}/${selectedDate.year}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _timeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        onTap: _pickTime,
        borderRadius: BorderRadius.circular(18),
        child: Row(
          children: [
            const Icon(Icons.access_time),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Selected time: ${selectedTime.format(context)}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }

  Widget _pricingCard() {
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
          const Text('Pricing',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 14),
          _counterRow(
            label: 'Extra rooms',
            value: extraRooms,
            onMinus: extraRooms == 0 ? null : () => setState(() => extraRooms--),
            onPlus: () => setState(() => extraRooms++),
          ),
          const SizedBox(height: 12),
          _counterRow(
            label: 'Extra bathrooms',
            value: extraBathrooms,
            onMinus: extraBathrooms == 0
                ? null
                : () => setState(() => extraBathrooms--),
            onPlus: () => setState(() => extraBathrooms++),
          ),
          const Divider(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(
                PricingService.money(totalPrice),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF34C759),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Platform fee: ${PricingService.money(PricingService.platformFee(totalPrice))} • Cleaner earnings: ${PricingService.money(PricingService.cleanerEarnings(totalPrice))}',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _counterRow({
    required String label,
    required int value,
    required VoidCallback? onMinus,
    required VoidCallback onPlus,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          onPressed: onMinus,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text(
          value.toString(),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        IconButton(
          onPressed: onPlus,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }

  Widget _paymentCard() {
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
          const Text('Payment Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _paymentOption('Cash', Icons.payments_outlined),
          _paymentOption('GCash', Icons.account_balance_wallet_outlined),
          _paymentOption('Maya', Icons.credit_card_outlined),
          _paymentOption('Card', Icons.credit_card_rounded),
          const SizedBox(height: 8),
          Text(
            paymentMethod == 'Cash'
                ? 'Cash payment will be marked as pay on service.'
                : paymentMethod == 'Card'
                    ? 'Card payment will open secure Stripe checkout.'
                    : '$paymentMethod payment will be saved as pending for admin verification.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _paymentOption(String value, IconData icon) {
    final selected = paymentMethod == value;

    return InkWell(
      onTap: () => setState(() => paymentMethod = value),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF34C759).withOpacity(0.12)
              : const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF34C759) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected ? const Color(0xFF34C759) : Colors.black54,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? const Color(0xFF34C759) : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}