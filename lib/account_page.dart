import 'package:flutter/material.dart';
import 'edit_profile.dart';
import 'services/auth_service.dart';
import 'services/profile_service.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  bool _isLoading = true;
  bool _isSwitchingRole = false;

  String _fullName = 'User';
  String _email = '';
  String _phone = '';
  String _photoUrl = '';
  String _activeRole = 'customer';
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

      var activeRole = 'customer';
      var roles = <String>[];

      if (user != null) {
        activeRole = await AuthService.instance.getUserRole(user.uid);
        roles = await AuthService.instance.getUserRoles(user.uid);
      }


      final firstName = (profile['firstName'] ?? '').toString();
      final lastName = (profile['lastName'] ?? '').toString();

      if (!mounted) return;
      setState(() {
        _fullName = '$firstName $lastName'.trim().isEmpty ? 'User' : '$firstName $lastName'.trim();
        _email = (profile['email'] ?? '').toString();
        _phone = (profile['phone'] ?? '').toString();
        _photoUrl = (profile['photoUrl'] ?? '').toString();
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
      Navigator.pushNamedAndRemoveUntil(context, '/auth', (route) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to switch role: $e')));
    } finally {
      if (!mounted) return;
      setState(() => _isSwitchingRole = false);
    }
  }

  Future<void> _logout() async {
    try {
      await AuthService.instance.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  Widget _buildOption({required IconData icon, required String title, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              Icon(icon, color: Colors.black54),
              const SizedBox(width: 14),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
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
      return CircleAvatar(radius: 30, backgroundImage: NetworkImage(_photoUrl));
    }
    return const CircleAvatar(radius: 30, backgroundColor: Color(0xFF34C759), child: Icon(Icons.person, color: Colors.white, size: 30));
  }

  Widget _buildRoleChip({required String role, required String label, required IconData icon}) {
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
              Icon(icon, color: selected ? Colors.white : Colors.black54),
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
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Switch Mode', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            _isSwitchingRole ? 'Switching role...' : 'Choose how you want to use the app.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                _buildRoleChip(role: 'customer', label: 'Customer', icon: Icons.home_outlined),
                const SizedBox(width: 8),
                _buildRoleChip(role: 'cleaner', label: 'Cleaner', icon: Icons.cleaning_services_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: MediaQuery.of(context).size.height - 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Account', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 25),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          children: [
                            _buildAvatar(),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 4),
                                  Text(_email.isEmpty ? 'No email' : _email, style: TextStyle(fontSize: 14, color: Colors.grey.shade600)),
                                  const SizedBox(height: 4),
                                  Text(_phone.isEmpty ? 'No phone number' : _phone, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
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
                      _buildOption(
                        icon: Icons.person_outline,
                        title: 'Edit Profile',
                        onTap: () async {
                          final updated = await Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfile(showCleanerFields: false)));
                          if (updated == true) _loadProfile();
                        },
                      ),
                      _buildOption(icon: Icons.lock_outline, title: 'Change Password'),
                      _buildOption(icon: Icons.help_outline, title: 'Help & Support'),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: _logout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: const Text('Log Out', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
