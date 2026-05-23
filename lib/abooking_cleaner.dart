import 'package:flutter/material.dart';
import 'dart:io';

import 'dashboard_cleaner.dart';
import 'messages_cleaner.dart';
import 'earning_cleaner.dart';
import 'editacc_cleaner.dart';
import 'sign_in_screen.dart';

class AccountCleaner extends StatefulWidget {
  const AccountCleaner({super.key});

  @override
  State<AccountCleaner> createState() => _AccountCleanerState();
}

class _AccountCleanerState extends State<AccountCleaner> {

  int currentIndex = 4;

  String name = "Alik Batong Bakal";
  String email = "info@yahoo.com";
  String phone = "09876543211";
  String image =
      "https://cdn-icons-png.flaticon.com/512/4140/4140048.png";

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: Column(
          children: [

            /// HEADER
            Container(
              padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey),
                ),
              ),

              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [

                  /// LOGOUT
                  GestureDetector(
                    onTap: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SignInScreen(),
                        ),
                        (route) => false,
                      );
                    },
                    child: const Text(
                      "Logout",
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 14,
                      ),
                    ),
                  ),

                  const Text(
                    "Account (Cleaner)",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  /// EDIT
                  GestureDetector(
                    onTap: () async {

                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditAccCleaner(
                            name: name,
                            email: email,
                            phone: phone,
                            image: image,
                          ),
                        ),
                      );

                      if(result != null){
                        setState(() {
                          name = result['name'];
                          email = result['email'];
                          phone = result['phone'];
                          image = result['image'];
                        });
                      }

                    },
                    child: const Text(
                      "Edit",
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 14,
                      ),
                    ),
                  ),

                ],
              ),
            ),

            const SizedBox(height: 25),

            /// PROFILE
            Column(
              children: [

                CircleAvatar(
                  radius: 40,
                  backgroundImage: image.startsWith("http")
                      ? NetworkImage(image)
                      : FileImage(File(image)) as ImageProvider,
                ),

                const SizedBox(height: 10),

                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  email,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  phone,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),

              ],
            ),

            const SizedBox(height: 30),

            const Divider(),

            const SizedBox(height: 15),

            /// MENU
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 25),

              child: Column(
                children: [

                  accountItem(Icons.groups_outlined, "My Customers"),
                  const SizedBox(height: 20),

                  accountItem(Icons.location_on_outlined, "Address"),
                  const SizedBox(height: 20),

                  accountItem(Icons.info_outline, "Help"),
                  const SizedBox(height: 20),

                  accountItem(Icons.warning_amber_outlined, "Report a problem"),

                ],
              ),
            )

          ],
        ),
      ),

      /// BOTTOM NAV
      bottomNavigationBar: BottomNavigationBar(

        backgroundColor: Colors.white,
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,

        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.black,

        selectedFontSize: 12,
        unselectedFontSize: 12,

        items: [

          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: "Schedule",
          ),

          const BottomNavigationBarItem(
            icon: Icon(Icons.send),
            label: "Messages",
          ),

          BottomNavigationBarItem(
            icon: Image.asset(
              "assets/images/Clean Up logo.png",
              height: 42,
            ),
            label: "",
          ),

          const BottomNavigationBarItem(
            icon: Icon(Icons.attach_money),
            label: "Earning",
          ),

          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: "Account",
          ),

        ],

        onTap: (index) {

          if(index == 0){

            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_,__,___) => const DashboardCleaner(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );

          }

          if(index == 1){

            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_,__,___) => const MessagesCleaner(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );

          }

          if(index == 3){

            Navigator.pushReplacement(
              context,
              PageRouteBuilder(
                pageBuilder: (_,__,___) => const EarningCleaner(),
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
              ),
            );

          }

        },
      ),
    );
  }

  Widget accountItem(IconData icon, String title){

    return Row(
      children: [

        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(10),
          ),

          child: Icon(icon, size: 28),
        ),

        const SizedBox(width: 20),

        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
          ),
        )

      ],
    );
  }
}