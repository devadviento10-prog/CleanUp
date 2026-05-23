import 'package:flutter/material.dart';
import 'dart:ui';
import 'sign_up_screen.dart';
import 'sign_in_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void navigateNoAnimation(BuildContext context, Widget page) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [

          /// Background Image with Blur
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
            child: Image.asset(
              "assets/images/Welcome Page img.jpg",
              fit: BoxFit.cover,
            ),
          ),

          /// ✅ FIXED HERE
          Container(
            color: Colors.black.withOpacity(0.30),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [

                  const SizedBox(height: 40),

                  /// Center Content
                  Column(
                    children: [

                      /// Logo
                      Image.asset(
                        "assets/images/Clean Up logo NOBG.png",
                        width: 260,
                        fit: BoxFit.contain,
                      ),

                      const SizedBox(height: 18),

                      /// Title
                      const Text(
                        "CLEAN UP",
                        style: TextStyle(
                          fontFamily: "Greycliff",
                          fontWeight: FontWeight.w700,
                          fontSize: 38,
                          letterSpacing: 3,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 10),

                      /// Subtitle
                      const Text(
                        "Cleaning Service\nDone Right",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: "Arimo",
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),

                  /// Bottom Buttons
                  Padding(
                    padding: const EdgeInsets.only(bottom: 80),
                    child: Column(
                      children: [

                        /// Book a Service Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: () {
                              navigateNoAnimation(context, const SignUpScreen());
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF34C759),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              "Book a Service",
                              style: TextStyle(
                                fontFamily: "Arimo",
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        /// Sign In Button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: OutlinedButton(
                                onPressed: () {
                                  navigateNoAnimation(context, const SignInScreen());
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: const Text(
                                  "Sign In",
                                  style: TextStyle(
                                    fontFamily: "Arimo",
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}