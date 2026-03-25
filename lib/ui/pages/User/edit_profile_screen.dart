import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../Data/firestore_service.dart';
import '../../../helpers/app_logger.dart';
import '../../../providers/auth_provider.dart';

/// Edit Profile Screen - Clean and fixed version
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  
  File? _profileImage;
  Uint8List? _profileImageBytes;
  XFile? _pickedFile;
  String? _existingPhotoUrl;
  bool _isLoading = false;
  bool _isSaving = false;
  final ImagePicker _imagePicker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    
    // Fetch current user data
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUserData());
  }

  Future<void> _loadUserData() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    try {
      setState(() => _isLoading = true);
      final userData = await _firestoreService.getUserProfile(userId);
      if (userData != null && mounted) {
        final rawName = (userData['name'] ?? userData['userName']) as String? ?? '';
        _nameController.text = rawName;
        _phoneController.text = userData['phone'] ?? '';
        setState(() {
          _existingPhotoUrl = userData['photo_url'] ?? userData['photoUrl'];
        });
      }
    } catch (e) {
      AppLogger.error('Failed to load user data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _pickedFile = pickedFile;
          _profileImageBytes = bytes;
          _existingPhotoUrl = null; // Clear existing when a new one is picked
          if (!kIsWeb) {
            _profileImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      AppLogger.error('Error picking image: $e');
    }
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) throw Exception('Not authenticated');

      Uint8List? bytes = _profileImageBytes;

      await _firestoreService.updateUserProfile(
        userId: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        profileImage: _profileImage,
        profileImageBytes: bytes,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: Colors.green),
        );
        context.pop();
      }
    } catch (e) {
      AppLogger.error('Error saving profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [
          if (!_isSaving)
            IconButton(
              icon: const Icon(Icons.check),
              onPressed: _saveProfile,
            ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  // Profile Image
                  GestureDetector(
                    onTap: _pickImage,
                    child: Stack(
                      children: [
                        CircleAvatar(
                          radius: 60,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          backgroundImage: (_profileImageBytes != null
                              ? MemoryImage(_profileImageBytes!)
                              : (_existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty)
                                  ? NetworkImage(_existingPhotoUrl!)
                                  : null) as ImageProvider?,
                          child: (_profileImageBytes == null && (_existingPhotoUrl == null || _existingPhotoUrl!.isEmpty))
                              ? Icon(Icons.person, size: 60, color: theme.colorScheme.primary)
                              : null,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: theme.colorScheme.primary,
                            child: const Icon(Icons.camera_alt, size: 18, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  
                  // Name Field
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (v) => v?.isEmpty ?? true ? 'Name required' : null,
                  ),
                  const SizedBox(height: 20),
                  
                  // Phone Field
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 40),
                  
                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveProfile,
                      child: _isSaving 
                        ? const CircularProgressIndicator() 
                        : const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
