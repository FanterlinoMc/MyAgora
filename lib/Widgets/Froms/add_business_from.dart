// DIRECTION CONTRACT — onboarding, business setup. The step behind 2i/4h's
// "I run a store" card.
//
// THESIS: 2i's store card promises three things — "get discovered through the
//   ranking, post to the feed, and run orders end to end". This is the screen
//   that has to make them true, so it asks for what those need and says,
//   beside each group, which one the group feeds. What it replaced was one
//   unbroken column of eight controls that explained none of them, under a
//   heading ("Digital Identity") that named none of them either.
//
// OWN-WORLD: onboarding is fixed signage in both themes — first run happens
//   before anyone has chosen a theme (see 2i). The onboarding composition
//   therefore paints with the `ink` roles on `AgoraTokens.onboardingCanvas`
//   in light mode too, and never with `colorScheme`. The *other* composition
//   in this file — the same form opened from the business dashboard with
//   `isOnboarding: false` — is a themed page and is left as it was.
//
// HONESTY. Four things here are stated in the terms the code actually uses:
//   · A store with no coordinates has not merely skipped a nicety.
//     `NearMeStore.hasPosition` counts (0,0) as absent, so the store cannot be
//     drawn on screen 1e at all; and checkout answers
//     `checkoutFeeNoStoreLocation` — it cannot price delivery to anybody. The
//     pin panel says both, in those words, and no default centre is invented:
//     a fabricated Cairo centre was deleted from 1e once already.
//   · The category is not a tag. `resolveProductType` maps it to DELIVERY or
//     IN_STORE, which is what decides whether the store sells something that
//     travels to an address or something a customer comes to. So the chooser
//     is grouped by that consequence instead of sorted alphabetically, and it
//     says what the grouping means. The *stored* value is still the English
//     token from `store_categories.dart` — `stores.categories` is what every
//     store query and the ranked board's category filter compare against —
//     and only the label is translated, through `localizedCategoryTitle`.
//   · Working hours reach shoppers verbatim (`NearMeStore.hoursLabel`, and 2b
//     for the same reason): the column is free text validated only for a
//     minimum length. The section says that, rather than implying the app
//     understands the hours it is given.
//   · The photo is the store's cover on its own page and its frontage on the
//     board. It is required because `_handleProcess` refuses without it, not
//     because a form ought to have an upload in it.
//
// WHAT WAS NOT TOUCHED: every piece of the data path. Validation, the
//   category write, the media cache-then-upload-then-rollback sequence, the
//   location state machine, `saveStoreDraft`, the profile refresh and its
//   store_owner assertion, `onComplete`, and the role switch are the same code
//   in the same order. Two behavioural repairs are called out at their sites:
//   the location panel's "Required" marker was inverted, and a removed photo
//   was not reported back to this form at all.
//
// WIDTHS THIS WAS BUILT AGAINST. The frame owns the page padding; this column
//   owns its cap, and the cap is written so it is correct whether or not the
//   frame caps the child as well — a `ConstrainedBox` that is handed less than
//   its maximum does nothing.
//   1440: frame splits 520 panel + 920 form side, less 2×64 pad = 792 → this
//     column caps at 460. Field text measure 460 − 2×12 = 436.
//   1272: form side 752 − 128 = 624 → 460.
//   1024: form side 504 − 128 = 376 → 376, under the cap.
//   900: the panel becomes a band, form width 900 − 128 = 772 → 460.
//   899: the frame's stacked (2i) treatment at 22 pad hands this 855. The cap
//     is the only thing between an owner and an 855-wide single-line input, so
//     it matters most here. Left-aligned, not centred: a 460 column centred
//     under a full-width heading reads as a floating card.
//   424: 380. 320: 276, and inside a panel's 18 pad, 240.
//   At 240 every row is either an `Expanded` against fixed boxes (the pin
//     panel's header), a `Wrap` (its buttons, and the category chips), or a
//     field, whose text simply wraps. A category chip cannot exceed the line
//     it sits on: `Wrap` hands a child the full column width, so the longest
//     label — "Event Planning & Services", about 155px at 12.5, and about
//     248px in Arabic at a 1.6 text scale — takes a second line inside the
//     chip rather than overflowing it.
//   Height: the form runs about 1,100 at 424 against roughly 480 of visible
//     scroll, so it scrolls, and the action never does — it is the frame's
//     pinned footer. The progress bar and the step status live up there with
//     it, so a save started from the bottom of the form stays visible.

import 'package:myagoraz/helpers/streams_providers.dart'
    hide selectedCategoryProvider;
import 'package:myagoraz/Models/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/store_categories.dart';
import '../../core/utils/store_type_resolver.dart' as resolver;
import '../../features/onboarding/onboarding_scaffold.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/validator_provider.dart';
import '../../providers/store_porvider.dart';
import '../button.dart';
import '../design_tokens.dart';
import '../drop_down.dart';
import '../text_filed.dart';
import '../text_styles.dart';
import '../../helpers/snackbar_helper.dart';
import '../../systems/providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/auth_user_state.dart';
import '../../ui/pages/explore/category_theme.dart';

enum _LocationUiState {
  idle,
  loading,
  success,
  permissionDenied,
  permissionDeniedForever,
  servicesDisabled,
  error,
}

/// The onboarding panels — the pin and the photo — are "pad 18 r18", the same
/// box 4c gives a desktop step card. A field's own radius is [AgoraTokens.r11],
/// which is what keeps a control inside a panel readable as the smaller thing.
const double _panelPad = AgoraTokens.s18;
const double _panelRadius = AgoraTokens.r18;

/// Gap between two controls inside one group, and between a group's heading and
/// its first control. 10 is the gap 2e puts between two checkout fields.
const double _controlGap = AgoraTokens.s10;

/// Field content padding, matching `CheckoutTextField`.
const double _fieldPadHorizontal = 12;
const double _fieldPadVertical = 12;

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

  /// The e-mail field had no node, because nothing moved focus to it. The
  /// onboarding composition chains its fields explicitly — see
  /// [_focusNext] — so it needs one.
  final _webFocus = FocusNode();

  // --- Form State ---
  bool _isProcessing = false;
  String _currentStepStatus = '';
  double _uploadProgress = 0.0;

  /// True once the owner has pressed the primary action at least once.
  ///
  /// Field-level errors are shown only after that. [ValidatorProvider] marks a
  /// field "touched" as a side effect of *validating* it, and this form
  /// validates on every keystroke — so a touched-gated error would put "must
  /// be at least 4 characters" under a name field after the first letter, and
  /// the dashboard composition validates all six fields on mount, before the
  /// owner has typed anything at all. Gating on a submit attempt says the same
  /// thing at the only moment it is useful: the snackbar names one problem, and
  /// this marks all of them.
  bool _submitted = false;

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
    _webFocus.dispose();
    super.dispose();
  }

  /// Localisations for a callback.
  ///
  /// `ref.l` reads through `ref.watch`, which belongs in a build. Outside one
  /// it still returns the right string in riverpod 2.6.1, but it registers a
  /// dependency that the next build immediately closes. `ref.read` is the same
  /// lookup without that.
  AppLocalizations get _callbackL10n =>
      AppLocalizations(ref.read(currentLanguageProvider));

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
            '${_callbackL10n.selectedLocation}: ${_formatCoordinates(store)}';
      });
      return;
    }

    setState(() {
      _locationUiState = _LocationUiState.idle;
      _locationStatusMessage = _callbackL10n.useCurrentLocation;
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

    final l10n = _callbackL10n;

    _setLocationUiState(
      _LocationUiState.loading,
      l10n.gettingCurrentLocation,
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
          '${l10n.selectedLocation}: '
          '${result.latitude?.toStringAsFixed(5) ?? '--'}, '
          '${result.longitude?.toStringAsFixed(5) ?? '--'}',
        );
        return true;
      case StoreLocationResolutionStatus.permissionDenied:
        _setLocationUiState(
          _LocationUiState.permissionDenied,
          l10n.storeSetupPinDenied,
        );
        return false;
      case StoreLocationResolutionStatus.permissionDeniedForever:
        _setLocationUiState(
          _LocationUiState.permissionDeniedForever,
          l10n.storeSetupPinBlocked,
        );
        return false;
      case StoreLocationResolutionStatus.servicesDisabled:
        _setLocationUiState(
          _LocationUiState.servicesDisabled,
          l10n.storeSetupPinServicesOff,
        );
        return false;
      case StoreLocationResolutionStatus.unavailable:
        // `result.message` is the resolver's own sentence — it distinguishes a
        // browser that needs a secure context from a device that could not get
        // a fix, which is worth more to an owner than a generic retry line.
        // It arrives in English; see the report.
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
      _showErrorFeedback(_callbackL10n.storeSetupPinSettingsFailed);
    }
  }

  String _buildStoreImageObjectPath(String storeId) {
    final extension = (_cachedFileName ?? 'store.jpg').split('.').last;
    return 'stores/$storeId/store_image.$extension';
  }

  /// Appends `v=<epoch seconds>` to a freshly uploaded photo URL so the new
  /// picture is not served from a cache keyed on the old one. Applied once, at
  /// upload time, to the value that goes into `stores.photo_url` — never on a
  /// render path, where a fresh stamp per build would defeat the image cache
  /// entirely and flash the tile on every rebuild.
  ///
  /// Uses the existing separator when the URL already carries a query, which
  /// legacy Firebase download URLs (`?alt=media&token=…`) do.
  String _withVersionStamp(String url) {
    if (url.isEmpty) return url;
    final stamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final separator = url.contains('?') ? '&' : '?';
    return '$url${separator}v=$stamp';
  }

  /// "30.04442, 31.23571". Western digits in both languages, like every other
  /// figure in the redesign.
  String _formatCoordinates(StoreManager store) {
    return '${store.latitude.toStringAsFixed(5)}, '
        '${store.longitude.toStringAsFixed(5)}';
  }

  // --- Form Logic ---

  Future<void> _handleProcess() async {
    if (_isProcessing) return;

    final store = ref.read(storeNotifer);
    final validators = ref.read(validatorProvider);
    final l10n = _callbackL10n;

    // 1. Final Sync & Validation
    _updateStatus(l10n.validatingForm);
    if (!_submitted && mounted) setState(() => _submitted = true);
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
      _showErrorFeedback(l10n.storeSetupCategoryMissing);
      return;
    }

    if (!_hasMediaSelected) {
      _showErrorFeedback(l10n.pleaseSelectPhoto);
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
      _updateStatus(l10n.pinpointingLocation);
      setState(() => _uploadProgress = 0.22);
      final locationResolved = await _ensureLocationReady(store);
      if (!locationResolved && !store.hasValidCoordinates) {
        throw Exception(
          _locationStatusMessage,
        );
      }

      // 3. Store Draft Persistence
      _updateStatus(widget.isOnboarding
          ? l10n.storeSetupPreparing
          : l10n.storeSetupSavingUpdates);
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
        _updateStatus(l10n.uploadingIdentity);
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
          ? l10n.launchingStore
          : l10n.synchronizingUpdates);
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) {
        throw Exception(l10n.storeSetupAuthLost);
      }

      final refreshedProfile =
          await ref.refresh(authUserProfileProvider(userId).future);
      ref.invalidate(authUserStateProvider);

      if (refreshedProfile.role != 'store_owner' ||
          !refreshedProfile.hasStoreProfile) {
        throw Exception(l10n.storeSetupConfirmFailed);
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

    if (url.isEmpty) throw Exception(_callbackL10n.identityUploadFailed);

    // The object path is fixed (`stores/<id>/store_image.<ext>`) and uploaded
    // with `upsert: true`, so replacing the picture overwrites the same object
    // and `getPublicUrl` hands back a byte-identical URL. Supabase serves
    // public objects with `max-age=3600` and `CachedNetworkImage` keys its disk
    // cache on the URL string, which outlives that by far — so an owner who
    // changed their photo kept seeing the old one. A version stamp taken once,
    // here, makes the stored URL differ per upload and nowhere else: it is
    // written into the column, so it is stable across reads, rebuilds and
    // `toMap()` round trips, and the image cache is only ever invalidated by an
    // actual new upload. Unknown query parameters are ignored by the storage
    // endpoint.
    final versioned = _withVersionStamp(url);

    _finalMediaUrl = versioned;
    store.upoadPhoto(versioned);
    await store.updateStorePhoto(
      storeId: storeId,
      photoUrl: versioned,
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
    final l10n = _callbackL10n;
    if (!validators.isNameValid) return l10n.invalidBusinessName;
    if (!validators.isPhoneValid) return l10n.invalidPhoneFormat;
    if (!validators.isAddressValid) return l10n.pleaseProvideFullAddress;
    if (!validators.isCityValid) return l10n.cityNameTooShort;
    if (!validators.isHoursValid) return l10n.workingHoursFormatIncorrect;
    if (!validators.isEmailValid) return l10n.invalidEmailWebsite;
    return l10n.correctHighlightedErrors;
  }

  void _showErrorFeedback(String message) {
    SnackBarHelper.error(context, message);
  }

  void _showSuccessFeedback() {
    SnackBarHelper.success(
      context,
      widget.isOnboarding
          ? _callbackL10n.successStoreLaunched
          : _callbackL10n.storeUpdatedSuccessfully,
    );
  }

  /// The field chain in the onboarding composition.
  ///
  /// Explicit rather than `TextInputAction.next`'s tree traversal: the chooser
  /// and the upload tile sit between the text fields and are focusable, so
  /// "next" from the store name would land on a category chip.
  void _focusNext(FocusNode node) {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(node);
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

    return widget.isOnboarding ? _buildOnboarding() : _buildDashboardForm();
  }

  // ── The onboarding composition ─────────────────────────────────────────────

  /// The frame is `OnboardingScaffold`: 4h's value panel beside this form above
  /// [AgoraTokens.webBreakpoint], 2i's stacked treatment below it. It owns the
  /// heading, the step rail and the page padding, and it scrolls [child]
  /// against a pinned [footer] — so nothing here adds a scroll view of its own.
  ///
  /// There is no [OnboardingScaffold.onBack]. Going back means unsaying "I run
  /// a store", which is a role write rather than a pop; the footer's
  /// "Not a business owner?" link is that door, and it is the one the form
  /// already had.
  Widget _buildOnboarding() {
    return OnboardingScaffold(
      title: ref.l((l) => l.storeSetupTitle),
      subtitle: ref.l((l) => l.storeSetupSubtitle),
      stepLabel: ref.l((l) => l.step2of2),
      stepProgress: 1,
      footer: _buildOnboardingFooter(),
      // The frame caps the form column itself above the breakpoint; below it
      // 2i's treatment is full-width at 22 pad, which at 899 would hand this
      // 855 and draw a single-line input across all of it. The cap is correct
      // either way — a ConstrainedBox handed less than its maximum does
      // nothing — and it is the frame's own token, so the two cannot drift.
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AgoraTokens.onboardingFormColumnMax,
          ),
          child: SizedBox(
            width: double.infinity,
            // Scoped so a keystroke rebuilds this column and not the frame:
            // both of these are ChangeNotifiers that fire on every character.
            child: Consumer(
              builder: (context, ref, _) {
                final store = ref.watch(storeNotifer);
                final validators = ref.watch(validatorProvider);
                final selectedCategory = ref.watch(selectedCategoryProvider);
                return _buildOnboardingForm(store, validators, selectedCategory);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOnboardingForm(
    StoreManager store,
    ValidatorProvider validators,
    String? selectedCategory,
  ) {
    String? errorFor(bool isValid, String Function(AppLocalizations) message) {
      if (!_submitted || isValid) return null;
      return ref.l(message);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _StoreSetupSection(
          title: ref.l((l) => l.storeSetupSectionStore),
          note: ref.l((l) => l.storeSetupSectionStoreNote),
          showRule: false,
          children: <Widget>[
            _StoreSetupField(
              controller: _nameController,
              focusNode: _nameFocus,
              label: ref.l((l) => l.storeSetupNameLabel),
              hint: ref.l((l) => l.businessNameExample),
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_addressFocus),
              errorText: errorFor(
                validators.isNameValid,
                (l) => l.invalidBusinessName,
              ),
              onChanged: (v) {
                if (v.isNotEmpty) {
                  store.changeBusinessName(
                      v[0].toUpperCase() + v.substring(1).toLowerCase());
                }
                validators.validateBusinessName(v);
              },
            ),
            _buildCategoryChooser(store, selectedCategory),
            _buildPhotoPanel(),
          ],
        ),
        _StoreSetupSection(
          title: ref.l((l) => l.storeSetupSectionPlace),
          note: ref.l((l) => l.storeSetupSectionPlaceNote),
          children: <Widget>[
            _StoreSetupField(
              controller: _addressController,
              focusNode: _addressFocus,
              label: ref.l((l) => l.physicalLocation),
              hint: ref.l((l) => l.addressHint),
              maxLines: 2,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_cityFocus),
              errorText: errorFor(
                validators.isAddressValid,
                (l) => l.pleaseProvideFullAddress,
              ),
              onChanged: (v) {
                store.cahangeBusinessAdress(v);
                validators.validateBusinessAddress(v);
              },
            ),
            _StoreSetupField(
              controller: _cityController,
              focusNode: _cityFocus,
              label: ref.l((l) => l.cityServiceArea),
              hint: ref.l((l) => l.enterCity),
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_phoneFocus),
              errorText: errorFor(
                validators.isCityValid,
                (l) => l.cityNameTooShort,
              ),
              onChanged: (v) {
                store.changeCity(v);
                validators.validateBusinessCity(v);
              },
            ),
            _buildPinPanel(store),
          ],
        ),
        _StoreSetupSection(
          title: ref.l((l) => l.storeSetupSectionReach),
          note: ref.l((l) => l.storeSetupSectionReachNote),
          children: <Widget>[
            _StoreSetupField(
              controller: _phoneController,
              focusNode: _phoneFocus,
              label: ref.l((l) => l.storeContact),
              hint: ref.l((l) => l.storeSetupPhoneHint),
              helper: ref.l((l) => l.storeSetupOptional),
              keyboardType: TextInputType.phone,
              // A phone number's digits read left to right in both languages,
              // the way they are printed on a shopfront. Same call 2e made.
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_webFocus),
              errorText: errorFor(
                validators.isPhoneValid,
                (l) => l.invalidPhoneFormat,
              ),
              onChanged: (v) {
                store.changeBusinessPhone(v);
                validators.validateBusinessPhone(v);
              },
            ),
            _StoreSetupField(
              controller: _webController,
              focusNode: _webFocus,
              label: ref.l((l) => l.emailWebAddress),
              hint: ref.l((l) => l.storeSetupEmailHint),
              helper: ref.l((l) => l.storeSetupOptional),
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_hoursFocus),
              errorText: errorFor(
                validators.isEmailValid,
                (l) => l.invalidEmailWebsite,
              ),
              onChanged: (v) {
                store.changeBusinessEmail(v);
                validators.validateBusinessEmail(v);
              },
            ),
            _StoreSetupField(
              controller: _hoursController,
              focusNode: _hoursFocus,
              label: ref.l((l) => l.operatingHours),
              hint: ref.l((l) => l.enterHours),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              errorText: errorFor(
                validators.isHoursValid,
                (l) => l.workingHoursFormatIncorrect,
              ),
              onChanged: (v) {
                store.changeWorkingHours(v);
                validators.validateWorkingHours(v);
              },
            ),
          ],
        ),
      ],
    );
  }

  /// The category, grouped by what the category decides.
  ///
  /// The two groups are `deliverableCategories` and `inStoreCategories`
  /// verbatim — the same two lists `resolveProductType` reads to write
  /// `stores.product_type` — so the grouping is not an editorial arrangement of
  /// the options, it *is* the mapping. A stored token that is in neither list
  /// (an older value, or one a migration adds) is shown as a chip in the group
  /// the resolver would put it in, rather than silently appearing unselected.
  Widget _buildCategoryChooser(StoreManager store, String? selectedCategory) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final selected = selectedCategory?.trim() ?? '';

    final delivered = <String>[...deliverableCategories];
    final inStore = <String>[...inStoreCategories];
    if (selected.isNotEmpty &&
        !delivered.contains(selected) &&
        !inStore.contains(selected)) {
      if (resolver.resolveProductType(selected) ==
          resolver.ProductType.inStore) {
        inStore.add(selected);
      } else {
        delivered.add(selected);
      }
    }

    void choose(String token) {
      ref.read(selectedCategoryProvider.notifier).state = token;
      store.changeCategorise(token);
    }

    Widget group(String label, List<String> tokens) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(label),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
          const SizedBox(height: _controlGap),
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              for (final token in tokens)
                _CategoryChip(
                  label: localizedCategoryTitle(l10n, token),
                  isSelected: token == selected,
                  onTap: () => choose(token),
                ),
            ],
          ),
        ],
      );
    }

    final missing = _submitted && selected.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FieldHeading(
          label: l10n.storeSetupCategoryLabel,
          marker: selected.isEmpty ? l10n.storeSetupRequired : null,
          isMissing: missing,
        ),
        const SizedBox(height: 6),
        Text(
          l10n.storeSetupCategoryNote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
        const SizedBox(height: AgoraTokens.s14),
        group(l10n.storeSetupCategoryDelivered, delivered),
        const SizedBox(height: AgoraTokens.s16),
        group(l10n.storeSetupCategoryInStore, inStore),
        if (missing) ...<Widget>[
          const SizedBox(height: _controlGap),
          Text(
            l10n.storeSetupCategoryMissing,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: AgoraTokens.inkDanger),
          ),
        ],
      ],
    );
  }

  /// What the pin is for, and what it costs to skip it.
  ///
  /// The two consequences named here are the two the code actually enforces:
  /// `NearMeStore.hasPosition` (a (0,0) store is not on the map) and
  /// `checkoutFeeNoStoreLocation` (an unlocated store cannot be priced for
  /// delivery). The panel offers to read the device's position and nothing
  /// else — there is no manual latitude/longitude entry and no default centre,
  /// because a wrong pin prices deliveries wrongly.
  Widget _buildPinPanel(StoreManager store) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final hasPin = store.hasValidCoordinates;
    final isError = _locationNeedsManualRetry;

    final Color tint = isError
        ? AgoraTokens.inkDanger
        : hasPin
            ? AgoraTokens.accent
            : AgoraTokens.inkMuted;

    final String body;
    switch (_locationUiState) {
      case _LocationUiState.loading:
        body = l10n.gettingCurrentLocation;
        break;
      case _LocationUiState.permissionDenied:
        body = l10n.storeSetupPinDenied;
        break;
      case _LocationUiState.permissionDeniedForever:
        body = l10n.storeSetupPinBlocked;
        break;
      case _LocationUiState.servicesDisabled:
        body = l10n.storeSetupPinServicesOff;
        break;
      case _LocationUiState.error:
        // The resolver's own sentence; it says which failure this was.
        body = _locationStatusMessage.isEmpty
            ? l10n.storeSetupPinMissing
            : _locationStatusMessage;
        break;
      case _LocationUiState.success:
      case _LocationUiState.idle:
        body = hasPin ? l10n.storeSetupPinReady : l10n.storeSetupPinMissing;
        break;
    }

    final String actionLabel;
    if (hasPin) {
      actionLabel = l10n.storeSetupPinUpdate;
    } else if (_locationUiState == _LocationUiState.servicesDisabled) {
      actionLabel = l10n.storeSetupPinEnable;
    } else if (_locationUiState == _LocationUiState.permissionDenied) {
      actionLabel = l10n.storeSetupPinRetryPermission;
    } else {
      actionLabel = l10n.useCurrentLocation;
    }

    return _Panel(
      borderColor: isError
          ? AgoraTokens.inkDanger
          : hasPin
              ? AgoraTokens.accent
              : AgoraTokens.hairlineStrong,
      borderWidth: isError || hasPin
          ? AgoraTokens.focusRingWidth
          : AgoraTokens.hairlineWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (_isResolvingLocation)
                const SizedBox(
                  width: AgoraTokens.icon19,
                  height: AgoraTokens.icon19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AgoraTokens.accent,
                    ),
                  ),
                )
              else
                Icon(_locationIcon, size: AgoraTokens.icon20, color: tint),
              const SizedBox(width: _controlGap),
              // Expanded against two fixed boxes: at the 240 floor the title
              // still has room, and nothing in this row can overflow.
              Expanded(
                child: Text(
                  l10n.storeLocation,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: AgoraTokens.ink),
                ),
              ),
              // The marker the old panel had, the right way round: it used to
              // appear only once coordinates had been captured, which is the
              // one moment nothing is required.
              if (!hasPin)
                Text(
                  l10n.storeSetupRequired,
                  style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                        color: isError
                            ? AgoraTokens.inkDanger
                            : AgoraTokens.inkMuted,
                      ),
                ),
            ],
          ),
          const SizedBox(height: _controlGap),
          Text(
            body,
            style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                  color: isError ? AgoraTokens.inkDanger : AgoraTokens.inkMuted,
                ),
          ),
          if (hasPin) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _formatCoordinates(store),
              style: AgoraTokens.numerals(AgoraTokens.label125)
                  .copyWith(color: AgoraTokens.inkFaint),
              textDirection: TextDirection.ltr,
            ),
          ],
          const SizedBox(height: AgoraTokens.s14),
          Wrap(
            spacing: _controlGap,
            runSpacing: _controlGap,
            children: <Widget>[
              _PanelAction(
                label: actionLabel,
                icon: hasPin
                    ? Icons.refresh_rounded
                    : Icons.my_location_rounded,
                isPrimary: true,
                onPressed: _isResolvingLocation
                    ? null
                    : () => _ensureLocationReady(store, explicitRetry: true),
              ),
              if (_locationUiState == _LocationUiState.permissionDeniedForever)
                _PanelAction(
                  label: l10n.storeSetupPinOpenSettings,
                  icon: Icons.settings_rounded,
                  isPrimary: false,
                  onPressed: _openLocationSettings,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The storefront photo.
  ///
  /// The picker itself is [MediaUploader] — the same cache-then-upload path the
  /// product and post forms use, and the reason this panel wraps it rather than
  /// replacing it. It reads its colours from `colorScheme`, which onboarding
  /// does not follow, so it is handed a scheme built from the `ink` roles for
  /// the length of its subtree.
  Widget _buildPhotoPanel() {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final missing = _submitted && !_hasMediaSelected;
    final hasStoredPhoto = (_finalMediaUrl ?? '').isNotEmpty;

    return _Panel(
      borderColor: missing
          ? AgoraTokens.inkDanger
          : _hasMediaSelected
              ? AgoraTokens.accent
              : AgoraTokens.hairlineStrong,
      borderWidth: missing || _hasMediaSelected
          ? AgoraTokens.focusRingWidth
          : AgoraTokens.hairlineWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                _hasMediaSelected
                    ? Icons.check_circle_rounded
                    : Icons.add_photo_alternate_outlined,
                size: AgoraTokens.icon20,
                color: _hasMediaSelected
                    ? AgoraTokens.accent
                    : missing
                        ? AgoraTokens.inkDanger
                        : AgoraTokens.inkMuted,
              ),
              const SizedBox(width: _controlGap),
              Expanded(
                child: Text(
                  l10n.storefrontBanner,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: AgoraTokens.ink),
                ),
              ),
              if (!_hasMediaSelected)
                Text(
                  l10n.storeSetupRequired,
                  style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                        color: missing
                            ? AgoraTokens.inkDanger
                            : AgoraTokens.inkMuted,
                      ),
                ),
            ],
          ),
          const SizedBox(height: _controlGap),
          Text(
            l10n.storeSetupPhotoNote,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
          if (hasStoredPhoto && _cachedMediaPath == null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.storeSetupPhotoOnFile,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: AgoraTokens.inkFaint),
            ),
          ],
          _OnDarkMaterial(
            child: MediaUploader(
              key: ValueKey('media_$_mediaUploaderKey'),
              storageFolder: 'business',
              pickLabel: l10n.storeSetupPhotoAdd,
              changeLabel: l10n.storeSetupPhotoChange,
              selectedLabel: l10n.storeSetupPhotoSelected,
              removeTooltip: l10n.storeSetupPhotoRemove,
              onMediaSelected: (path, name, video) => setState(() {
                _cachedMediaPath = path;
                _cachedFileName = name;
                _isVideo = video;
                _hasMediaSelected = true;
              }),
              // Removing the file used to leave this form believing it still
              // had one, and pointing at a cache entry that had been cleared.
              // The stored photo is read here rather than captured from the
              // build above: `_uploadMedia` writes `_finalMediaUrl` without a
              // setState, so a captured value need not be the current one.
              onCleared: () => setState(() {
                _cachedMediaPath = null;
                _cachedFileName = null;
                _isVideo = false;
                _hasMediaSelected = (_finalMediaUrl ?? '').isNotEmpty;
              }),
              onUploadSuccess: (url) => _finalMediaUrl = url,
            ),
          ),
        ],
      ),
    );
  }

  /// The pinned action: the primary button, what happens next under it, and —
  /// while a save is running — the step it has reached.
  ///
  /// The progress lives here rather than at the top of the form because the
  /// owner presses the button from the bottom of a long scroll, and a progress
  /// bar 1,100px above the press is a progress bar nobody sees.
  Widget _buildOnboardingFooter() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isProcessing) ...<Widget>[
          _buildOnboardingProgress(),
          const SizedBox(height: AgoraTokens.s14),
        ],
        SizedBox(
          height: AgoraTokens.primaryButtonMax,
          child: ElevatedButton(
            onPressed: _isProcessing ? null : _handleProcess,
            style: ElevatedButton.styleFrom(
              // Navy on accent, never white: white on #4FB8F0 is 2.22:1.
              backgroundColor: AgoraTokens.accent,
              foregroundColor: AgoraTokens.onAccent,
              disabledBackgroundColor: AgoraTokens.hairlineStrong,
              disabledForegroundColor: AgoraTokens.inkMuted,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
              ),
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: AgoraTokens.icon19,
                    height: AgoraTokens.icon19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AgoraTokens.inkMuted),
                    ),
                  )
                : Text(
                    ref.l((l) => l.storeSetupSubmit),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.title15),
                  ),
          ),
        ),
        // While saving, the footnote and the escape hatch give way: neither is
        // true of a form that is mid-flight.
        if (!_isProcessing) ...<Widget>[
          const SizedBox(height: _controlGap),
          Text(
            ref.l((l) => l.storeSetupFootnote),
            textAlign: TextAlign.center,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: () => _handleSwitchRole(context),
              style: TextButton.styleFrom(
                foregroundColor: AgoraTokens.inkMuted,
                minimumSize: const Size(0, AgoraTokens.minTarget),
                padding: const EdgeInsets.symmetric(
                  horizontal: AgoraTokens.s10,
                ),
              ),
              child: Text(
                ref.l((l) => l.notBusinessOwner),
                maxLines: 2,
                textAlign: TextAlign.center,
                style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                      color: AgoraTokens.inkMuted,
                      decoration: TextDecoration.underline,
                      decorationColor: AgoraTokens.hairlineStrong,
                    ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOnboardingProgress() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(AgoraTokens.r3),
          child: LinearProgressIndicator(
            value: _uploadProgress > 0 ? _uploadProgress : null,
            minHeight: AgoraTokens.bar6,
            backgroundColor: AgoraTokens.hairlineStrong,
            valueColor: const AlwaysStoppedAnimation<Color>(AgoraTokens.accent),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                _currentStepStatus,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label12)
                    .copyWith(color: AgoraTokens.ink),
              ),
            ),
            if (_uploadProgress > 0) ...<Widget>[
              const SizedBox(width: _controlGap),
              Text(
                '${(_uploadProgress * 100).toInt()}%',
                style: AgoraTokens.numerals(AgoraTokens.label12)
                    .copyWith(color: AgoraTokens.accent),
                textDirection: TextDirection.ltr,
              ),
            ],
          ],
        ),
      ],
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
                SnackBarHelper.error(
                  context,
                  _callbackL10n.storeSetupUserMissing,
                );
                return;
              }

              final success =
                  await ref.read(authProvider.notifier).switchRole(false);

              if (!mounted) return;

              if (!success) {
                SnackBarHelper.error(
                  context,
                  _callbackL10n.storeSetupSwitchFailed,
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

  // ── The dashboard composition ──────────────────────────────────────────────
  //
  // This is the form as it shipped, reached with `isOnboarding: false` from the
  // business dashboard and the profile page. Its layout is deliberately
  // unchanged: it is a themed page inside the app's own chrome, not an
  // onboarding step, and redesigning the dashboard's edit-store form was not
  // this work. What changed is the strings — the hard-coded English ones are
  // now localised, and they are the same keys the onboarding composition uses
  // — plus two repairs called out at their sites.

  Widget _buildDashboardForm() {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      body: SafeArea(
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
                  ],
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme cs) {
    return Column(
      children: [
        Text(
          ref.l((l) => l.updateStore),
          // Was `Colors.white` on `cs.surface`, which is white on white in the
          // light theme. This page follows the theme, so its type does too.
          style: headingLarge.copyWith(
              fontWeight: FontWeight.w900, color: cs.onSurface, fontSize: 34),
        ),
        const SizedBox(height: 8),
        Text(
          ref.l((l) => l.synchronizingUpdates),
          style: bodyMedium.copyWith(color: cs.onSurfaceVariant),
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
            hint: ref.l((l) => l.storeSetupPhoneHint),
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
            hint: ref.l((l) => l.storeSetupEmailHint),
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
    final isError = _locationNeedsManualRetry;

    final borderColor = isSuccess
        ? Colors.green.withOpacity(0.45)
        : isError
            ? cs.error.withOpacity(0.35)
            : cs.outlineVariant.withOpacity(0.5);

    final backgroundColor = isSuccess
        ? Colors.green.withOpacity(0.08)
        : isError
            ? cs.error.withOpacity(0.06)
            : cs.surfaceContainerHighest.withOpacity(0.18);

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
              // Was `if (store.hasValidCoordinates)`, i.e. the word "Required"
              // appeared only once the requirement had been met.
              if (!store.hasValidCoordinates)
                Text(
                  ref.l((l) => l.storeSetupRequired),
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
              _formatCoordinates(store),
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
                      ? ref.l((l) => l.storeSetupPinUpdate)
                      : _locationUiState == _LocationUiState.servicesDisabled
                          ? ref.l((l) => l.storeSetupPinEnable)
                          : _locationUiState ==
                                  _LocationUiState.permissionDenied
                              ? ref.l((l) => l.storeSetupPinRetryPermission)
                              : ref.l((l) => l.useCurrentLocation),
                ),
              ),
              if (_locationUiState == _LocationUiState.permissionDeniedForever)
                OutlinedButton.icon(
                  onPressed: _openLocationSettings,
                  icon: const Icon(Icons.settings_rounded),
                  label: Text(ref.l((l) => l.storeSetupPinOpenSettings)),
                ),
            ],
          ),
        ],
      ),
    );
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
              Expanded(
                child: Text(ref.l((l) => l.storefrontBanner),
                    style: labelLarge.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          MediaUploader(
            key: ValueKey('media_$_mediaUploaderKey'),
            storageFolder: 'business',
            pickLabel: ref.l((l) => l.storeSetupPhotoAdd),
            changeLabel: ref.l((l) => l.storeSetupPhotoChange),
            selectedLabel: ref.l((l) => l.storeSetupPhotoSelected),
            removeTooltip: ref.l((l) => l.storeSetupPhotoRemove),
            onMediaSelected: (path, name, video) => setState(() {
              _cachedMediaPath = path;
              _cachedFileName = name;
              _isVideo = video;
              _hasMediaSelected = true;
            }),
            onCleared: () => setState(() {
              _cachedMediaPath = null;
              _cachedFileName = null;
              _isVideo = false;
              _hasMediaSelected = (_finalMediaUrl ?? '').isNotEmpty;
            }),
            onUploadSuccess: (url) => _finalMediaUrl = url,
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(ColorScheme cs) {
    return CloudButton(
      name: ref.l((l) => l.saveUpdates),
      isPrimary: true,
      state:
          _isProcessing ? CloudButtonState.processing : CloudButtonState.idle,
      progress: _isProcessing ? _uploadProgress : null,
      onPressed: _handleProcess,
    );
  }
}

// ── The onboarding composition's parts ──────────────────────────────────────

/// One group of the form: what it is called, what it is for, and its controls.
///
/// Groups are separated by a rule rather than drawn as cards. The fields are
/// filled with [AgoraTokens.surfaceDark]; a card of the same surface behind
/// them would leave a field with no edge to be seen against.
class _StoreSetupSection extends ConsumerWidget {
  const _StoreSetupSection({
    required this.title,
    required this.note,
    required this.children,
    this.showRule = true,
  });

  final String title;
  final String note;
  final List<Widget> children;

  /// False for the first group, which has the frame's own heading above it.
  final bool showRule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showRule) ...<Widget>[
          const SizedBox(height: AgoraTokens.s26),
          const Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineStrong,
          ),
          const SizedBox(height: AgoraTokens.s22),
        ],
        Text(
          title,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: AgoraTokens.ink),
        ),
        const SizedBox(height: 6),
        Text(
          note,
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
        const SizedBox(height: AgoraTokens.s16),
        for (var i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AgoraTokens.s14),
          children[i],
        ],
      ],
    );
  }
}

/// A field in this form, at the treatment 2e's `CheckoutTextField` set: 44 high
/// (46 on the desktop composition) at [AgoraTokens.r11], a floating label
/// rather than a placeholder, and an accent focus ring.
///
/// It is that control repainted for a fixed dark surface rather than a second
/// field style: onboarding does not follow the theme, so the colours cannot
/// come from `colorScheme` the way the checkout field's do.
///
/// The label floats instead of hovering as a placeholder for the reason 2e
/// gives: these fields arrive pre-filled when an owner re-enters setup, and a
/// placeholder vanishes the moment a field holds text, leaving a column of bare
/// values with nothing saying which is which.
class _StoreSetupField extends ConsumerWidget {
  const _StoreSetupField({
    required this.controller,
    required this.label,
    this.focusNode,
    this.hint,
    this.helper,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.textDirection,
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;
  final String? hint;

  /// A standing note under the field — "Optional", or the shape of an answer.
  final String? helper;

  /// Shown in place of [helper]. Null until the owner has tried to submit; see
  /// `_submitted`.
  final String? errorText;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radius = BorderRadius.circular(AgoraTokens.r11);
    OutlineInputBorder borderOf(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    // A floor, not a height: an enforced 44 clips the text it exists to hold at
    // a large text scale. 46 on the desktop composition, per 4c.
    final double minHeight = AgoraTokens.isWeb(context)
        ? AgoraTokens.textInputMax
        : AgoraTokens.textInputMin;

    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      maxLines: maxLines,
      cursorColor: AgoraTokens.accent,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: AgoraTokens.ink),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: AgoraTokens.inkMuted),
        // Lifted onto the border once the field holds text or focus. The accent
        // only while focused — the same signal the focus ring gives.
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => ref.localizedStyle(AgoraTokens.label12).copyWith(
                color: states.contains(WidgetState.error)
                    ? AgoraTokens.inkDanger
                    : states.contains(WidgetState.focused)
                        ? AgoraTokens.accent
                        : AgoraTokens.inkMuted,
              ),
        ),
        hintText: hint,
        hintStyle: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: AgoraTokens.inkFaint),
        helperText: helper,
        helperMaxLines: 3,
        helperStyle: ref
            .localizedStyle(AgoraTokens.footnote115)
            .copyWith(color: AgoraTokens.inkMuted),
        errorText: errorText,
        errorMaxLines: 3,
        errorStyle: ref
            .localizedStyle(AgoraTokens.footnote115)
            .copyWith(color: AgoraTokens.inkDanger),
        isDense: true,
        filled: true,
        fillColor: AgoraTokens.surfaceDark,
        constraints: BoxConstraints(minHeight: minHeight),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: _fieldPadHorizontal,
          vertical: _fieldPadVertical,
        ),
        border: borderOf(AgoraTokens.hairlineStrong, AgoraTokens.hairlineWidth),
        enabledBorder:
            borderOf(AgoraTokens.hairlineStrong, AgoraTokens.hairlineWidth),
        focusedBorder:
            borderOf(AgoraTokens.accent, AgoraTokens.focusRingWidth),
        errorBorder:
            borderOf(AgoraTokens.inkDanger, AgoraTokens.hairlineWidth),
        focusedErrorBorder:
            borderOf(AgoraTokens.inkDanger, AgoraTokens.focusRingWidth),
      ),
    );
  }
}

/// The name of a control that is not a text field, and whether it is required.
/// The field treatment carries its own label; a chooser has to be given one.
class _FieldHeading extends ConsumerWidget {
  const _FieldHeading({
    required this.label,
    required this.marker,
    required this.isMissing,
  });

  final String label;
  final String? marker;
  final bool isMissing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final note = marker;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: AgoraTokens.ink),
          ),
        ),
        if (note != null)
          Text(
            note,
            style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                  color:
                      isMissing ? AgoraTokens.inkDanger : AgoraTokens.inkMuted,
            ),
          ),
      ],
    );
  }
}

/// One category. Selected it is a filled accent surface, so its label is
/// [AgoraTokens.onAccent] — navy, never white.
///
/// The same chip the onboarding profile step selects with — [AgoraTokens]'s
/// `selectChipPad*` at [AgoraTokens.pill] — so the two steps of onboarding
/// choose things in one shape. This one is single-select, which is why a
/// chosen chip is filled rather than ticked.
///
/// The painted height is whatever the label needs; the minimum is
/// [AgoraTokens.minTarget], because this is a control an owner has to hit. The
/// label is allowed to wrap: `Wrap` hands a child the full column width, so a
/// long name at a raised text scale takes a second line inside the chip rather
/// than overflowing the row.
class _CategoryChip extends ConsumerWidget {
  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            padding: const EdgeInsets.symmetric(
              horizontal: AgoraTokens.selectChipPadH,
              vertical: AgoraTokens.selectChipPadV,
            ),
            alignment: AlignmentDirectional.center,
            decoration: BoxDecoration(
              color: isSelected ? AgoraTokens.accent : AgoraTokens.surfaceDark,
              borderRadius: BorderRadius.circular(AgoraTokens.pill),
              border: Border.all(
                color:
                    isSelected ? AgoraTokens.accent : AgoraTokens.hairlineStrong,
                width: isSelected
                    ? AgoraTokens.focusRingWidth
                    : AgoraTokens.hairlineWidth,
              ),
            ),
            child: Text(
              label,
              style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                    color:
                        isSelected ? AgoraTokens.onAccent : AgoraTokens.ink,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The box the pin and the photo controls sit in: "pad 18 r18" on
/// [AgoraTokens.surfaceDark], the same box 4c gives a step card.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    required this.borderColor,
    required this.borderWidth,
  });

  final Widget child;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(_panelPad),
      decoration: BoxDecoration(
        color: AgoraTokens.surfaceDark,
        borderRadius: BorderRadius.circular(_panelRadius),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}

/// An action inside a panel. Secondary to the frame's 52h footer button, so it
/// is [AgoraTokens.secondaryButtonMin] tall and sized to its label — the pin
/// panel can show two of these, and in a `Wrap` they fall onto two lines at
/// 240 rather than being squeezed.
class _PanelAction extends ConsumerWidget {
  const _PanelAction({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onPressed,
  });

  final String label;
  final IconData icon;

  /// The filled variant. Its content is [AgoraTokens.onAccent].
  final bool isPrimary;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isEnabled = onPressed != null;
    final Color foreground = isPrimary
        ? AgoraTokens.onAccent
        : isEnabled
            ? AgoraTokens.ink
            : AgoraTokens.inkFaint;

    return Semantics(
      button: true,
      enabled: isEnabled,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AgoraTokens.secondaryButtonMin,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s14),
            decoration: BoxDecoration(
              color: isPrimary
                  ? (isEnabled
                      ? AgoraTokens.accent
                      : AgoraTokens.hairlineStrong)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              border: Border.all(
                color: isPrimary
                    ? Colors.transparent
                    : AgoraTokens.hairlineStrong,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: AgoraTokens.icon17,
                  color: isPrimary && !isEnabled
                      ? AgoraTokens.inkMuted
                      : foreground,
                ),
                const SizedBox(width: 6),
                // Flexible against the chip's own minimum: a long Arabic label
                // at a raised text scale wraps inside the button instead of
                // pushing the row past the panel.
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                          color: isPrimary && !isEnabled
                              ? AgoraTokens.inkMuted
                              : foreground,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Lends the onboarding palette to a Material widget that reads its colours
/// from `colorScheme`.
///
/// [MediaUploader] is shared with the product and post forms, so it is themed
/// rather than rewritten: onboarding is a fixed dark surface in both themes,
/// and in the light theme that widget would otherwise draw its button and its
/// labels in near-black on near-black. The text theme is recoloured for the
/// same reason — one string inside it takes the default body colour.
class _OnDarkMaterial extends StatelessWidget {
  const _OnDarkMaterial({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          brightness: Brightness.dark,
          primary: AgoraTokens.accent,
          onPrimary: AgoraTokens.onAccent,
          primaryContainer: AgoraTokens.accent,
          onPrimaryContainer: AgoraTokens.onAccent,
          surface: AgoraTokens.surfaceDark,
          onSurface: AgoraTokens.ink,
          onSurfaceVariant: AgoraTokens.inkMuted,
          outline: AgoraTokens.inkFaint,
          outlineVariant: AgoraTokens.hairlineStrong,
          error: AgoraTokens.inkDanger,
          onError: AgoraTokens.navy,
        ),
        textTheme: theme.textTheme.apply(
          bodyColor: AgoraTokens.ink,
          displayColor: AgoraTokens.ink,
        ),
        iconTheme: theme.iconTheme.copyWith(color: AgoraTokens.ink),
      ),
      child: child,
    );
  }
}
