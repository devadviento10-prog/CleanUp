import 'package:flutter/material.dart';
import 'account_page.dart';
import 'checklist_page.dart';
import 'home_customer.dart';
import 'house_page.dart';
import 'messages_page.dart';

class HomeNavigation extends StatefulWidget {
  const HomeNavigation({super.key});

  @override
  State<HomeNavigation> createState() => _HomeNavigationState();
}

class _HomeNavigationState extends State<HomeNavigation> {
  int currentIndex = 0;

  final List<Widget> pages = const [
    HomeCustomer(),
    MessagesPage(),
    ChecklistPage(),
    AccountPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: currentIndex, children: pages),
      extendBody: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: IconButton(
          onPressed: () async {
            final created = await Navigator.push(context, MaterialPageRoute(builder: (context) => const HousePage()));
            if (created == true && mounted) {
              setState(() => currentIndex = 0);
            }
          },
          icon: Padding(
            padding: const EdgeInsets.all(8),
            child: Image.asset('assets/images/Clean Up logo.png', fit: BoxFit.contain),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F1EB),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 82,
            child: Row(
              children: [
                Expanded(child: _navItem(icon: Icons.calendar_month, label: 'Booking', index: 0)),
                Expanded(child: _navItem(icon: Icons.send, label: 'Messages', index: 1)),
                const SizedBox(width: 72),
                Expanded(child: _navItem(icon: Icons.checklist, label: 'Checklist', index: 2)),
                Expanded(child: _navItem(icon: Icons.person, label: 'Account', index: 3)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem({required IconData icon, required String label, required int index}) {
    final isSelected = currentIndex == index;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() => currentIndex = index),
      child: SizedBox(
        height: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: isSelected ? const Color(0xFF5DBB63) : Colors.black),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isSelected ? const Color(0xFF5DBB63) : Colors.black)),
          ],
        ),
      ),
    );
  }
}
