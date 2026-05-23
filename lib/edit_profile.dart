import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'services/profile_service.dart';

class EditProfile extends StatefulWidget {
  final bool showCleanerFields;

  const EditProfile({super.key, this.showCleanerFields = false});

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _serviceAreaController = TextEditingController();
  final _experienceController = TextEditingController();
  final _rateController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingPhoto = false;
  bool _removeCurrentPhoto = false;

  String _email = '';
  String _photoUrl = '';
  String _availabilityStatus = 'offline';
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _serviceAreaController.dispose();
    _experienceController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await ProfileService.instance.getCurrentUserProfile();

      _email = data['email'] ?? '';
      _photoUrl = data['photoUrl'] ?? '';
      _availabilityStatus = (data['availabilityStatus'] ?? 'offline').toString();
      _firstNameController.text = data['firstName'] ?? '';
      _lastNameController.text = data['lastName'] ?? '';
      _phoneController.text = data['phone'] ?? '';
      _serviceAreaController.text = data['serviceArea'] ?? '';
      _experienceController.text = data['experience'] ?? '';
      _rateController.text = data['cleaningRate'] ?? '';
    } catch (e) {
      _showMessage('Failed to load profile: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 80,
      );

      if (picked == null) return;

      setState(() {
        _selectedImage = File(picked.path);
        _removeCurrentPhoto = false;
      });
    } catch (e) {
      _showMessage('Failed to pick image: $e');
    }
  }

  Future<void> _showPhotoOptions() async {
    await showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take Photo'),
                onTap: () async {
                  Navigator.pop(context);
                  await _pickPhoto(ImageSource.camera);
                },
              ),
              if (_photoUrl.isNotEmpty || _selectedImage != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'Remove Photo',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() {
                      _selectedImage = null;
                      _photoUrl = '';
                      _removeCurrentPhoto = true;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _applyPhotoChanges() async {
    if (_removeCurrentPhoto) {
      await ProfileService.instance.removeProfilePhoto();
    }

    if (_selectedImage != null) {
      setState(() => _isUploadingPhoto = true);
      try {
        final newUrl = await ProfileService.instance.uploadProfilePhoto(
          _selectedImage!,
        );
        _photoUrl = newUrl;
      } finally {
        if (mounted) {
          setState(() => _isUploadingPhoto = false);
        }
      }
    }
  }

  Future<void> _saveProfile() async {
    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();
    final phone = _phoneController.text.trim();
    final serviceArea = _serviceAreaController.text.trim();
    final experience = _experienceController.text.trim();
    final cleaningRate = _rateController.text.trim();

    if (firstName.isEmpty || lastName.isEmpty || phone.isEmpty) {
      _showMessage('Please complete all required fields.');
      return;
    }

    if (widget.showCleanerFields &&
        (serviceArea.isEmpty || experience.isEmpty || cleaningRate.isEmpty)) {
      _showMessage('Please complete all cleaner profile fields.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _applyPhotoChanges();

      await ProfileService.instance.updateCurrentUserProfile(
        firstName: firstName,
        lastName: lastName,
        phone: phone,
        serviceArea: widget.showCleanerFields ? serviceArea : null,
        experience: widget.showCleanerFields ? experience : null,
        cleaningRate: widget.showCleanerFields ? cleaningRate : null,
        availabilityStatus: widget.showCleanerFields ? _availabilityStatus : null,
      );

      if (!mounted) return;
      _showMessage('Profile updated successfully.');
      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Failed to save profile: $e');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    bool enabled = true,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      enabled: enabled,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: enabled ? Colors.white : Colors.grey.shade200,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    ImageProvider? imageProvider;

    if (_selectedImage != null) {
      imageProvider = FileImage(_selectedImage!);
    } else if (_photoUrl.isNotEmpty) {
      imageProvider = NetworkImage(_photoUrl);
    }

    return Stack(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: const Color(0xFF34C759),
          backgroundImage: imageProvider,
          child: imageProvider == null
              ? const Icon(Icons.person, color: Colors.white, size: 48)
              : null,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: InkWell(
            onTap: _isUploadingPhoto ? null : _showPhotoOptions,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: _isUploadingPhoto
                  ? const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.camera_alt, size: 18),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final emailController = TextEditingController(text: _email);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: Text(widget.showCleanerFields ? 'Edit Cleaner Profile' : 'Edit Profile'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Center(child: _buildAvatar()),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: _isUploadingPhoto ? null : _showPhotoOptions,
                        child: const Text('Change Photo'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _sectionTitle('Basic Info'),
                    _buildField(
                      controller: _firstNameController,
                      hint: 'First name',
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _lastNameController,
                      hint: 'Last name',
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: emailController,
                      enabled: false,
                      decoration: InputDecoration(
                        hintText: 'Email',
                        filled: true,
                        fillColor: Colors.grey.shade200,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildField(
                      controller: _phoneController,
                      hint: 'Phone number',
                      keyboardType: TextInputType.phone,
                    ),
                    if (widget.showCleanerFields) ...[
                      const SizedBox(height: 24),
                      _sectionTitle('Cleaner Details'),
                      _buildField(
                        controller: _serviceAreaController,
                        hint: 'Service area / city coverage',
                      ),
                      const SizedBox(height: 14),
                      _buildField(
                        controller: _experienceController,
                        hint: 'Years of experience',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),
                      _buildField(
                        controller: _rateController,
                        hint: 'Cleaning rate (e.g. 500 / session)',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _availabilityStatus,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: 'online', child: Text('Online / Available')),
                              DropdownMenuItem(value: 'busy', child: Text('Busy')),
                              DropdownMenuItem(value: 'offline', child: Text('Offline')),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _availabilityStatus = value);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF34C759),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
