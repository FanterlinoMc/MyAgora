import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../Data/firestore_service.dart';
import '../../../helpers/app_logger.dart';

/// Edit Profile Page - Allows users to update their profile information
class EditProfilePage extends ConsumerStatefulWidget {
  final String? initialName;
  final String? initialPhone;
  final String? initialEmail;
  final String? initialPhoto;

  const EditProfilePage({
    super.key,
    this.initialName,
    this.initialPhone,
    this.initialEmail,
    this.initialPhoto,
  });

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  File? _profileImage;
  XFile? _pickedFile;
  bool _isLoading = false;
  bool _isSaving = false;
  final ImagePicker _imagePicker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName ?? '');
    _phoneController = TextEditingController(text: widget.initialPhone ?? '');
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  /// Pick image from gallery
  Future<void> _pickImage() async {
    try {
      setState(() => _isLoading = true);

      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 60,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        setState(() {
          _pickedFile = pickedFile;
          if (kIsWeb) {
            // on web we'll read bytes when saving
          } else {
            _profileImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Save profile changes
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final userId = _firestoreService.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }
      // Update profile in Firestore and await completion so we can catch errors
      AppLogger.debug('Saving profile for user: $userId');
      Uint8List? bytes;
      if (kIsWeb && _pickedFile != null) {
        bytes = await _pickedFile!.readAsBytes();
      }

      await _firestoreService.updateUserProfile(
        userId: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        profileImage: kIsWeb ? null : _profileImage,
        profileImageBytes: bytes,
      );

      if (mounted) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );

        // Clear the Firestore cache for this user
        FirestoreService.clearUserDataCache(userId);

        // Pop back to profile
        context.pop();
      }
    } catch (e) {
      AppLogger.error('Error saving profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving profile: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: () {
                // Retry saving
                _saveProfile();
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Remove profile image
  void _removeProfileImage() {
    setState(() {
      _profileImage = null;
      _pickedFile = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmall = size.width < 600;

    return WillPopScope(
      onWillPop: () async {
        // Allow back navigation if not saving
        return !_isSaving;
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Edit Profile'),
          centerTitle: true,
          elevation: 0,
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.all(isSmall ? 16 : 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Profile Image Section
                    Stack(
                      children: [
                        // Image Display
                        Container(
                          width: isSmall ? 120 : 150,
                          height: isSmall ? 120 : 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.surfaceVariant,
                            border: Border.all(
                              color: theme.colorScheme.primary,
                              width: 2,
                            ),
                          ),
                          child: _pickedFile != null
                              ? ClipOval(
                                  child: kIsWeb
                                      ? Image.network(
                                          _pickedFile!.path,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.file(
                                          File(_pickedFile!.path),
                                          fit: BoxFit.cover,
                                        ),
                                )
                              : widget.initialPhoto != null &&
                                      widget.initialPhoto!.isNotEmpty
                                  ? ClipOval(
                                      child: Image.network(
                                        widget.initialPhoto!,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          return Icon(
                                            Icons.person,
                                            size: isSmall ? 60 : 75,
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          );
                                        },
                                      ),
                                    )
                                  : Icon(
                                      Icons.person,
                                      size: isSmall ? 60 : 75,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                        ),
                        // Upload/Remove Button
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.colorScheme.primary,
                              border: Border.all(
                                color: theme.colorScheme.surface,
                                width: 2,
                              ),
                            ),
                            child: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'pick') {
                                  _pickImage();
                                } else if (value == 'remove') {
                                  _removeProfileImage();
                                }
                              },
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'pick',
                                  child: Row(
                                    children: [
                                      Icon(Icons.photo_library,
                                          color: theme.colorScheme.primary),
                                      const SizedBox(width: 8),
                                      const Text('Choose Photo'),
                                    ],
                                  ),
                                ),
                                if (_pickedFile != null ||
                                    (widget.initialPhoto != null &&
                                        widget.initialPhoto!.isNotEmpty))
                                  PopupMenuItem(
                                    value: 'remove',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete,
                                            color: theme.colorScheme.error),
                                        const SizedBox(width: 8),
                                        const Text('Remove Photo'),
                                      ],
                                    ),
                                  ),
                              ],
                              child: Icon(
                                Icons.camera_alt,
                                color: theme.colorScheme.onPrimary,
                                size: isSmall ? 16 : 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isSmall ? 24 : 32),

                    // Name Field
                    TextFormField(
                      controller: _nameController,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: Icon(Icons.person,
                            color: theme.colorScheme.primary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: isSmall ? 12 : 16,
                          vertical: isSmall ? 12 : 16,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Name is required';
                        }
                        if (value.trim().length < 2) {
                          return 'Name must be at least 2 characters';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: isSmall ? 16 : 20),

                    // Phone Field
                    TextFormField(
                      controller: _phoneController,
                      enabled: !_isSaving,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon:
                            Icon(Icons.phone, color: theme.colorScheme.primary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: isSmall ? 12 : 16,
                          vertical: isSmall ? 12 : 16,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Phone is required';
                        }
                        if (value.trim().length < 10) {
                          return 'Phone must be at least 10 digits';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: isSmall ? 16 : 20),

                    // Email Field (Read-only)
                    TextFormField(
                      controller: _emailController,
                      enabled: false,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        prefixIcon:
                            Icon(Icons.email, color: theme.colorScheme.primary),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: isSmall ? 12 : 16,
                          vertical: isSmall ? 12 : 16,
                        ),
                        filled: true,
                        fillColor: theme.colorScheme.surfaceVariant
                            .withValues(alpha: 0.5),
                      ),
                    ),
                    SizedBox(height: isSmall ? 24 : 32),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: isSmall ? 48 : 56,
                      child: ElevatedButton(
                        onPressed:
                            _isSaving || _isLoading ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation(
                                    theme.colorScheme.onPrimary,
                                  ),
                                ),
                              )
                            : Text(
                                'Save Changes',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                      ),
                    ),
                    SizedBox(height: isSmall ? 12 : 16),

                    // Cancel Button
                    SizedBox(
                      width: double.infinity,
                      height: isSmall ? 48 : 56,
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => context.pop(),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    SizedBox(height: isSmall ? 12 : 16),
                  ],
                ),
              ),
            ),
            if (_isSaving)
              Positioned.fill(
                child: Container(
                  color: Colors.black45,
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
