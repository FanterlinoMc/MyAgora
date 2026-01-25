import 'package:Myagoraz/Data/fire_store_streams.dart';
import 'package:Myagoraz/Models/store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../providers/validator_provider.dart';
import '../adaptive_appbar.dart';
import '../button.dart';
import '../drop_down.dart';
import '../text_filed.dart';
import '../text_styles.dart';

class AddBusiness extends ConsumerStatefulWidget {
  final StoreModel? storeModel;
  final DocumentSnapshot? storeInfo;
  const AddBusiness({
    super.key,
    this.storeModel,
    this.storeInfo,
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
          title: const Text('Switch Profile?'),
          content: const Text(
            'Are you sure you want to switch to a different profile? Your account type will be changed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();

                try {
                  setState(() {
                    _isSubmitting = true;
                  });

                  final changeUserNotifier = ref.read(isChangeUserNotifer);

                  // Toggle to customer profile (false = customer)
                  await changeUserNotifier.chageUser(false);
                  await changeUserNotifier.changeUserid(uid!);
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
                        backgroundColor: Theme.of(context).colorScheme.error,
                      ),
                    );
                    setState(() {
                      _isSubmitting = false;
                    });
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              child: const Text('Switch Profile'),
            ),
          ],
        ),
      ),
    );
  }

  // Enhanced submit handler with comprehensive validation and feedback
  void _handleSubmit(
      dynamic store, BuildContext context, ValidatorProvider validators) async {
    // Validate form before submission
    if (!_isFormValid(validators)) {
      _showValidationError(_getValidationErrorMessage(validators));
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
          downloadUrl = await MediaUploaderHelper.uploadToFirebaseStorage(
            localPath: _cachedMediaPath!,
            fileName: _cachedFileName!,
            storageFolder: 'business',
            isVideo: _isVideo,
            onProgress: (progress) {},
          );
        } catch (e) {
          AppLogger.debug('Upload failed: $e');
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text('Image upload failed. Please try again.',
                      style: bodySmall.copyWith(
                          color: Theme.of(context).colorScheme.onSurface))),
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

      // Show success feedback
      _showSuccessFeedback();

      // Navigate after success
      await Future.delayed(const Duration(seconds: 2)); // Show success message
      if (context.mounted) {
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
    final isSmallScreen = MediaQuery.of(context).size.width < 600;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AdaptiveAppBar(
        actions: [
          TextButton(
              onPressed: () => _handleSwitchRole(context),
              child: const Text('Switch roles'))
        ],
        title: Text(ref.l((localizations) =>
            localizations.enterbusinessdetails ??
            'Enter your Business Details')),
      ),
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: KeyboardVisibilityBuilder(
        builder: (context, isKeyboardVisible) {
          return AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Consumer(
              builder: (context, ref, child) {
                final store = ref.watch(storeNotifer.notifier);
                final validators = ref.watch(validatorProvider);

                return Center(
                  child: SizedBox(
                    width: isSmallScreen
                        ? double.infinity
                        : _getResponsiveWidth(context),
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            // Business Name Field
                            MyTextfiled(
                              validator: (value) =>
                                  validators.validateBusinessName(value!),
                              color: validators.isNameValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              labelText: ref.l(
                                  (localizations) => localizations.productName),
                              hintText: ref.l(
                                  (localizations) => localizations.productName),
                              onChanged: (value) {
                                if (value.isNotEmpty) {
                                  store.changeBusinessName(
                                      value[0].toUpperCase() +
                                          value.substring(1).toLowerCase());
                                }
                                validators.validateBusinessName(value);
                              },
                              controller: _businessName,
                              focusNode: _nameFocus,
                              autofocus: true,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context)
                                  .requestFocus(_phoneFocus),
                            ),

                            // Phone Field
                            MyTextfiled(
                              maxLength: 11,
                              color: validators.isPhoneValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validateBusinessPhone(value!),
                              labelText: ref.l((localizations) =>
                                  localizations.businessPhone),
                              hintText: ref.l(
                                  (localizations) => localizations.enterPhone),
                              keyboardType: TextInputType.phone,
                              onChanged: (value) {
                                store.changeBusinessPhone(value);
                                validators.validateBusinessPhone(value);
                              },
                              controller: _businessPhone,
                              focusNode: _phoneFocus,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context)
                                  .requestFocus(_addressFocus),
                            ),

                            // Address Field
                            MyTextfiled(
                              validator: (value) =>
                                  validators.validateBusinessAddress(value!),
                              color: validators.isAddressValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              labelText: ref.l((localizations) =>
                                  localizations.businessAddress),
                              hintText: ref.l((localizations) =>
                                  localizations.enterAddress),
                              onChanged: (value) {
                                store.cahangeBusinessAdress(value);
                                validators.validateBusinessAddress(value);
                              },
                              controller: _businessAdress,
                              focusNode: _addressFocus,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context)
                                  .requestFocus(_cityFocus),
                            ),

                            // Category Dropdown
                            const Padding(
                              padding: EdgeInsets.only(
                                  top: 10, bottom: 10, left: 10, right: 10),
                              child: DropDown(),
                            ),

                            // City Field
                            MyTextfiled(
                              color: validators.isCityValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validateBusinessCity(value!),
                              labelText:
                                  ref.l((localizations) => localizations.city),
                              hintText: ref.l(
                                  (localizations) => localizations.enterCity),
                              onChanged: (value) {
                                store.changeCity(value);
                                validators.validateBusinessCity(value);
                              },
                              controller: _city,
                              focusNode: _cityFocus,
                              textInputAction: TextInputAction.next,
                              onFieldSubmitted: (_) => FocusScope.of(context)
                                  .requestFocus(_hoursFocus),
                            ),

                            // Working Hours Field
                            MyTextfiled(
                              color: validators.isHoursValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validateWorkingHours(value!),
                              labelText: ref.l((localizations) =>
                                  localizations.workingHours),
                              hintText: ref.l(
                                  (localizations) => localizations.enterHours),
                              onChanged: (value) {
                                store.changeWorkingHours(value);
                                validators.validateWorkingHours(value);
                              },
                              controller: _workingHours,
                              focusNode: _hoursFocus,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) =>
                                  FocusScope.of(context).unfocus(),
                            ),

                            const SizedBox(height: 6),

                            // Photo Upload Section
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: _hasPhotoUploaded
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).dividerColor,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        _hasPhotoUploaded
                                            ? Icons.check_circle
                                            : Icons.photo_camera,
                                        color: _hasPhotoUploaded
                                            ? Theme.of(context)
                                                .colorScheme
                                                .secondary
                                            : Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withValues(alpha: 0.5),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Business Photo ${_hasPhotoUploaded ? '(Uploaded)' : '(Required)'}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: _hasPhotoUploaded
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .secondary
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .onSurface
                                                  .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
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
                                      final validators =
                                          ref.read(validatorProvider);
                                      validators.validateBusinessName(
                                          _businessName.text);
                                      validators.validateBusinessPhone(
                                          _businessPhone.text);
                                      validators.validateBusinessAddress(
                                          _businessAdress.text);
                                      validators
                                          .validateBusinessCity(_city.text);
                                      validators.validateWorkingHours(
                                          _workingHours.text);
                                    },
                                    onUploadSuccess: (String url) {
                                      _photoUrl = url;
                                    },
                                    maxFileSizeMB: 10.0,
                                    allowedExtensions: const [
                                      'jpg',
                                      'jpeg',
                                      'png',
                                      'gif'
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Submit Button
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: CloudButton(
                                margin: const EdgeInsets.all(15),
                                isPrimary: true,
                                name: _isSubmitting ? 'Saving...' : 'Confirm',
                                onPressed: _isSubmitting
                                    ? null
                                    : () => _handleSubmit(
                                        store, context, validators),
                              ),
                            ),

                            // Form Status Indicator
                            if (!_isFormValid(validators))
                              Container(
                                margin: const EdgeInsets.all(16),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.1),
                                  border: Border.all(color: Colors.orange),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline,
                                        color: Colors.orange),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _getValidationErrorMessage(validators),
                                        style: const TextStyle(
                                            color: Colors.orange),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  // Widget _buildHeader() {
  // return Center(
  // child: Padding(
  // padding: const EdgeInsets.all(15.0),
  // child: Text(
  // 'Enter your Business Details',
  // style: headingSmall.copyWith(
  // color: Theme.of(context).colorScheme.onSurface,
  // ),
  // ),
  // ),
  // );
  // }

  double _getResponsiveWidth(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return ResponsiveValue(
      context,
      defaultValue: 500.0,
      conditionalValues: [
        Condition.smallerThan(
          name: DESKTOP,
          value: size.width,
        ),
      ],
    ).value;
  }

  Widget _buildAppBar(BuildContext context) {
    return SliverAppBar(
      backgroundColor: Theme.of(context).colorScheme.surface,
      elevation: 0,
      pinned: true,
      expandedHeight: 50,
    );
  }
}
