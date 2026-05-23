import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;

class StripePaymentService {
  // Replace this after deploying Firebase Cloud Function.
  // Example:
  // static const String backendUrl =
  //     'https://us-central1-your-project-id.cloudfunctions.net/createPaymentIntent';
  static const String backendUrl = 'https://createpaymentintent-2jxknglzka-uc.a.run.app';

  static Future<String> payWithCard({
    required double amount,
    required String bookingId,
    required String customerId,
    required String cleanerId,
  }) async {
    final int amountInCentavos = (amount * 100).round();

    final response = await http.post(
      Uri.parse(backendUrl),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'amount': amountInCentavos,
        'currency': 'php',
        'bookingId': bookingId,
        'customerId': customerId,
        'cleanerId': cleanerId,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to create Stripe payment intent: ${response.body}');
    }

    final Map<String, dynamic> data = jsonDecode(response.body);

    final String clientSecret = data['clientSecret'];
    final String paymentIntentId = data['paymentIntentId'];

    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: clientSecret,
        merchantDisplayName: 'Clean Up App',
        style: ThemeMode.system,
      ),
    );

    await Stripe.instance.presentPaymentSheet();

    return paymentIntentId;
  }
}
