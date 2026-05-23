import 'package:flutter/material.dart';

import 'availability_schedule_page.dart';
import 'dashboard_cleaner.dart';
import 'edit_profile.dart';
import 'services/auth_service.dart';
import 'services/profile_service.dart';

class AccountCleaner extends StatefulWidget {
  const AccountCleaner({super.key});

  @override
  State<AccountCleaner> createState() => _AccountCleanerState();
}

class _AccountCleanerState extends State<AccountCleaner> {
  bool _isLoading = true;
  bool _isSwitchingRole = false;

  String _fullName = 'Cleaner';
  String _email = '';
  String _phone = '';
  String _photoUrl = '';
  String _serviceArea = '';
  String _experience = '';
  String _cleaningRate = '';
  String _availabilityStatus = 'offline';
  String _activeRole = 'cleaner';
  String _approvalStatus = 'approved';
  List<String> _roles = const [];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await ProfileService.instance.getCurrentUserProfile();
      final user = AuthService.instance.currentUser;

      var activeRole = 'cleaner';
      var roles = <String>[];

      if (user != null) {
        activeRole = await AuthService.instance.getUserRole(user.uid);
        roles = await AuthService.instance.getUserRoles(user.uid);
      }

      final firstName = (profile['firstName'] ?? '').toString();
      final lastName = (profile['lastName'] ?? '').toString();

      if (!mounted) return;

      setState(() {
        _fullName = '$firstName $lastName'.trim().isEmpty
            ? 'Cleaner'
            : '$firstName $lastName'.trim();
        _email = (profile['email'] ?? '').toString();
        _phone = (profile['phone'] ?? '').toString();
        _photoUrl = (profile['photoUrl'] ?? '').toString();
        _serviceArea = (profile['serviceArea'] ?? '').toString();
        _experience = (profile['experience'] ?? '').toString();
        _cleaningRate = (profile['cleaningRate'] ?? '').toString();
        _availabilityStatus =
            (profile['availabilityStatus'] ?? 'offline').toString();
        _approvalStatus =
            (profile['adminApprovalStatus'] ?? 'approved').toString();
        _activeRole = activeRole;
        _roles = roles;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _switchRole(String role) async {
    if (role == _activeRole) return;

    setState(() => _isSwitchingRole = true);

    try {
      await AuthService.instance.switchActiveRole(role);

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/auth',
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to switch role: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() => _isSwitchingRole = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.instance.signOut();

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $e')),
      );
    }
  }

  void _goBackToCleanerDashboard() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const DashboardCleaner(),
      ),
    );
  }

  Widget _buildOption({
    required IconData icon,
    required String title,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.black54),
              const SizedBox(width: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    if (_photoUrl.isNotEmpty) {
      return CircleAvatar(
        radius: 30,
        backgroundImage: NetworkImage(_photoUrl),
      );
    }

    return const CircleAvatar(
      radius: 30,
      backgroundColor: Color(0xFF34C759),
      child: Icon(
        Icons.person,
        color: Colors.white,
        size: 30,
      ),
    );
  }

  Widget _buildRoleChip({
    required String role,
    required String label,
    required IconData icon,
  }) {
    final selected = _activeRole == role;

    return Expanded(
      child: GestureDetector(
        onTap: _isSwitchingRole ? null : () => _switchRole(role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF34C759) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: const Color(0xFF34C759).withOpacity(0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: selected ? Colors.white : Colors.black54,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleSwitcher() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Switch Mode',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _isSwitchingRole
                ? 'Switching role...'
                : 'Choose how you want to use the app.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _buildRoleChip(
                  role: 'customer',
                  label: 'Customer',
                  icon: Icons.home_outlined,
                ),
                const SizedBox(width: 8),
                _buildRoleChip(
                  role: 'cleaner',
                  label: 'Cleaner',
                  icon: Icons.cleaning_services_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailTile({
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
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
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value.isEmpty ? 'Not set yet' : value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get _availabilityLabel {
    switch (_availabilityStatus.toLowerCase()) {
      case 'online':
        return 'Online / Available';
      case 'busy':
        return 'Busy';
      default:
        return 'Offline';
    }
  }

  Color get _availabilityColor {
    switch (_availabilityStatus.toLowerCase()) {
      case 'online':
        return Colors.green;
      case 'busy':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _goBackToCleanerDashboard,
        ),
        title: const Text(
          'Cleaner Account',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.black,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: MediaQuery.of(context).size.height - 100,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            _buildAvatar(),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _fullName,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _email.isEmpty ? 'No email' : _email,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _phone.isEmpty
                                        ? 'No phone number'
                                        : _phone,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey.shade500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_roles.length > 1) ...[
                        const SizedBox(height: 20),
                        _buildRoleSwitcher(),
                      ],
                      const SizedBox(height: 20),
                      const Text(
                        'Cleaner Profile',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _detailTile(
                        icon: Icons.place_outlined,
                        title: 'Service Area',
                        value: _serviceArea,
                      ),
                      _detailTile(
                        icon: Icons.workspace_premium_outlined,
                        title: 'Experience',
                        value:
                            _experience.isEmpty ? '' : '$_experience years',
                      ),
                      _detailTile(
                        icon: Icons.payments_outlined,
                        title: 'Cleaning Rate',
                        value: _cleaningRate,
                      ),
                      _detailTile(
                        icon: Icons.toggle_on_outlined,
                        title: 'Availability',
                        value: _availabilityLabel,
                        valueColor: _availabilityColor,
                      ),
                      const SizedBox(height: 8),
                      _buildOption(
                        icon: Icons.person_outline,
                        title: 'Edit Cleaner Profile',
                        onTap: () async {
                          final updated = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EditProfile(
                                showCleanerFields: true,
                              ),
                            ),
                          );

                          if (updated == true) {
                            _loadProfile();
                          }
                        },
                      ),
                      _buildOption(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Payout Settings',
                      ),
                      _buildOption(
                        icon: Icons.help_outline,
                        title: 'Help & Support',
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _logout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Log Out',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}