import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'account_cleaner.dart';
import 'chat_detail_page.dart';
import 'dashboard_cleaner.dart';
import 'earning_cleaner.dart';
import 'notifications_cleaner.dart';
import 'services/chat_service.dart';
import 'services/notification_service.dart';

class MessagesCleaner extends StatefulWidget {
  const MessagesCleaner({super.key});

  @override
  State<MessagesCleaner> createState() => _MessagesCleanerState();
}

class _MessagesCleanerState extends State<MessagesCleaner> {
  int currentIndex = 1;

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(40),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AccountCleaner()),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Column(
                          children: const [
                            CircleAvatar(radius: 22, child: Icon(Icons.person)),
                            SizedBox(height: 5),
                            Text('Cleaner', style: TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Text('Messages', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  StreamBuilder<int>(
                    stream: NotificationService.instance.streamUnreadCleanerCount(),
                    builder: (context, snapshot) {
                      final unreadCount = snapshot.data ?? 0;
                      return Stack(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.notifications_none, size: 28),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const NotificationsCleaner()),
                              );
                            },
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: ChatService.instance.streamMyConversations(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Messages error:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting ||
                        !snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final conversations = snapshot.data ?? [];
                    if (conversations.isEmpty) {
                      return const Center(child: Text('No conversations yet. Accept a booking to start chatting.'));
                    }
                    return ListView.builder(
                      itemCount: conversations.length,
                      itemBuilder: (context, index) {
                        final convo = conversations[index];
                        final isCustomer = (convo['customerId'] ?? '').toString() == userId;
                        final otherName = isCustomer
                            ? (convo['cleanerName'] ?? 'Cleaner').toString()
                            : (convo['customerName'] ?? 'Customer').toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ChatDetailPage(conversation: convo)),
                              );
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)]),
                              child: Row(
                                children: [
                                  const CircleAvatar(radius: 24, child: Icon(Icons.person)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(otherName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        const SizedBox(height: 4),
                                        Text((convo['lastMessage'] ?? 'No messages yet').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, size: 16),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        currentIndex: currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.black,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Schedule'),
          BottomNavigationBarItem(icon: Icon(Icons.send), label: 'Messages'),
          BottomNavigationBarItem(icon: Icon(Icons.home, size: 28, color: Colors.green), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.attach_money), label: 'Earning'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Account'),
        ],
        onTap: (index) {
          if (index == 0) {
            Navigator.pushReplacement(context, PageRouteBuilder(pageBuilder: (_, __, ___) => const DashboardCleaner(), transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero));
          }
          if (index == 3) {
            Navigator.pushReplacement(context, PageRouteBuilder(pageBuilder: (_, __, ___) => const EarningCleaner(), transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero));
          }
          if (index == 4) {
            Navigator.pushReplacement(context, PageRouteBuilder(pageBuilder: (_, __, ___) => const AccountCleaner(), transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero));
          }
        },
      ),
    );
  }
}
