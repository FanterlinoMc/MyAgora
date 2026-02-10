import 'package:Myagoraz/Data/fire_store_streams.dart';
import 'package:Myagoraz/Models/store.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../Data/firestore_service.dart';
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

      final store = ref.read(storeNotifer.notifier);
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
    });
  }

  void _populateFromModel(
      StoreModel model, StoreProvider store, ValidatorProvider validators) {
    setState(() {
      _nameController.text = model.businessName;
      _phoneController.text = model.businessPhone;
      _addressController.text = model.businesaddress;
      _cityController.text = model.city;
      _hoursController.text = model.workingHours;
      _webController.text = model.businessEmail;
      _finalMediaUrl = model.photoUrl;
      _hasMediaSelected = model.photoUrl.isNotEmpty;
    });

    // Update Provider
    store.changeBusinessName(model.businessName);
    store.changeBusinessPhone(model.businessPhone);
    store.cahangeBusinessAdress(model.businesaddress);
    store.changeCity(model.city);
    store.changeWorkingHours(model.workingHours);
    store.changeBusinessEmail(model.businessEmail);
    store.changeCategorise(model.categories);
    ref.read(selectedCategoryProvider.notifier).state = model.categories;
    if (model.photoUrl.isNotEmpty) store.upoadPhoto(model.photoUrl);

    // Warm up validators
    _syncAllToValidators(validators);
  }

  void _populateFromSnapshot(DocumentSnapshot snapshot, StoreProvider store,
      ValidatorProvider validators) {
    final data = snapshot.data() as Map<String, dynamic>? ?? {};
    setState(() {
      _nameController.text = data['businessName'] ?? '';
      _phoneController.text = data['businessPhone'] ?? '';
      _addressController.text = data['businesaddress'] ?? '';
      _cityController.text = data['city'] ?? '';
      _hoursController.text = data['workingHours'] ?? '';
      _webController.text = data['businessEmail'] ?? '';
      _finalMediaUrl = data['photoUrl'] ?? '';
      _hasMediaSelected = (_finalMediaUrl ?? '').isNotEmpty;
    });

    store.changeBusinessName(_nameController.text);
    store.changeBusinessPhone(_phoneController.text);
    store.cahangeBusinessAdress(_addressController.text);
    store.changeCity(_cityController.text);
    store.changeWorkingHours(_hoursController.text);
    store.changeBusinessEmail(_webController.text);
    store.changeCategorise(data['categories'] ?? '');
    ref.read(selectedCategoryProvider.notifier).state = data['categories'];
    if (_hasMediaSelected) store.upoadPhoto(_finalMediaUrl!);

    _syncAllToValidators(validators);
  }

  void _syncAllToValidators(ValidatorProvider validators) {
    validators.validateBusinessName(_nameController.text);
    validators.validateBusinessPhone(_phoneController.text);
    validators.validateBusinessAddress(_addressController.text);
    validators.validateBusinessCity(_cityController.text);
    validators.validateWorkingHours(_hoursController.text);
    validators.validateBusinessEmail(_webController.text);
  }

  // --- Form Logic ---

  Future<void> _handleProcess() async {
    final store = ref.read(storeNotifer.notifier);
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

    if (!_hasMediaSelected) {
      _showErrorFeedback(ref.l((l) => l.pleaseSelectPhoto));
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // 2. Media Upload
      if (_cachedMediaPath != null) {
        _updateStatus(ref.l((l) => l.uploadingIdentity));
        await _uploadMedia(store);
      }

      // 3. Location Acquisition
      _updateStatus(ref.l((l) => l.pinpointingLocation));
      await store.getLocationPro();

      // 4. Persistence
      _updateStatus(widget.isOnboarding
          ? ref.l((l) => l.launchingStore)
          : ref.l((l) => l.synchronizingUpdates));
      await store.saveUserBusiness();

      // 5. Completion
      _onSuccess();
    } catch (e) {
      AppLogger.debug('Setup Error: $e');
      _showErrorFeedback(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _syncControllerToStore(StoreProvider store) {
    store.changeBusinessName(_nameController.text);
    store.changeBusinessPhone(_phoneController.text);
    store.cahangeBusinessAdress(_addressController.text);
    store.changeCity(_cityController.text);
    store.changeWorkingHours(_hoursController.text);
    store.changeBusinessEmail(_webController.text);
  }

  Future<void> _uploadMedia(StoreProvider store) async {
    final url = await MediaUploaderHelper.uploadToFirebaseStorage(
      localPath: _cachedMediaPath!,
      fileName: _cachedFileName!,
      storageFolder: 'business',
      isVideo: _isVideo,
      onProgress: (p) => setState(() => _uploadProgress = p),
    );

    if (url.isEmpty) throw Exception(ref.l((l) => l.identityUploadFailed));

    _finalMediaUrl = url;
    store.upoadPhoto(url);

    // Clear cache
    await MediaUploaderHelper.clearCache(_cachedMediaPath!);
  }

  void _onSuccess() async {
    _showSuccessFeedback();

    // Reset media uploader state by changing key
    setState(() {
      _mediaUploaderKey++;
      _cachedMediaPath = null;
      _cachedFileName = null;
      _hasMediaSelected = false;
      _uploadProgress = 0.0;
    });

    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      if (widget.onComplete != null) {
        widget.onComplete!();
      } else {
        context.go('/ProductType');
      }
    }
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
                  final store = ref.watch(storeNotifer.notifier);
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
      StoreProvider store, ValidatorProvider validators, ColorScheme cs) {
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

  Widget _buildProgressBar(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          LinearProgressIndicator(
            value: _uploadProgress > 0 ? _uploadProgress / 100 : null,
            backgroundColor: cs.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            minHeight: 8,
          ),
          const SizedBox(height: 12),
          Text(_currentStepStatus,
              style: labelLarge.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5)),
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
      onPressed: _handleProcess,
    );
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
              final uid = FirebaseAuth.instance.currentUser?.uid;
              if (uid == null) {
                // Should not happen if authenticated, but safety check
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Error: User not found')),
                );
                return;
              }

              final changeUserNotifier = ref.read(isChangeUserNotifer);
              await changeUserNotifier.chageUser(false);
              await changeUserNotifier.changeUserid(uid);
              await changeUserNotifier.saveChanageUser();

              // Rely on stream updates, but go('/') enforces re-evaluation at root if needed
              if (mounted) context.go('/');
            },
            child: Text(ref.l((l) => l.switch_text)),
          ),
        ],
      ),
    );
  }
}
