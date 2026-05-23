import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/stripe_payment_service.dart';

class StripeCheckoutPage extends StatefulWidget {
  final String bookingId;
  final String customerId;
  final String cleanerId;
  final double amount;

  const StripeCheckoutPage({
    super.key,
    required this.bookingId,
    required this.customerId,
    required this.cleanerId,
    required this.amount,
  });

  @override
  State<StripeCheckoutPage> createState() => _StripeCheckoutPageState();
}

class _StripeCheckoutPageState extends State<StripeCheckoutPage> {
  bool isLoading = false;

  Future<void> _payNow() async {
    setState(() => isLoading = true);

    try {
      final String paymentIntentId = await StripePaymentService.payWithCard(
        amount: widget.amount,
        bookingId: widget.bookingId,
        customerId: widget.customerId,
        cleanerId: widget.cleanerId,
      );

      final double platformFee = widget.amount * 0.20;
      final double cleanerEarnings = widget.amount * 0.80;

      await FirebaseFirestore.instance
          .collection('payments')
          .doc(widget.bookingId)
          .set({
        'bookingId': widget.bookingId,
        'customerId': widget.customerId,
        'cleanerId': widget.cleanerId,
        'amount': widget.amount,
        'paymentMethod': 'Card',
        'paymentStatus': 'paid',
        'platformFee': platformFee,
        'cleanerEarnings': cleanerEarnings,
        'stripePaymentIntentId': paymentIntentId,
        'paidAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(widget.bookingId)
          .set({
        'price': widget.amount,
        'paymentMethod': 'Card',
        'paymentStatus': 'paid',
        'paidAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Card payment successful.'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String amountText = '₱${widget.amount.toStringAsFixed(2)}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Card Payment'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.blueAccent.withOpacity(0.10),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.credit_card_rounded,
                    size: 54,
                    color: Colors.blueAccent,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Clean Up App Card Payment',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    amountText,
                    style: const TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Pay securely using Stripe',
                    style: TextStyle(
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const ListTile(
              leading: Icon(Icons.lock_rounded),
              title: Text('Secure card checkout'),
              subtitle: Text('Your card details are handled by Stripe.'),
            ),
            const ListTile(
              leading: Icon(Icons.receipt_long_rounded),
              title: Text('Automatic Firebase update'),
              subtitle: Text('Payment status will be saved as paid.'),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : _payNow,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.payment_rounded),
                label: Text(
                  isLoading ? 'Processing...' : 'Pay $amountText',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
