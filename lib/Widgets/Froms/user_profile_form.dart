import 'dart:io';

// import 'package:firebase_auth/firebase_auth.dart'; // DEPRECATED - Use Supabase auth
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/change_notifiiers.dart';
import '../../Data/firestore_service.dart'; // Compatibility layer
import '../../helpers/error_handler.dart';
import '../../helpers/error_mapper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/auth_user_state.dart';
import '../button.dart';
import '../modern_background.dart';
import '../text_styles.dart';

/// User Profile Setup Form for Onboarding
/// Allows users to add:
/// - Name
/// - Phone Number
/// - Profile Picture
class UserProfileForm extends ConsumerStatefulWidget {
  final bool isOnboarding;
  final VoidCallback? onComplete;

  const UserProfileForm({
    super.key,
    this.isOnboarding = true,
    this.onComplete,
  });

  @override
  ConsumerState<UserProfileForm> createState() => _UserProfileFormState();
}

class _UserProfileFormState extends ConsumerState<UserProfileForm>
    with TickerProviderStateMixin {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late AnimationController _fadeController;

  File? _profileImage;
  Uint8List? _profileImageBytes;
  String? _existingPhotoUrl;
  bool _isLoading = false;
  double _uploadProgress = 0.0;
  String? _errorMessage;
  final _formKey = GlobalKey<FormState>();
  bool _hasCompletedNavigation = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Start animation immediately - form displays right away
    _fadeController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (image != null) {
        setState(() {
          _errorMessage = null;
        });
        if (kIsWeb) {
          // Read bytes on web immediately
          final bytes = await image.readAsBytes();
          setState(() {
            _profileImageBytes = bytes;
          });
        } else {
          setState(() {
            _profileImage = File(image.path);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to pick image: ${e.toString()}';
        });
      }
    }
  }

// ...

  Future<void> _submitForm() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userId = ref.read(currentUserIdProvider) ?? 
                    Supabase.instance.client.auth.currentUser?.id;
                    
      if (userId == null) {
        throw Exception('User authentication lost. Please sign in again.');
      }

      final firestoreService = FirestoreService();

      await firestoreService.updateUserProfile(
        userId: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        profileImage: _profileImage,
        profileImageBytes: _profileImageBytes,
        setProfileCompleted: true,
        onProgress: (progress) {
          if (mounted) {
            setState(() {
              _uploadProgress = progress; // Already normalized or handled
            });
          }
        },
      );

      final refreshedProfile =
          await ref.refresh(authUserProfileProvider(userId).future);
      ref.invalidate(authUserStateProvider);

      if (refreshedProfile.role != 'customer' ||
          !refreshedProfile.hasCustomerProfile) {
        throw Exception(
          'Your profile was saved, but we could not confirm your account setup. Please try again.',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("You're all set 🎉"),
            backgroundColor: Colors.green,
            duration: Duration(milliseconds: 1200),
          ),
        );

        await _navigateAfterSuccessfulSetup();
      }
    } catch (e) {
      if (mounted) {
        await ErrorHandler.showErrorDialog(
          context,
          e,
          title: 'Error Saving Profile',
          onRetry: () async {
            setState(() {
              _isLoading = true;
              _errorMessage = null;
            });
            await _submitForm();
          },
        );

        setState(() {
          _errorMessage = ErrorMapper.mapFirebaseException(e);
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthUserState>>(authUserStateProvider, (previous, next) {
      if (!widget.isOnboarding || _hasCompletedNavigation) return;

      next.whenData((resolved) {
        final profile = resolved.profile;
        if (resolved.user != null &&
            !resolved.isLoading &&
            profile != null &&
            profile.role == 'customer' &&
            profile.hasCustomerProfile) {
          Future.microtask(() async {
            if (!mounted || _hasCompletedNavigation) return;
            await _navigateAfterSuccessfulSetup();
          });
        }
      });
    });

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: widget.isOnboarding
          ? AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Column(
                children: [
                  Text(
                    'Step 2 of 2',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 100,
                    child: LinearProgressIndicator(
                      value: 1.0,
                      backgroundColor: Colors.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ],
              ),
              centerTitle: true,
            )
          : null,
      body: ModernInteractiveBackground(
        child: KeyboardVisibilityBuilder(
          builder: (context, isKeyboardVisible) {
            return AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              child: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Form(
                        key: _formKey,
                        child: FadeTransition(
                          opacity: _fadeController,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(height: 15),
                              // Header
                              Text(
                                widget.isOnboarding
                                    ? 'Complete Your Profile'
                                    : 'Profile Settings',
                                style: headingLarge.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  fontSize: 32,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.isOnboarding
                                    ? 'Tell us a bit about yourself to get started.'
                                    : 'Keep your information up to date.',
                                style: bodyMedium.copyWith(
                                    color: Colors.white.withOpacity(0.7)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 40),

                              // Form Card
                              GlassCard(
                                padding: const EdgeInsets.all(28),
                                child: Column(
                                  children: [
                                    // Profile Picture Section
                                    GestureDetector(
                                      onTap: _isLoading ? null : _pickImage,
                                      child: Stack(
                                        children: [
                                          Container(
                                            width: 130,
                                            height: 130,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: LinearGradient(
                                                colors: [
                                                  cs.primary,
                                                  cs.secondary,
                                                ],
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: cs.primary
                                                      .withOpacity(0.3),
                                                  blurRadius: 15,
                                                  offset: const Offset(0, 5),
                                                ),
                                              ],
                                            ),
                                            padding: const EdgeInsets.all(3),
                                            child: Container(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: cs.surface,
                                              ),
                                              child: _profileImageBytes != null
                                                  ? ClipOval(
                                                      child: Image.memory(
                                                        _profileImageBytes!,
                                                        fit: BoxFit.cover,
                                                      ),
                                                    )
                                                  : _profileImage != null
                                                      ? ClipOval(
                                                          child: Image.file(
                                                            _profileImage!,
                                                            fit: BoxFit.cover,
                                                          ),
                                                        )
                                                      : (_existingPhotoUrl !=
                                                                  null &&
                                                              _existingPhotoUrl!
                                                                  .isNotEmpty)
                                                          ? ClipOval(
                                                              child:
                                                                  Image.network(
                                                                _existingPhotoUrl!,
                                                                fit: BoxFit
                                                                    .cover,
                                                                errorBuilder: (context,
                                                                        error,
                                                                        stackTrace) =>
                                                                    _buildPlaceholder(
                                                                        theme),
                                                              ),
                                                            )
                                                          : _buildPlaceholder(
                                                              theme),
                                            ),
                                          ),
                                          Positioned(
                                            bottom: 0,
                                            right: 0,
                                            child: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: cs.primary,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: cs.surface,
                                                  width: 3,
                                                ),
                                              ),
                                              child: Icon(
                                                Icons.edit,
                                                size: 18,
                                                color: cs.onPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 40),

                                    // Fields
                                    _buildField(
                                      controller: _nameController,
                                      label: 'Full Name',
                                      hint: 'Enter your full name',
                                      icon: Icons.person_rounded,
                                      validator: (v) => (v?.isEmpty ?? true)
                                          ? 'Name is required'
                                          : null,
                                      isLoading: _isLoading,
                                    ),
                                    const SizedBox(height: 20),
                                    _buildField(
                                      controller: _phoneController,
                                      label: 'Phone Number',
                                      hint: '+1 234 567 8900',
                                      icon: Icons.phone_rounded,
                                      keyboardType: TextInputType.phone,
                                      isLoading: _isLoading,
                                    ),
                                    const SizedBox(height: 15),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Error Message
                              if (_errorMessage != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color:
                                            Colors.redAccent.withOpacity(0.5)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline_rounded,
                                          color: Colors.redAccent, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _errorMessage!,
                                          style: bodySmall.copyWith(
                                              color: Colors.redAccent),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],

                              // Form submission state indicator
                              if (_isLoading)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 24.0),
                                  child: Column(
                                    children: [
                                      LinearProgressIndicator(
                                        borderRadius: BorderRadius.circular(10),
                                        value: (_profileImage != null ||
                                                _profileImageBytes != null)
                                            ? _uploadProgress
                                            : null,
                                        backgroundColor: Colors.white10,
                                        valueColor:
                                            AlwaysStoppedAnimation(cs.primary),
                                        minHeight: 8,
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            (_profileImage != null ||
                                                    _profileImageBytes != null)
                                                ? 'Uploading photo...'
                                                : 'Saving your profile...',
                                            style: labelMedium.copyWith(
                                              color: Colors.white70,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (_profileImage != null ||
                                              _profileImageBytes != null)
                                            Text(
                                              '${(_uploadProgress * 100).toInt()}%',
                                              style: labelMedium.copyWith(
                                                color: cs.primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                              // Submit Button
                              CloudButton(
                                isPrimary: true,
                                state: _isLoading
                                    ? CloudButtonState.processing
                                    : CloudButtonState.idle,
                                progress: _isLoading ? _uploadProgress : null,
                                name: widget.isOnboarding
                                    ? 'Complete Setup'
                                    : 'Save Changes',
                                onPressed: _submitForm,
                              ),
                              if (widget.isOnboarding)
                                Padding(
                                  padding: const EdgeInsets.only(top: 24),
                                  child: TextButton(
                                    onPressed: () => _handleSwitchRole(context),
                                    child: Text(
                                      'Not a customer? Create a Store instead',
                                      style: labelMedium.copyWith(
                                        color: Colors.white70,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _navigateAfterSuccessfulSetup() async {
    if (!mounted || _hasCompletedNavigation) return;
    _hasCompletedNavigation = true;

    await Future.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }

    context.go('/');
  }

  void _handleSwitchRole(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(dialogContext).viewInsets,
        child: AlertDialog(
          backgroundColor: primaryColor,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('Switch to Business?',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: const Text(
            'Are you sure you want to switch to a business profile? You will be able to setup your store directly.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child:
                  const Text('Cancel', style: TextStyle(color: Colors.white60)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();

                try {
                  setState(() {
                    _isLoading = true;
                  });

                  final userId = ref.read(currentUserIdProvider) ?? 
                                Supabase.instance.client.auth.currentUser?.id;
                  
                  if (userId == null) {
                    throw Exception('User authentication lost');
                  }

                  // Switch to business (true = store owner)
                  final success =
                      await ref.read(authProvider.notifier).switchRole(true);
                  if (!success) {
                    throw Exception(
                      'We could not switch your account right now. Please try again.',
                    );
                  }

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile switched to Business!'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );

                    // Navigate to appropriate page
                    await Future.delayed(const Duration(milliseconds: 150));
                    if (context.mounted) {
                      context.go(
                        Uri(
                          path: '/onboarding/business-setup',
                          queryParameters: {
                            'refresh':
                                DateTime.now().millisecondsSinceEpoch.toString(),
                          },
                        ).toString(),
                      );
                    }
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    setState(() {
                      _isLoading = false;
                    });
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Switch to Business'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    bool isLoading = false,
    TextInputType? keyboardType,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: labelLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: controller,
          enabled: !isLoading,
          validator: validator,
          keyboardType: keyboardType,
          style: bodyMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
            prefixIcon:
                Icon(icon, size: 20, color: Colors.white.withOpacity(0.7)),
            filled: true,
            fillColor: Colors.white.withOpacity(0.08),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: cs.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.redAccent),
            ),
            errorStyle: const TextStyle(color: Colors.redAccent),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.camera_alt,
            size: 36,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 4),
          Text(
            'Add Photo',
            style: bodySmall.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}
