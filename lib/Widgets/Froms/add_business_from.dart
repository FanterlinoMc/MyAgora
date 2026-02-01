import 'package:Myagoraz/Data/fire_store_streams.dart';
import 'package:Myagoraz/Models/store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../Data/firestore_service.dart';
import '../../providers/onboarding_providers.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../providers/validator_provider.dart';
import '../adaptive_appbar.dart';
import '../button.dart';
import '../drop_down.dart';
import '../text_filed.dart';
import '../text_styles.dart';
import '../modern_background.dart';

class AddBusiness extends ConsumerStatefulWidget {
  final StoreModel? storeModel;
  final DocumentSnapshot? storeInfo;
  final bool isOnboarding;
  final VoidCallback? onComplete;

  const AddBusiness({
    super.key,
    this.storeModel,
    this.storeInfo,
    this.isOnboarding = false,
    this.onComplete,
  });

  @override
  ConsumerState<AddBusiness> createState() => _AddBusinessState();
}

class _AddBusinessState extends ConsumerState<AddBusiness> {
  final TextEditingController _businessName = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _businessPhone = TextEditingController();
  final TextEditingController _businessAdress = TextEditingController();
  final TextEditingController _webAdress = TextEditingController();
  final TextEditingController _workingHours = TextEditingController();
  final TextEditingController _productTypeController0 = TextEditingController();
  final TextEditingController _productTypeController1 = TextEditingController();
  final TextEditingController _productTypeController2 = TextEditingController();
  late FocusNode _nameFocus;
  late FocusNode _phoneFocus;
  late FocusNode _addressFocus;
  late FocusNode _cityFocus;
  late FocusNode _hoursFocus;

  bool _isSubmitting = false;
  bool _hasPhotoUploaded = false;
  String? _photoUrl;
  String? _cachedMediaPath;
  String? _cachedFileName;
  bool _isVideo = false;
  double _uploadProgress = 0.0; // Track upload progress
  bool _isUploading = false; // Track if upload is in progress

  @override
  void initState() {
    super.initState();
    _nameFocus = FocusNode();
    _phoneFocus = FocusNode();
    _addressFocus = FocusNode();
    _cityFocus = FocusNode();
    _hoursFocus = FocusNode();
  }

  @override
  void dispose() {
    _businessName.dispose();
    _city.dispose();
    _businessPhone.dispose();
    _businessAdress.dispose();
    _webAdress.dispose();
    _workingHours.dispose();
    _productTypeController0.dispose();
    _productTypeController1.dispose();
    _productTypeController2.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _cityFocus.dispose();
    _hoursFocus.dispose();
    super.dispose();
  }

  UploadTask? task;

  // Enhanced form validation
  bool _isFormValid(ValidatorProvider validators) {
    return validators.isNameValid &&
        validators.isPhoneValid &&
        validators.isAddressValid &&
        validators.isCityValid &&
        validators.isHoursValid &&
        _hasPhotoUploaded && // Require photo upload
        (validators.isWebValid || _webAdress.text.isEmpty); // Web is optional
  }

  // Get validation error messages
  String _getValidationErrorMessage(ValidatorProvider validators) {
    if (!validators.isNameValid) {
      return ref.l((localizations) =>
          localizations.pleaseEnterValidBusinessName ??
          'Please enter a valid business name (minimum 3 characters)');
    }
    if (!validators.isPhoneValid) {
      return ref.l((localizations) =>
          localizations.pleaseEnterValidPhoneNumber ??
          'Please enter a valid phone number');
    }
    if (!validators.isAddressValid) {
      return ref.l((localizations) =>
          localizations.pleaseEnterValidBusinessAddress ??
          'Please enter a valid business address');
    }
    if (!validators.isCityValid) {
      return ref.l((localizations) =>
          localizations.pleaseEnterValidCityName ??
          'Please enter a valid city name');
    }
    if (!validators.isHoursValid) {
      return ref.l((localizations) =>
          localizations.pleaseEnterValidWorkingHours ??
          'Please enter valid working hours');
    }
    if (!_hasPhotoUploaded) {
      return ref.l((localizations) =>
          localizations.pleaseUploadBusinessPhoto ??
          'Please upload a business photo');
    }
    if (_webAdress.text.isNotEmpty && !validators.isWebValid) {
      return ref.l((localizations) =>
          localizations.pleaseEnterValidWebsiteURL ??
          'Please enter a valid website URL');
    }
    return ref.l((localizations) =>
        localizations.pleaseFillAllRequiredFieldsCorrectly ??
        'Please fill in all required fields correctly');
  }

  bool isImageFile(String fileName) {
    final ext = fileName.toLowerCase();
    return ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.png') ||
        ext.endsWith('.gif');
  }

  // Handle switching roles - toggle user type and update profile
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
          title: const Text('Switch Profile?',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: const Text(
            'Are you sure you want to switch to a customer profile? Your account type will be updated.',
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
                    _isSubmitting = true;
                  });

                  final uid = FirebaseAuth.instance.currentUser?.uid;
                  final changeUserNotifier = ref.read(isChangeUserNotifer);

                  // Toggle to customer profile (false = customer)
                  await changeUserNotifier.chageUser(false);
                  if (uid != null) {
                    await changeUserNotifier.changeUserid(uid);
                  }
                  await changeUserNotifier.saveChanageUser();

                  AppLogger.debug('Profile switched successfully');

                  if (context.mounted) {
                    // Show success message
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Profile switched to Customer!'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );

                    // Navigate to home or appropriate page
                    await Future.delayed(const Duration(milliseconds: 500));
                    if (context.mounted) {
                      context.go('/');
                    }
                  }
                } catch (e) {
                  AppLogger.debug('Error switching profile: $e');
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Error switching profile: ${e.toString()}'),
                        backgroundColor: Colors.red,
                      ),
                    );
                    setState(() {
                      _isSubmitting = false;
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
              child: const Text('Switch to Customer'),
            ),
          ],
        ),
      ),
    );
  }

  // Enhanced submit handler with comprehensive validation and feedback
  void _handleSubmit(
      dynamic store, BuildContext context, ValidatorProvider validators) async {
    // Collect current values for validation
    final currentValues = {
      'name': _businessName.text,
      'phone': _businessPhone.text,
      'address': _businessAdress.text,
      'city': _city.text,
      'hours': _workingHours.text,
      'web': _webAdress.text,
    };

    // Force validate all fields to show inline errors
    final isValidatorValid = validators.validateAll(currentValues);

    // Check custom requirements (like photo)
    if (!isValidatorValid || !_hasPhotoUploaded) {
      String message = 'Please correct the errors in the form';
      if (!_hasPhotoUploaded) {
        message = 'Please upload a business photo';
      } else if (!isValidatorValid) {
        message = _getValidationErrorMessage(validators);
      }
      _showValidationError(message);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Show loading feedback
      _showLoadingFeedback();

      // Only upload if a photo is selected and not yet uploaded

      String? downloadUrl;
      if (_cachedMediaPath != null &&
          _cachedFileName != null &&
          isImageFile(_cachedFileName!) &&
          !_isVideo) {
        try {
          setState(() {
            _isUploading = true;
            _uploadProgress = 0.0;
          });

          downloadUrl = await MediaUploaderHelper.uploadToFirebaseStorage(
            localPath: _cachedMediaPath!,
            fileName: _cachedFileName!,
            storageFolder: 'business',
            isVideo: _isVideo,
            onProgress: (progress) {
              // Update upload progress in real-time
              if (mounted) {
                setState(() {
                  _uploadProgress = progress;
                });
              }
            },
          );

          setState(() {
            _isUploading = false;
          });
        } catch (e) {
          AppLogger.debug('Upload failed: $e');
          setState(() {
            _isUploading = false;
            _uploadProgress = 0.0;
          });

          if (context.mounted) {
            // Use ErrorHandler for better error messages
            await ErrorHandler.showErrorDialog(
              context,
              e,
              title: 'Photo Upload Failed',
              onRetry: () {
                setState(() {
                  _isSubmitting = false;
                });
                // User can retry the entire form submission
              },
            );
            setState(() {
              _isSubmitting = false;
            });
          }
          return;
        }
        if (downloadUrl.isEmpty) {
          setState(() {
            _isSubmitting = false;
          });
          return;
        }
        setState(() {
          _photoUrl = downloadUrl;
          _hasPhotoUploaded = true;
        });
        store.upoadPhoto(downloadUrl);
      }

      // Get location
      await store.getLocationPro();

      // Save business
      await store.saveUserBusiness();

      // NO AUTOMATIC CUSTOMER PROFILE CREATION FOR BUSINESS OWNERS
      // The existence of the Stores document is enough to track completion
      // of the business onboarding step per the new strict role separation rules.

      // Clear local cache after successful upload and save
      if (_cachedMediaPath != null) {
        await MediaUploaderHelper.clearCache(_cachedMediaPath!);
      }

      // Show success feedback
      _showSuccessFeedback();

      // Navigate after success
      await Future.delayed(const Duration(seconds: 2)); // Show success message

      if (widget.onComplete != null) {
        widget.onComplete!();
      } else if (context.mounted) {
        context.go('/ProductType');
      }
    } catch (e) {
      AppLogger.debug('Error saving business: $e');
      _showErrorFeedback('Failed to save business: ${e.toString()}');
    } finally {
      if (context.mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // Show validation error
  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'OK',
          textColor: Theme.of(context).colorScheme.onSurface,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  // Show loading feedback
  void _showLoadingFeedback() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.onSurface),
            ),
            SizedBox(width: 16),
            Text('Saving your business details...',
                style: bodySmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurface)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: Duration(seconds: 10), // Long duration for loading
      ),
    );
  }

  // Show success feedback
  void _showSuccessFeedback() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Hide loading
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle,
                color: Theme.of(context).colorScheme.onSurface),
            SizedBox(width: 16),
            Text(
                ref.l((localizations) =>
                    localizations.businessSavedSuccessfully ??
                    'Business saved successfully!'),
                style: bodySmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurface)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        duration: Duration(seconds: 3),
      ),
    );
  }

  // Show error feedback
  void _showErrorFeedback(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // Hide loading
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline,
                color: Theme.of(context).colorScheme.onSurface),
            const SizedBox(width: 16),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Retry',
          textColor: Theme.of(context).colorScheme.onSurface,
          onPressed: () {
            // Could implement retry logic here
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: Colors.white,
      body: ModernInteractiveBackground(
        child: KeyboardVisibilityBuilder(
          builder: (context, isKeyboardVisible) {
            return SafeArea(
              child: AnimatedPadding(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom),
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24.0, vertical: 20),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                          maxWidth: isSmallScreen ? double.infinity : 600),
                      child: Consumer(
                        builder: (context, ref, child) {
                          final store = ref.watch(storeNotifer.notifier);
                          final validators = ref.watch(validatorProvider);

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Header
                              Text(
                                ref.l((l) =>
                                    l.enterbusinessdetails ??
                                    'Setup Your Store'),
                                style: headingLarge.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  fontSize: 32,
                                  letterSpacing: -0.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                widget.isOnboarding
                                    ? 'Define your digital storefront identity.'
                                    : 'Update your business information.',
                                style: bodyMedium.copyWith(
                                    color: Colors.white.withOpacity(0.7)),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 40),

                              // Form Card
                              GlassCard(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Progress for uploads
                                    if (_isUploading || _isSubmitting)
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 24.0),
                                        child: Column(
                                          children: [
                                            LinearProgressIndicator(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              value: _isUploading
                                                  ? _uploadProgress / 100
                                                  : null,
                                              backgroundColor:
                                                  cs.surfaceVariant,
                                              minHeight: 6,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              _isUploading
                                                  ? 'Uploading Store Identity: ${_uploadProgress.toInt()}%'
                                                  : 'Broadcasting your business...',
                                              style: labelMedium.copyWith(
                                                  color: cs.primary,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ],
                                        ),
                                      ),

                                    // Fields
                                    MyTextfiled(
                                      validator: (value) => validators
                                          .validateBusinessName(value!),
                                      labelText: ref.l((l) =>
                                          l.productName ?? 'Business Name'),
                                      hintText: 'e.g. Agora Fine Goods',
                                      prefixIcon: Icons.store_rounded,
                                      controller: _businessName,
                                      focusNode: _nameFocus,
                                      onChanged: (value) {
                                        if (value.isNotEmpty) {
                                          store.changeBusinessName(value[0]
                                                  .toUpperCase() +
                                              value.substring(1).toLowerCase());
                                        }
                                        validators.validateBusinessName(value);
                                      },
                                    ),

                                    MyTextfiled(
                                      labelText: ref.l((l) =>
                                          l.businessPhone ?? 'Business Phone'),
                                      hintText: '+1 234 567 8900',
                                      prefixIcon: Icons.phone_rounded,
                                      keyboardType: TextInputType.phone,
                                      controller: _businessPhone,
                                      focusNode: _phoneFocus,
                                      onChanged: (value) {
                                        store.changeBusinessPhone(value);
                                        validators.validateBusinessPhone(value);
                                      },
                                    ),

                                    MyTextfiled(
                                      labelText: ref.l((l) =>
                                          l.businessAddress ?? 'Full Address'),
                                      hintText: 'Enter shop location',
                                      prefixIcon: Icons.location_on_rounded,
                                      controller: _businessAdress,
                                      focusNode: _addressFocus,
                                      onChanged: (value) {
                                        store.cahangeBusinessAdress(value);
                                        validators
                                            .validateBusinessAddress(value);
                                      },
                                    ),

                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                      child: DropDown(),
                                    ),

                                    MyTextfiled(
                                      labelText: ref.l((l) => l.city ?? 'City'),
                                      hintText: 'e.g. New York',
                                      prefixIcon: Icons.location_city_rounded,
                                      controller: _city,
                                      focusNode: _cityFocus,
                                      onChanged: (value) {
                                        store.changeCity(value);
                                        validators.validateBusinessCity(value);
                                      },
                                    ),

                                    MyTextfiled(
                                      labelText: ref.l((l) =>
                                          l.workingHours ?? 'Working Hours'),
                                      hintText: 'e.g. 9:00 AM - 6:00 PM',
                                      prefixIcon: Icons.access_time_rounded,
                                      controller: _workingHours,
                                      focusNode: _hoursFocus,
                                      onChanged: (value) {
                                        store.changeWorkingHours(value);
                                        validators.validateWorkingHours(value);
                                      },
                                    ),

                                    const SizedBox(height: 24),

                                    // Photo Upload
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: cs.surfaceVariant
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _hasPhotoUploaded
                                              ? cs.primary
                                                  .withValues(alpha: 0.5)
                                              : cs.outlineVariant
                                                  .withValues(alpha: 0.5),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                _hasPhotoUploaded
                                                    ? Icons.verified_rounded
                                                    : Icons.camera_rounded,
                                                color: _hasPhotoUploaded
                                                    ? cs.primary
                                                    : cs.onSurfaceVariant,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 12),
                                              Text(
                                                'Store Storefront Photo',
                                                style: labelLarge.copyWith(
                                                    fontWeight:
                                                        FontWeight.w800),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                          MediaUploader(
                                            storageFolder: 'business',
                                            onMediaSelected: (String localPath,
                                                String fileName, bool isVideo) {
                                              setState(() {
                                                _cachedMediaPath = localPath;
                                                _cachedFileName = fileName;
                                                _isVideo = isVideo;
                                                _hasPhotoUploaded = true;
                                              });
                                            },
                                            onUploadSuccess: (String url) =>
                                                _photoUrl = url,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Submit Button
                              SizedBox(
                                width: double.infinity,
                                height: 64,
                                child: ElevatedButton(
                                  onPressed: _isSubmitting
                                      ? null
                                      : () => _handleSubmit(
                                          store, context, validators),
                                  style: landingPageButtonStyle(context),
                                  child: _isSubmitting
                                      ? const CircularProgressIndicator(
                                          color: Colors.white)
                                      : Text(
                                          widget.isOnboarding
                                              ? 'Launch Store'
                                              : 'Update Store',
                                          style: bodyLarge.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: cs.onPrimary,
                                            fontSize: 18,
                                          ),
                                        ),
                                ),
                              ),

                              if (widget.isOnboarding)
                                Padding(
                                  padding: const EdgeInsets.only(top: 20),
                                  child: TextButton(
                                    onPressed: () => _handleSwitchRole(context),
                                    child: Text(
                                      'Not a business? Switch to Customer',
                                      style: labelMedium.copyWith(
                                        color: Colors.white70,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 40),
                            ],
                          );
                        },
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

  double _getResponsiveWidth(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    if (width > 1200) return 600;
    if (width > 800) return 500;
    return width;
  }
}
