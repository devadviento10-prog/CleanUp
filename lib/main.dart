import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';

import 'account_cleaner.dart';
import 'addpayoutm_cleaner.dart';
import 'auth_gate.dart';
import 'cardpayout_cleaner.dart';
import 'dashboard_cleaner.dart';
import 'earning_cleaner.dart';
import 'forgot_password.dart';
import 'home_navigation.dart';
import 'messages_cleaner.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';

import 'services/messaging_service.dart';

Future<void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  // STRIPE INITIALIZATION
  Stripe.publishableKey =
      'pk_test_51TUDnRGn0Cl63UNEW4LyDGPFFjCQMysqICtgvUwNEa8qFJhTpaTXiV7HDoREZxEzU38BWAfgqcHgiuUmb1V05Jy500NhdtgWDq';

  // OPTIONAL:
  await Stripe.instance.applySettings();

  // MESSAGING
  await MessagingService.instance.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {

    return MaterialApp(
      title: 'Clean Up',

      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
        ),

        useMaterial3: true,

        scaffoldBackgroundColor: Colors.white,
      ),

      home: const AuthGate(),

      routes: {

        '/auth': (context) => const AuthGate(),

        '/login': (context) => const SignInScreen(),

        '/signup': (context) => const SignUpScreen(),

        '/forgot': (context) =>
            const ForgotPasswordScreen(),

        '/home': (context) =>
            const HomeNavigation(),

        '/cleanerDashboard': (context) =>
            const DashboardCleaner(),

        '/messagesCleaner': (context) =>
            const MessagesCleaner(),

        '/earningCleaner': (context) =>
            const EarningCleaner(),

        '/accountCleaner': (context) =>
            const AccountCleaner(),

        '/addPayout': (context) =>
            const AddPayoutMethod(),

        '/addBank': (context) =>
            const AddBankAccount(),
      },
    );
  }
}