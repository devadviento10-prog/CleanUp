import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'admin_approval_page.dart';
import 'dashboard_cleaner.dart';
import 'home_navigation.dart';
import 'services/auth_service.dart';
import 'welcome_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const _AuthLoadingScreen();
        }

        final user = authSnapshot.data;
        if (user == null) {
          return const WelcomeScreen();
        }

        return FutureBuilder<Map<String, String>>(
          future: _loadRoleAndApproval(user.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _AuthLoadingScreen();
            }

            final role = snapshot.data?['role'] ?? 'customer';
            final approval = snapshot.data?['approval'] ?? 'approved';

            if (role == 'cleaner' && approval != 'approved') {
              return const AdminApprovalPage();
            }
            if (role == 'cleaner') {
              return const DashboardCleaner();
            }
            return const HomeNavigation();
          },
        );
      },
    );
  }

  Future<Map<String, String>> _loadRoleAndApproval(String uid) async {
    final role = await AuthService.instance.getUserRole(uid);
    final approval = await AuthService.instance.getAdminApprovalStatus(uid);
    return {'role': role, 'approval': approval};
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}
