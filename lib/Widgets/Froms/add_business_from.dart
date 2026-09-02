import 'package:myagoraz/helpers/streams_providers.dart'
    hide selectedCategoryProvider;
import 'package:myagoraz/Models/store.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

// import '../../Data/firestore_service.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../providers/validator_provider.dart';
import '../../providers/store_porvider.dart';
import '../button.dart';
import '../drop_down.dart';
import '../text_filed.dart';
import '../text_styles.dart';
import '../../helpers/snackbar_helper.dart';
import '../../systems/providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/auth_user_state.dart';

enum _LocationUiState {
  idle,
  loading,
  success,
  permissionDenied,
  permissionDeniedForever,
  servicesDisabled,
  error,
}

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
  // --- Controllers & FocusNodes ---
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _hoursController = TextEditingController();
  final _webController = TextEditingController();

  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _cityFocus = FocusNode();
  final _hoursFocus = FocusNode();

  // --- Form State ---
  bool _isProcessing = false;
  String _currentStepStatus = '';
  double _uploadProgress = 0.0;

  // Media State
  String? _cachedMediaPath;
  String? _cachedFileName;
  bool _isVideo = false;
  bool _hasMediaSelected = false;
  String? _finalMediaUrl;
  int _mediaUploaderKey = 0;
  bool _hasCompletedNavigation = false;
  _LocationUiState _locationUiState = _LocationUiState.idle;
  String _locationStatusMessage = '';
  bool _isResolvingLocation = false;

  @override
  void initState() {
    super.initState();
    _setupInitialData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _hoursController.dispose();
    _webController.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _cityFocus.dispose();
    _hoursFocus.dispose();
    super.dispose();
  }

  // --- Initialization Logic ---

  void _setupInitialData() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final store = ref.read(storeNotifer);
      final validators = ref.read(validatorProvider);

      if (widget.storeModel != null) {
        _populateFromModel(widget.storeModel!, store, validators);
      } else if (widget.storeInfo != null) {
        _populateFromSnapshot(widget.storeInfo!, store, validators);
      }

      // Initial validation reset to clear any stale state
      if (widget.storeModel == null && widget.storeInfo == null) {
        validators.reset();
      }

      _syncLocationUi(store);
    });
  }

  void _populateFromModel(
      StoreModel model, StoreManager store, ValidatorProvider validators) {
    setState(() {
      _nameController.text = model.businessName;
      _phoneController.text = model.phone;
      _addressController.text = model.address;
      _cityController.text = model.city;
      _hoursController.text = model.workingHours;
      _webController.text = model.email;
      _finalMediaUrl = model.photoUrl;
      _hasMediaSelected = model.photoUrl.isNotEmpty;
    });

    // Update Provider
    store.changeBusinessName(model.businessName);
    store.changeBusinessPhone(model.phone);
    store.cahangeBusinessAdress(model.address);
    store.changeCity(model.city);
    store.changeWorkingHours(model.workingHours);
    store.changeBusinessEmail(model.email);
    store.changeCategorise(model.categories);
    store.updateLocation(model.latitude, model.longitude);
    ref.read(selectedCategoryProvider.notifier).state = model.categories;
    if (model.photoUrl.isNotEmpty) store.upoadPhoto(model.photoUrl);

    // Warm up validators
    _syncAllToValidators(validators);
    _syncLocationUi(store);
  }

  void _populateFromSnapshot(DocumentSnapshot snapshot, StoreManager store,
      ValidatorProvider validators) {
    final data = snapshot.data() as Map<String, dynamic>? ?? {};
    setState(() {
      _nameController.text =
          data['business_name'] ?? data['businessName'] ?? '';
      _phoneController.text = data['phone'] ?? data['businessPhone'] ?? '';
      _addressController.text = data['address'] ?? data['businesaddress'] ?? '';
      _cityController.text = data['city'] ?? '';
      _hoursController.text = data['workingHours'] ?? '';
      _webController.text = data['email'] ?? data['businessEmail'] ?? '';
      _finalMediaUrl = data['photo_url'] ?? data['photoUrl'] ?? '';
      _hasMediaSelected = (_finalMediaUrl ?? '').isNotEmpty;
    });

    store.changeBusinessName(_nameController.text);
    store.changeBusinessPhone(_phoneController.text);
    store.cahangeBusinessAdress(_addressController.text);
    store.changeCity(_cityController.text);
    store.changeWorkingHours(_hoursController.text);
    store.changeBusinessEmail(_webController.text);
    final latitude = (data['latitude'] as num?)?.toDouble() ?? 0.0;
    final longitude = (data['longitude'] as num?)?.toDouble() ?? 0.0;
    store.updateLocation(latitude, longitude);

    final category = data['category'] ?? data['categories'] ?? '';
    store.changeCategory(category);
    ref.read(selectedCategoryProvider.notifier).state = category;

    if (_hasMediaSelected) store.upoadPhoto(_finalMediaUrl!);

    _syncAllToValidators(validators);
    _syncLocationUi(store);
  }

  void _syncAllToValidators(ValidatorProvider validators) {
    validators.validateBusinessName(_nameController.text);
    validators.validateBusinessPhone(_phoneController.text);
    validators.validateBusinessAddress(_addressController.text);
    validators.validateBusinessCity(_cityController.text);
    validators.validateWorkingHours(_hoursController.text);
    validators.validateBusinessEmail(_webController.text);
  }

  void _syncLocationUi(StoreManager store) {
    if (!mounted) return;

    if (store.hasValidCoordinates) {
      setState(() {
        _locationUiState = _LocationUiState.success;
        _locationStatusMessage =
            'Location ready (${store.latitude.toStringAsFixed(5)}, ${store.longitude.toStringAsFixed(5)})';
      });
      return;
    }

    setState(() {
      _locationUiState = _LocationUiState.idle;
      _locationStatusMessage = ref.l((l) => l.useCurrentLocation);
    });
  }

  void _setLocationUiState(
    _LocationUiState state,
    String message,
  ) {
    if (!mounted) return;

    setState(() {
      _locationUiState = state;
      _locationStatusMessage = message;
      _isResolvingLocation = state == _LocationUiState.loading;
    });
  }

  bool get _locationNeedsManualRetry {
    return _locationUiState == _LocationUiState.permissionDenied ||
        _locationUiState == _LocationUiState.permissionDeniedForever ||
        _locationUiState == _LocationUiState.servicesDisabled ||
        _locationUiState == _LocationUiState.error;
  }

  Future<bool> _ensureLocationReady(
    StoreManager store, {
    bool explicitRetry = false,
  }) async {
    if (_isResolvingLocation) {
      return false;
    }

    if (!explicitRetry && store.hasValidCoordinates) {
      _syncLocationUi(store);
      return true;
    }

    if (!explicitRetry && _locationNeedsManualRetry) {
      _showErrorFeedback(_locationStatusMessage);
      return false;
    }

    final previousState = _locationUiState;
    final shouldPromptSystemFlow =
        explicitRetry || previousState == _LocationUiState.idle;

    _setLocationUiState(
      _LocationUiState.loading,
      ref.l((l) => l.gettingCurrentLocation),
    );

    final result = await store.resolveCurrentLocation(
      forceRefresh: explicitRetry,
      allowPermissionRequest: shouldPromptSystemFlow,
      allowServiceActivation: shouldPromptSystemFlow,
    );

    switch (result.status) {
      case StoreLocationResolutionStatus.success:
        _setLocationUiState(
          _LocationUiState.success,
          '${ref.l((l) => l.selectedLocation)}: '
          '${result.latitude?.toStringAsFixed(5) ?? '--'}, '
          '${result.longitude?.toStringAsFixed(5) ?? '--'}',
        );
        return true;
      case StoreLocationResolutionStatus.permissionDenied:
        _setLocationUiState(
          _LocationUiState.permissionDenied,
          'Location permission was denied. Allow access and tap retry.',
        );
        return false;
      case StoreLocationResolutionStatus.permissionDeniedForever:
        _setLocationUiState(
          _LocationUiState.permissionDeniedForever,
          'Location permission is blocked for this app. Open settings to continue.',
        );
        return false;
      case StoreLocationResolutionStatus.servicesDisabled:
        _setLocationUiState(
          _LocationUiState.servicesDisabled,
          'Location services are turned off. Turn them on and retry.',
        );
        return false;
      case StoreLocationResolutionStatus.unavailable:
        _setLocationUiState(
          _LocationUiState.error,
          result.message,
        );
        return false;
      case StoreLocationResolutionStatus.error:
        _setLocationUiState(
          _LocationUiState.error,
          result.message,
        );
        return false;
    }
  }

  Future<void> _openLocationSettings() async {
    final opened = await openAppSettings();
    if (!opened && mounted) {
      _showErrorFeedback(
        'We could not open app settings. Please enable location permission manually.',
      );
    }
  }

  String _buildStoreImageObjectPath(String storeId) {
    final extension = (_cachedFileName ?? 'store.jpg').split('.').last;
    return 'stores/$storeId/store_image.$extension';
  }

  // --- Form Logic ---

  Future<void> _handleProcess() async {
    if (_isProcessing) return;

    final store = ref.read(storeNotifer);
    final validators = ref.read(validatorProvider);

    // 1. Final Sync & Validation
    _updateStatus(ref.l((l) => l.validatingForm));
    _syncControllerToStore(store);

    final currentValues = {
      'name': _nameController.text,
      'phone': _phoneController.text,
      'address': _addressController.text,
      'city': _cityController.text,
      'hours': _hoursController.text,
      'email': _webController.text, // mapped to email validator
    };

    validators.validateAll(currentValues);

    final isBusinessValid = validators.isNameValid &&
        validators.isPhoneValid &&
        validators.isAddressValid &&
        validators.isCityValid &&
        validators.isHoursValid &&
        validators.isEmailValid;

    if (!isBusinessValid) {
      _showErrorFeedback(_getValidationError(validators));
      return;
    }

    final selectedCategory = ref.read(selectedCategoryProvider);
    if (selectedCategory == null || selectedCategory.trim().isEmpty) {
      _showErrorFeedback(
          'Please choose a business category before continuing.');
      return;
    }

    if (!_hasMediaSelected) {
      _showErrorFeedback(ref.l((l) => l.pleaseSelectPhoto));
      return;
    }

    setState(() {
      _isProcessing = true;
      _uploadProgress = 0.08;
    });

    String? createdStoreId;
    bool createdStoreInThisAttempt = false;
    String? uploadedObjectPath;

    try {
      // 2. Location Acquisition
      _updateStatus(ref.l((l) => l.pinpointingLocation));
      setState(() => _uploadProgress = 0.22);
      final locationResolved = await _ensureLocationReady(store);
      if (!locationResolved && !store.hasValidCoordinates) {
        throw Exception(
          _locationStatusMessage,
        );
      }

      // 3. Store Draft Persistence
      _updateStatus(widget.isOnboarding
          ? 'Preparing your store profile...'
          : 'Saving your store updates...');
      setState(() => _uploadProgress = 0.4);
      final saveResult = await store.saveStoreDraft(
        photoUrl: _cachedMediaPath == null
            ? (_finalMediaUrl ?? store.photoUrl)
            : null,
      );
      createdStoreId = saveResult.store.id;
      createdStoreInThisAttempt = saveResult.created;

      // 4. Deferred Media Upload
      if (_cachedMediaPath != null && _cachedFileName != null) {
        uploadedObjectPath = _buildStoreImageObjectPath(saveResult.store.id);
        _updateStatus(ref.l((l) => l.uploadingIdentity));
        await _uploadMedia(
          store: store,
          storeId: saveResult.store.id,
          objectPath: uploadedObjectPath,
        );
        setState(() => _uploadProgress = 0.82);
      } else {
        setState(() => _uploadProgress = 0.82);
      }

      // 5. Auth/Profile refresh
      _updateStatus(widget.isOnboarding
          ? ref.l((l) => l.launchingStore)
          : ref.l((l) => l.synchronizingUpdates));
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) {
        throw Exception('User authentication lost. Please sign in again.');
      }

      final refreshedProfile =
          await ref.refresh(authUserProfileProvider(userId).future);
      ref.invalidate(authUserStateProvider);

      if (refreshedProfile.role != 'store_owner' ||
          !refreshedProfile.hasStoreProfile) {
        throw Exception(
          'Your store was saved, but we could not confirm onboarding state. Please try again.',
        );
      }

      // 6. Completion
      setState(() => _uploadProgress = 1.0);
      await _onSuccess();
    } catch (e) {
      if (uploadedObjectPath != null && createdStoreInThisAttempt) {
        try {
          await MediaUploaderHelper.deleteFromSupabaseStorage(
            bucketName: 'store-images',
            objectPath: uploadedObjectPath,
          );
        } catch (_) {}
      }

      if (createdStoreInThisAttempt && createdStoreId != null) {
        try {
          await store.deleteStoreById(createdStoreId);
        } catch (_) {}
      }

      AppLogger.debug('Setup Error: $e');
      _showErrorFeedback(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _syncControllerToStore(StoreManager store) {
    store.changeBusinessName(_nameController.text);
    store.changeBusinessPhone(_phoneController.text);
    store.cahangeBusinessAdress(_addressController.text);
    store.changeCity(_cityController.text);
    store.changeWorkingHours(_hoursController.text);
    store.changeBusinessEmail(_webController.text);
  }

  Future<void> _uploadMedia({
    required StoreManager store,
    required String storeId,
    required String objectPath,
  }) async {
    final url = await MediaUploaderHelper.uploadToSupabaseStorage(
      localPath: _cachedMediaPath!,
      fileName: _cachedFileName!,
      bucketName: 'store-images',
      objectPath: objectPath,
      upsert: true,
      onProgress: (p) {
        if (!mounted) return;
        final normalized = (p.clamp(0, 100)) / 100;
        setState(() => _uploadProgress = 0.45 + (normalized * 0.35));
      },
    );

    if (url.isEmpty) throw Exception(ref.l((l) => l.identityUploadFailed));

    _finalMediaUrl = url;
    store.upoadPhoto(url);
    await store.updateStorePhoto(
      storeId: storeId,
      photoUrl: url,
    );

    // Clear cache
    await MediaUploaderHelper.clearCache(_cachedMediaPath!);
  }

  Future<void> _onSuccess() async {
    _showSuccessFeedback();

    // Reset media uploader state by changing key
    setState(() {
      _mediaUploaderKey++;
      _cachedMediaPath = null;
      _cachedFileName = null;
      _hasMediaSelected = false;
      _uploadProgress = 0.0;
    });

    await _navigateAfterSuccessfulSetup();
  }

  // --- Helper UI Methods ---

  void _updateStatus(String status) {
    if (mounted) setState(() => _currentStepStatus = status);
  }

  String _getValidationError(ValidatorProvider validators) {
    if (!validators.isNameValid) return ref.l((l) => l.invalidBusinessName);
    if (!validators.isPhoneValid) return ref.l((l) => l.invalidPhoneFormat);
    if (!validators.isAddressValid)
      return ref.l((l) => l.pleaseProvideFullAddress);
    if (!validators.isCityValid) return ref.l((l) => l.cityNameTooShort);
    if (!validators.isHoursValid)
      return ref.l((l) => l.workingHoursFormatIncorrect);
    if (!validators.isEmailValid) return ref.l((l) => l.invalidEmailWebsite);
    return ref.l((l) => l.correctHighlightedErrors);
  }

  void _showErrorFeedback(String message) {
    SnackBarHelper.error(context, message);
  }

  void _showSuccessFeedback() {
    SnackBarHelper.success(
      context,
      widget.isOnboarding
          ? ref.l((l) => l.successStoreLaunched)
          : ref.l((l) => l.storeUpdatedSuccessfully),
    );
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthUserState>>(authUserStateProvider,
        (previous, next) {
      if (!widget.isOnboarding || _hasCompletedNavigation) return;

      next.whenData((resolved) {
        final profile = resolved.profile;
        if (resolved.user != null &&
            !resolved.isLoading &&
            profile != null &&
            profile.role == 'store_owner' &&
            profile.hasStoreProfile) {
          Future.microtask(() async {
            if (!mounted || _hasCompletedNavigation) return;
            await _navigateAfterSuccessfulSetup();
          });
        }
      });
    });

    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: widget.isOnboarding
          ? AppBar(
              automaticallyImplyLeading: false,
              backgroundColor: Colors.transparent,
              elevation: 0,
              title: Column(
                children: [
                  Text(
                    ref.l((l) => l.step2of2 ?? 'Step 2 of 2'),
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
      body: KeyboardVisibilityBuilder(builder: (context, isVisible) {
        return SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 550),
                child: Consumer(builder: (context, ref, _) {
                  final store = ref.watch(storeNotifer);
                  final validators = ref.watch(validatorProvider);

                  return Column(
                    children: [
                      _buildHeader(cs),
                      const SizedBox(height: 48),
                      _buildFormCard(store, validators, cs),
                      const SizedBox(height: 32),
                      _buildSubmitButton(cs),
                      if (widget.isOnboarding) _buildRoleSwitch(cs),
                    ],
                  );
                }),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Column(
      children: [
        Text(
          widget.isOnboarding
              ? ref.l((l) => l.digitalIdentity)
              : ref.l((l) => l.updateStore),
          style: headingLarge.copyWith(
              fontWeight: FontWeight.w900, color: Colors.white, fontSize: 34),
        ),
        const SizedBox(height: 8),
        Text(
          widget.isOnboarding
              ? ref.l((l) => l.setupStorefrontMinutes)
              : ref.l((l) => l.synchronizingUpdates),
          style: bodyMedium.copyWith(color: Colors.white.withOpacity(0.7)),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildFormCard(
      StoreManager store, ValidatorProvider validators, ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isProcessing) _buildProgressBar(cs),
          _buildField(
            controller: _nameController,
            focusNode: _nameFocus,
            label: ref.l((l) => l.businessIdentity),
            hint: ref.l((l) => l.businessNameExample),
            icon: Icons.storefront_rounded,
            validator: (v) => validators.validateBusinessName(v!),
            onChanged: (v) {
              if (v.isNotEmpty) {
                store.changeBusinessName(
                    v[0].toUpperCase() + v.substring(1).toLowerCase());
              }
              validators.validateBusinessName(v);
            },
          ),
          _buildField(
            controller: _phoneController,
            focusNode: _phoneFocus,
            label: ref.l((l) => l.storeContact),
            hint: '+1 800 123 4567',
            icon: Icons.phone_iphone_rounded,
            type: TextInputType.phone,
            onChanged: (v) {
              store.changeBusinessPhone(v);
              validators.validateBusinessPhone(v);
            },
          ),
          _buildField(
            controller: _webController,
            label: ref.l((l) => l.emailWebAddress),
            hint: 'contact@store.com',
            icon: Icons.alternate_email_rounded,
            type: TextInputType.emailAddress,
            onChanged: (v) {
              store.changeBusinessEmail(v);
              validators.validateBusinessEmail(v);
            },
          ),
          _buildField(
            controller: _addressController,
            focusNode: _addressFocus,
            label: ref.l((l) => l.physicalLocation),
            hint: ref.l((l) => l.addressHint),
            icon: Icons.map_rounded,
            onChanged: (v) {
              store.cahangeBusinessAdress(v);
              validators.validateBusinessAddress(v);
            },
          ),
          _buildLocationSection(store, cs),
          const DropDown(),
          _buildField(
            controller: _cityController,
            focusNode: _cityFocus,
            label: ref.l((l) => l.cityServiceArea),
            hint: ref.l((l) => l.enterCity),
            icon: Icons.location_city_rounded,
            onChanged: (v) {
              store.changeCity(v);
              validators.validateBusinessCity(v);
            },
          ),
          _buildField(
            controller: _hoursController,
            focusNode: _hoursFocus,
            label: ref.l((l) => l.operatingHours),
            hint: ref.l((l) => l.enterHours),
            icon: Icons.timer_rounded,
            onChanged: (v) {
              store.changeWorkingHours(v);
              validators.validateWorkingHours(v);
            },
          ),
          const SizedBox(height: 24),
          _buildMediaSection(cs),
        ],
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    FocusNode? focusNode,
    TextInputType type = TextInputType.text,
    String? Function(String?)? validator,
    required Function(String) onChanged,
  }) {
    return MyTextfiled(
      controller: controller,
      focusNode: focusNode,
      labelText: label,
      hintText: hint,
      prefixIcon: icon,
      keyboardType: type,
      validator: validator,
      onChanged: onChanged,
    );
  }

  Widget _buildLocationSection(StoreManager store, ColorScheme cs) {
    final isSuccess = _locationUiState == _LocationUiState.success;
    final isError = _locationUiState == _LocationUiState.permissionDenied ||
        _locationUiState == _LocationUiState.permissionDeniedForever ||
        _locationUiState == _LocationUiState.servicesDisabled ||
        _locationUiState == _LocationUiState.error;

    final borderColor = isSuccess
        ? Colors.green.withOpacity(0.45)
        : isError
            ? cs.error.withOpacity(0.35)
            : cs.outlineVariant.withOpacity(0.5);

    final backgroundColor = isSuccess
        ? Colors.green.withOpacity(0.08)
        : isError
            ? cs.error.withOpacity(0.06)
            : cs.surfaceVariant.withOpacity(0.18);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_isResolvingLocation)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.primary,
                  ),
                )
              else
                Icon(
                  _locationIcon,
                  size: 20,
                  color: isSuccess
                      ? Colors.green
                      : isError
                          ? cs.error
                          : cs.primary,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  ref.l((l) => l.storeLocation),
                  style: labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onSurface,
                  ),
                ),
              ),
              if (store.hasValidCoordinates)
                Text(
                  'Required',
                  style: bodySmall.copyWith(
                    color: cs.onSurface.withOpacity(0.6),
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _locationStatusMessage.isEmpty
                ? ref.l((l) => l.useCurrentLocation)
                : _locationStatusMessage,
            style: bodyMedium.copyWith(
              color: isError ? cs.error : cs.onSurface.withOpacity(0.78),
              height: 1.4,
            ),
          ),
          if (store.hasValidCoordinates) ...[
            const SizedBox(height: 8),
            Text(
              '${store.latitude.toStringAsFixed(5)}, ${store.longitude.toStringAsFixed(5)}',
              style: bodySmall.copyWith(
                color: cs.onSurface.withOpacity(0.6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _isResolvingLocation
                    ? null
                    : () => _ensureLocationReady(store, explicitRetry: true),
                icon: Icon(
                  isSuccess ? Icons.refresh_rounded : Icons.my_location_rounded,
                ),
                label: Text(
                  isSuccess
                      ? 'Update location'
                      : _locationUiState == _LocationUiState.servicesDisabled
                          ? 'Enable location'
                          : _locationUiState ==
                                  _LocationUiState.permissionDenied
                              ? 'Retry permission'
                              : ref.l((l) => l.useCurrentLocation),
                ),
              ),
              if (_locationUiState == _LocationUiState.permissionDeniedForever)
                OutlinedButton.icon(
                  onPressed: _openLocationSettings,
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('Open settings'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  IconData get _locationIcon {
    switch (_locationUiState) {
      case _LocationUiState.success:
        return Icons.location_on_rounded;
      case _LocationUiState.permissionDenied:
      case _LocationUiState.permissionDeniedForever:
        return Icons.location_off_rounded;
      case _LocationUiState.servicesDisabled:
        return Icons.location_disabled_rounded;
      case _LocationUiState.error:
        return Icons.error_outline_rounded;
      case _LocationUiState.loading:
        return Icons.my_location_rounded;
      case _LocationUiState.idle:
        return Icons.my_location_rounded;
    }
  }

  Widget _buildProgressBar(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: _uploadProgress > 0 ? _uploadProgress : null,
            backgroundColor: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            minHeight: 8,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(_currentStepStatus,
                    style: labelLarge.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5)),
              ),
              if (_uploadProgress > 0)
                Text(
                  '${(_uploadProgress * 100).toInt()}%',
                  style: labelLarge.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMediaSection(ColorScheme cs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: _hasMediaSelected
                ? cs.primary.withOpacity(0.3)
                : cs.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(_hasMediaSelected ? Icons.check_circle : Icons.add_a_photo,
                  color:
                      _hasMediaSelected ? Colors.green : cs.onSurfaceVariant),
              const SizedBox(width: 12),
              Text(ref.l((l) => l.storefrontBanner),
                  style: labelLarge.copyWith(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 16),
          MediaUploader(
            key: ValueKey('media_$_mediaUploaderKey'),
            storageFolder: 'business',
            onMediaSelected: (path, name, video) => setState(() {
              _cachedMediaPath = path;
              _cachedFileName = name;
              _isVideo = video;
              _hasMediaSelected = true;
            }),
            onUploadSuccess: (url) => _finalMediaUrl = url,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(ColorScheme cs) {
    return CloudButton(
      name: widget.isOnboarding
          ? ref.l((l) => l.establishStore)
          : ref.l((l) => l.saveUpdates),
      isPrimary: true,
      state:
          _isProcessing ? CloudButtonState.processing : CloudButtonState.idle,
      progress: _isProcessing ? _uploadProgress : null,
      onPressed: _handleProcess,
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

  Widget _buildRoleSwitch(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: TextButton(
        onPressed: () => _handleSwitchRole(context),
        child: Text(ref.l((l) => l.notBusinessOwner),
            style: TextStyle(
                color: cs.onSurface.withOpacity(0.6),
                decoration: TextDecoration.underline)),
      ),
    );
  }

  void _handleSwitchRole(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ref.l((l) => l.switchToShopper)),
        content: Text(ref.l((l) => l.switchToShopperDesc)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ref.l((l) => l.stay))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final uid = ref.read(currentUserIdProvider);
              if (uid == null) {
                // Should not happen if authenticated, but safety check
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Error: User not found')),
                );
                return;
              }

              final success =
                  await ref.read(authProvider.notifier).switchRole(false);

              if (!mounted) return;

              if (!success) {
                SnackBarHelper.error(
                  context,
                  'We could not switch your account right now. Please try again.',
                );
                return;
              }

              context.go(
                Uri(
                  path: '/onboarding/customer-setup',
                  queryParameters: {
                    'refresh': DateTime.now().millisecondsSinceEpoch.toString(),
                  },
                ).toString(),
              );
            },
            child: Text(ref.l((l) => l.switch_text)),
          ),
        ],
      ),
    );
  }
}
