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
//     understands the hours it is given. The weekly hours editor under it
//     (feature 11) is the structured value, `stores.opening_hours`, which is
//     what "open now" is computed from. It is optional, the text stays
//     required, and neither is generated from the other (`_buildHoursField`).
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
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
// `show`: intl also exports a `TextDirection`, and this file uses Flutter's.
import 'package:intl/intl.dart' show DateFormat;
import 'package:permission_handler/permission_handler.dart';

import '../../Models/opening_hours.dart';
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
import '../design_tokens.dart';
import 'merchant_form_parts.dart';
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

/// The longest store description either composition accepts, in characters
/// (grapheme clusters, so an Arabic letter with its marks counts once). About
/// three short sentences: enough to say what the store sells, short enough to
/// sit under a store's name. `stores.description` itself has no limit, so this
/// is the form's rule, not the column's.
const int _descriptionMaxLength = 300;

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
  final _descriptionController = TextEditingController();

  final _nameFocus = FocusNode();
  final _descriptionFocus = FocusNode();

  /// True once the description field holds the store's own value: prefilled
  /// from the store being edited, or typed into. Until then the save sends no
  /// description, so a form opened without the store (the onboarding step, or
  /// a route whose store read failed) cannot blank a description it never
  /// showed. Set without `setState`: nothing is drawn from it.
  bool _descriptionOwned = false;

  // --- Weekly hours (feature 11): `stores.opening_hours` ---

  /// True while the weekly editor is open. Closed means no structured hours:
  /// the value is null, which a save writes only when the form loaded hours
  /// that were set (see [_openingHoursChanged]).
  bool _hoursOn = false;

  /// One set of times edited for all seven days at once.
  bool _hoursSameEveryDay = true;

  /// The draft. Every day is present, and each list is kept sorted by opening
  /// minute, so the value the save validates is in the order the server
  /// requires. An empty list is a closed day.
  final Map<OpeningDay, List<OpeningRange>> _hoursDays =
      <OpeningDay, List<OpeningRange>>{
    for (final day in OpeningDay.values) day: <OpeningRange>[],
  };

  /// True when the form was opened with the store's own hours column: a
  /// `StoreModel` (whose hours may be null), or a snapshot that carried valid
  /// hours. Only then may a save write null, which clears hours. A form
  /// opened without the store (the onboarding step, `/AddBusiness`) cannot
  /// clear hours it never showed. The same idea as [_descriptionOwned], but
  /// stricter, because a null here is a delete rather than a keep.
  bool _hoursLoaded = false;

  /// The hours the form was opened with, so an unchanged value is not
  /// rewritten (and an unmigrated database is not asked on every save).
  OpeningHours? _initialOpeningHours;

  /// What the current save did with the hours. Read by the success message.
  OpeningHoursSaveOutcome? _hoursOutcome;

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
    _descriptionController.dispose();
    _nameFocus.dispose();
    _descriptionFocus.dispose();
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
      _descriptionController.text = model.description;
      _descriptionOwned = true;
      _prefillOpeningHours(model.openingHours);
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
      _descriptionController.text = (data['description'] ?? '').toString();
      _descriptionOwned = true;
      // Only hours that parse count as loaded. This map may be a legacy shape
      // with no hours key at all, and a null taken from it must not clear
      // the store's hours on save.
      final snapshotHours = OpeningHours.tryParse(data['opening_hours']);
      if (snapshotHours != null) _prefillOpeningHours(snapshotHours);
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

  /// The description as it is saved: trimmed.
  String get _descriptionText => _descriptionController.text.trim();

  /// Over the limit. Counted in grapheme clusters, the unit the field's
  /// `LengthLimitingTextInputFormatter` counts in.
  bool get _descriptionTooLong =>
      _descriptionText.characters.length > _descriptionMaxLength;

  // --- Parts shared by both compositions ---
  //
  // Each composition paints these in its own palette (onboarding on the fixed
  // `ink` roles, the dashboard page on `colorScheme` through
  // `merchant_form_parts.dart`), but what they say and decide is computed once
  // here, so the two store forms cannot drift apart in wording or rules.

  /// The two category groups, which are `deliverableCategories` and
  /// `inStoreCategories` verbatim: the lists `resolveProductType` reads. A
  /// selected token in neither list goes where the resolver would put it.
  ({List<String> delivered, List<String> inStore}) _categoryGroups(
    String selected,
  ) {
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
    return (delivered: delivered, inStore: inStore);
  }

  void _chooseCategory(StoreManager store, String token) {
    ref.read(selectedCategoryProvider.notifier).state = token;
    store.changeCategorise(token);
  }

  /// The pin panel's sentence for the current location state.
  String _pinBody(AppLocalizations l10n, bool hasPin) {
    switch (_locationUiState) {
      case _LocationUiState.loading:
        return l10n.gettingCurrentLocation;
      case _LocationUiState.permissionDenied:
        return l10n.storeSetupPinDenied;
      case _LocationUiState.permissionDeniedForever:
        return l10n.storeSetupPinBlocked;
      case _LocationUiState.servicesDisabled:
        return l10n.storeSetupPinServicesOff;
      case _LocationUiState.error:
        // The resolver's own sentence; it says which failure this was.
        return _locationStatusMessage.isEmpty
            ? l10n.storeSetupPinMissing
            : _locationStatusMessage;
      case _LocationUiState.success:
      case _LocationUiState.idle:
        return hasPin ? l10n.storeSetupPinReady : l10n.storeSetupPinMissing;
    }
  }

  /// The pin panel's primary action label.
  String _pinActionLabel(AppLocalizations l10n, bool hasPin) {
    if (hasPin) return l10n.storeSetupPinUpdate;
    if (_locationUiState == _LocationUiState.servicesDisabled) {
      return l10n.storeSetupPinEnable;
    }
    if (_locationUiState == _LocationUiState.permissionDenied) {
      return l10n.storeSetupPinRetryPermission;
    }
    return l10n.useCurrentLocation;
  }

  /// The photo picker. The picker is platform's [MediaUploader], called
  /// exactly as before: it caches the file, and `_handleProcess` uploads it
  /// after the store row exists. Onboarding wraps this in `_OnDarkMaterial`;
  /// the dashboard page, which follows the theme, does not.
  Widget _storeMediaUploader(AppLocalizations l10n) {
    return MediaUploader(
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
      // Removing the file used to leave this form believing it still had one,
      // and pointing at a cache entry that had been cleared. The stored photo
      // is read here rather than captured from the build above: `_uploadMedia`
      // writes `_finalMediaUrl` without a setState, so a captured value need
      // not be the current one.
      onCleared: () => setState(() {
        _cachedMediaPath = null;
        _cachedFileName = null;
        _isVideo = false;
        _hasMediaSelected = (_finalMediaUrl ?? '').isNotEmpty;
      }),
      onUploadSuccess: (url) => _finalMediaUrl = url,
    );
  }

  /// The description box with its counter, in either palette.
  ///
  /// Optional. The formatter stops typing at [_descriptionMaxLength]; the
  /// count is drawn beside the field in Western digits rather than through
  /// `maxLength`'s built-in counter. Rebuilt from the controller alone, so a
  /// keystroke repaints this box and not the form.
  Widget _buildDescriptionField({required bool onboarding}) {
    // Read here, in the form's build, not inside the builder below: the
    // builder also runs on its own when the controller changes.
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _descriptionController,
      builder: (BuildContext context, TextEditingValue value, Widget? _) {
        final count = value.text.characters.length;
        final over = _descriptionTooLong;
        final errorText =
            _submitted && over ? l10n.storeDescriptionTooLong : null;
        final formatters = <TextInputFormatter>[
          LengthLimitingTextInputFormatter(_descriptionMaxLength),
        ];
        void onChanged(String _) => _descriptionOwned = true;

        final Widget field = onboarding
            ? _StoreSetupField(
                controller: _descriptionController,
                focusNode: _descriptionFocus,
                label: l10n.storeDescriptionLabel,
                hint: l10n.storeDescriptionHint,
                helper: l10n.storeSetupOptional,
                errorText: errorText,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                maxLines: 4,
                inputFormatters: formatters,
                onChanged: onChanged,
              )
            : MerchantTextField(
                controller: _descriptionController,
                focusNode: _descriptionFocus,
                label: l10n.storeDescriptionLabel,
                hint: l10n.storeDescriptionHint,
                helper: l10n.storeSetupOptional,
                errorText: errorText,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                maxLines: 4,
                inputFormatters: formatters,
                onChanged: onChanged,
              );

        final colorScheme = Theme.of(context).colorScheme;
        final Color counterColor = over
            ? (onboarding ? AgoraTokens.inkDanger : colorScheme.error)
            : (onboarding
                ? AgoraTokens.inkMuted
                : colorScheme.onSurfaceVariant);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            field,
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '$count/$_descriptionMaxLength',
                style: AgoraTokens.numerals(AgoraTokens.label115)
                    .copyWith(color: counterColor),
                textDirection: TextDirection.ltr,
              ),
            ),
          ],
        );
      },
    );
  }

  /// Opening hours, in either palette: the free-text field, unchanged and
  /// still required, and under it the weekly hours editor (feature 11), which
  /// is optional.
  ///
  /// The two are kept independent, and the text is never generated from the
  /// weekly hours:
  ///   · `working_hours` is shown verbatim to every shopper, in whichever
  ///     language they read. Generated text would be in the owner's language
  ///     only, while storefront renders `opening_hours` in each reader's own.
  ///   · The text carries what a weekly table cannot ("closed on Eid"), and
  ///     regenerating it would overwrite those words.
  ///   · It is the fallback wherever the structure is not read: a database
  ///     without the column, a Cairo offset outside the model's known window,
  ///     and any screen not yet moved to `opening_hours`.
  ///   · `ValidatorProvider` requires it (4+ characters), so first-run setup
  ///     asks exactly what it asked before.
  Widget _buildHoursField({
    required bool onboarding,
    required StoreManager store,
    required ValidatorProvider validators,
    required String? errorText,
  }) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    void onChanged(String v) {
      store.changeWorkingHours(v);
      validators.validateWorkingHours(v);
    }

    void onSubmitted(String _) => FocusScope.of(context).unfocus();

    final Widget field = onboarding
        ? _StoreSetupField(
            controller: _hoursController,
            focusNode: _hoursFocus,
            label: l10n.operatingHours,
            hint: l10n.enterHours,
            textInputAction: TextInputAction.done,
            onSubmitted: onSubmitted,
            errorText: errorText,
            onChanged: onChanged,
          )
        : MerchantTextField(
            controller: _hoursController,
            focusNode: _hoursFocus,
            label: l10n.operatingHours,
            hint: l10n.enterHours,
            textInputAction: TextInputAction.done,
            onSubmitted: onSubmitted,
            errorText: errorText,
            onChanged: onChanged,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        field,
        const SizedBox(height: AgoraTokens.s14),
        _buildWeeklyHoursEditor(onboarding: onboarding),
      ],
    );
  }

  // --- Weekly hours: state ---

  /// Loads [hours] into the editor as the store's own. Called inside the
  /// populate methods' `setState`.
  void _prefillOpeningHours(OpeningHours? hours) {
    _hoursLoaded = true;
    _initialOpeningHours = hours;
    _hoursOn = hours != null;
    for (final day in OpeningDay.values) {
      _hoursDays[day] = <OpeningRange>[...?hours?.days[day]];
    }
    _hoursSameEveryDay = hours == null || _hoursAllDaysEqual();
  }

  bool _hoursAllDaysEqual() {
    final first = _hoursDays[OpeningDay.values.first]!;
    return OpeningDay.values
        .every((day) => _openingRangesEqual(_hoursDays[day]!, first));
  }

  static bool _openingRangesEqual(List<OpeningRange> a, List<OpeningRange> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _isAllDay(List<OpeningRange> ranges) =>
      ranges.length == 1 && ranges.first == OpeningRange.allDay;

  /// The value a save sends: null while the editor is closed.
  OpeningHours? get _openingHoursValue => _hoursOn
      ? OpeningHours(<OpeningDay, List<OpeningRange>>{
          for (final day in OpeningDay.values) day: _hoursDays[day]!,
        })
      : null;

  /// Whether a save writes the hours column. A value is written when it
  /// differs from what the form was opened with. Null, which clears, only
  /// when the form was opened with hours that were set.
  bool get _openingHoursChanged {
    final current = _openingHoursValue;
    if (current == null) return _hoursLoaded && _initialOpeningHours != null;
    return current != _initialOpeningHours;
  }

  /// The days an edit made on [day]'s row applies to.
  Iterable<OpeningDay> _hoursTargets(OpeningDay day) =>
      _hoursSameEveryDay ? OpeningDay.values : <OpeningDay>[day];

  void _setDayRanges(OpeningDay day, List<OpeningRange> ranges) {
    final sorted = <OpeningRange>[...ranges]
      ..sort((a, b) => a.open.compareTo(b.open));
    setState(() {
      for (final target in _hoursTargets(day)) {
        _hoursDays[target] = <OpeningRange>[...sorted];
      }
    });
  }

  /// Opening the editor keeps whatever draft it had (the loaded hours, or the
  /// times set before "Remove"); a store with none starts with nothing set,
  /// so no time is ever saved that the owner did not pick.
  void _setWeeklyHoursOn(bool on) => setState(() => _hoursOn = on);

  /// Turning "same every day" on when the days differ copies the first day
  /// that has times to all seven, in week order from Saturday.
  void _setSameEveryDay(bool same) {
    setState(() {
      if (same && !_hoursAllDaysEqual()) {
        final source = OpeningDay.values.firstWhere(
          (day) => _hoursDays[day]!.isNotEmpty,
          orElse: () => OpeningDay.values.first,
        );
        final ranges = <OpeningRange>[..._hoursDays[source]!];
        for (final day in OpeningDay.values) {
          _hoursDays[day] = <OpeningRange>[...ranges];
        }
      }
      _hoursSameEveryDay = same;
    });
  }

  /// A 24-hour picker, returning minutes since midnight.
  ///
  /// Opened with the state's own context, so it takes the app's theme in both
  /// compositions: under `_OnDarkMaterial` the dialog would keep a light
  /// surface behind that wrapper's light text. Dial mode on purpose: its
  /// portrait floor is 238 wide, inside the 288 a 320 screen leaves it, and
  /// the dialog scrolls rather than overflows. Input mode needs 312.
  Future<int?> _pickOpeningMinute({
    required int initial,
    required String helpText,
  }) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (initial ~/ 60) % 24, minute: initial % 60),
      helpText: helpText,
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return null;
    return picked.hour * 60 + picked.minute;
  }

  /// A picked close of 00:00 is midnight at the end of the day (`24:00`),
  /// not an overnight range that ends as the next day begins. Both mean the
  /// same to the server, but only `24:00` may be followed by another range.
  static int _closeMinuteFromPicker(int minute) => minute == 0 ? 1440 : minute;

  /// Adds a range to [day] by asking for its open, then its close. [replace]
  /// swaps the day's ranges for the new one (from Closed or Open 24 hours).
  /// Cancelling either picker adds nothing.
  Future<void> _addOpeningRange(OpeningDay day, {bool replace = false}) async {
    final l10n = _callbackL10n;
    final current = _hoursDays[day]!;
    // Where the dial starts, not a value: nothing is saved until picked.
    final startAt = replace || current.isEmpty ? 9 * 60 : current.last.close;
    final open = await _pickOpeningMinute(
      initial: startAt,
      helpText: l10n.storeHoursOpensAt,
    );
    if (open == null || !mounted) return;
    final close = await _pickOpeningMinute(
      initial: open,
      helpText: l10n.storeHoursClosesAt,
    );
    if (close == null || !mounted) return;
    final range = OpeningRange(open, _closeMinuteFromPicker(close));
    final latest = _hoursDays[day]!;
    _setDayRanges(
      day,
      replace ? <OpeningRange>[range] : <OpeningRange>[...latest, range],
    );
  }

  /// Re-picks one end of the range at [index] on [day].
  Future<void> _editOpeningRange(
    OpeningDay day,
    int index, {
    required bool open,
  }) async {
    final l10n = _callbackL10n;
    final before = _hoursDays[day]!;
    if (index >= before.length) return;
    final range = before[index];
    final picked = await _pickOpeningMinute(
      initial: open ? range.open : range.close,
      helpText: open ? l10n.storeHoursOpensAt : l10n.storeHoursClosesAt,
    );
    if (picked == null || !mounted) return;
    // The list may have been replaced while the dialog was up.
    final latest = _hoursDays[day]!;
    final at = latest.indexOf(range);
    if (at < 0) return;
    final next = <OpeningRange>[...latest];
    next[at] = open
        ? OpeningRange(picked, range.close)
        : OpeningRange(range.open, _closeMinuteFromPicker(picked));
    _setDayRanges(day, next);
  }

  void _removeOpeningRange(OpeningDay day, int index) {
    final next = <OpeningRange>[..._hoursDays[day]!];
    if (index >= next.length) return;
    next.removeAt(index);
    _setDayRanges(day, next);
  }

  /// The owner's words for a validation issue. Ranges are sorted on every
  /// edit, so from the editor only a real clash, equal ends or too many
  /// ranges can occur; an overnight range that is not last is a clash too.
  String? _openingHoursIssueText(
    AppLocalizations l10n,
    OpeningHoursIssue? issue,
  ) {
    if (issue == null) return null;
    if (issue == OpeningHoursIssue.rangesUnsortedOrOverlapping ||
        issue == OpeningHoursIssue.overnightRangeNotLast) {
      return l10n.storeHoursIssueOverlap;
    }
    if (issue == OpeningHoursIssue.openEqualsClose) {
      return l10n.storeHoursIssueSameTime;
    }
    if (issue == OpeningHoursIssue.tooManyRanges) {
      return l10n.storeHoursIssueTooMany;
    }
    return l10n.storeHoursInvalid;
  }

  /// One day's issue, shown under that day's row. The model validates a whole
  /// week and names no day, so each day is checked on its own.
  String? _dayOpeningHoursIssue(AppLocalizations l10n, OpeningDay day) {
    final issue = OpeningHours(
      <OpeningDay, List<OpeningRange>>{day: _hoursDays[day]!},
    ).validate();
    return _openingHoursIssueText(l10n, issue);
  }

  /// Why the weekly hours cannot be saved, or null. `closedAllWeek` is a
  /// valid value to the server, but from this editor it only means that
  /// "Set weekly hours" was pressed and nothing was set, and saving it would
  /// tell every shopper the store is closed. "Remove weekly hours" is the
  /// way to have none. Refused only when the owner changed the hours: a
  /// closed week already stored (valid to the server, not authored here) must
  /// not stop a save of the store's name or address.
  String? _openingHoursBlocker(AppLocalizations l10n) {
    final value = _openingHoursValue;
    if (value == null) return null;
    final issue = _openingHoursIssueText(l10n, value.validate());
    if (issue != null) return issue;
    if (_openingHoursNoneOpen) return l10n.storeHoursIssueNoneOpen;
    return null;
  }

  /// A changed week with no open times: see [_openingHoursBlocker].
  bool get _openingHoursNoneOpen =>
      (_openingHoursValue?.closedAllWeek ?? false) && _openingHoursChanged;

  /// The full weekday name in the app's language, from intl rather than seven
  /// keys. Found by stepping from a fixed UTC date, so no device zone or
  /// daylight-saving hour can move the day.
  static String _openingDayName(OpeningDay day, String locale) {
    var date = DateTime.utc(2024, 1, 1);
    while (date.weekday != day.dateTimeWeekday) {
      date = date.add(const Duration(days: 1));
    }
    return DateFormat.EEEE(locale).format(date);
  }

  // --- Weekly hours: the editor ---

  /// Both palettes' colours for the editor.
  ({
    Color text,
    Color muted,
    Color danger,
    Color accent,
    Color hairline,
    Color fill,
  }) _hoursInk(bool onboarding) {
    if (onboarding) {
      return (
        text: AgoraTokens.ink,
        muted: AgoraTokens.inkMuted,
        danger: AgoraTokens.inkDanger,
        accent: AgoraTokens.accent,
        hairline: AgoraTokens.hairlineStrong,
        fill: AgoraTokens.surfaceDark,
      );
    }
    final colorScheme = Theme.of(context).colorScheme;
    return (
      text: colorScheme.onSurface,
      muted: colorScheme.onSurfaceVariant,
      danger: colorScheme.error,
      accent: AgoraTokens.accentOn(context),
      hairline: AgoraTokens.hairlineOn(context),
      fill: colorScheme.surfaceContainerHighest.withOpacity(0.4),
    );
  }

  /// The weekly editor, in a panel.
  ///
  /// Closed, it is one sentence and "Set weekly hours", so first-run setup is
  /// no longer for an owner who skips it. Open: "Same hours every day" (on
  /// for a new set, and for loaded hours that match every day), then one row
  /// for every day or seven rows in week order from Saturday, then "Remove
  /// weekly hours". Every row is a `Wrap`, for the 240 a 320 screen leaves
  /// inside a panel.
  Widget _buildWeeklyHoursEditor({required bool onboarding}) {
    final locale = ref.watch(currentLanguageProvider);
    final l10n = AppLocalizations(locale);
    final ink = _hoursInk(onboarding);
    final blocked = _submitted && _openingHoursBlocker(l10n) != null;
    final noneOpen = _submitted && _openingHoursNoneOpen;

    Widget action(
      String label,
      IconData icon,
      VoidCallback onPressed, {
      bool isDanger = false,
    }) {
      return onboarding
          ? _PanelAction(
              label: label,
              icon: icon,
              isPrimary: false,
              onPressed: onPressed,
            )
          : MerchantPanelAction(
              label: label,
              icon: icon,
              isDanger: isDanger,
              onPressed: onPressed,
            );
    }

    final header = Row(
      children: <Widget>[
        Icon(
          Icons.schedule_rounded,
          size: AgoraTokens.icon20,
          color: _hoursOn ? ink.accent : ink.muted,
        ),
        const SizedBox(width: kMerchantControlGap),
        Expanded(
          child: Text(
            l10n.storeHoursWeeklyTitle,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: ink.text),
          ),
        ),
        Text(
          l10n.storeSetupOptional,
          style:
              ref.localizedStyle(AgoraTokens.label115).copyWith(color: ink.muted),
        ),
      ],
    );

    final List<Widget> rows;
    if (!_hoursOn) {
      rows = const <Widget>[];
    } else if (_hoursSameEveryDay) {
      rows = <Widget>[
        _buildOpeningDayRow(
          onboarding: onboarding,
          day: OpeningDay.values.first,
          label: l10n.storeHoursEveryDay,
          l10n: l10n,
          ink: ink,
        ),
      ];
    } else {
      rows = <Widget>[
        for (final day in OpeningDay.values)
          _buildOpeningDayRow(
            onboarding: onboarding,
            day: day,
            label: _openingDayName(day, locale),
            l10n: l10n,
            ink: ink,
          ),
      ];
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        header,
        const SizedBox(height: kMerchantControlGap),
        Text(
          l10n.storeHoursWeeklyNote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: ink.muted),
        ),
        const SizedBox(height: AgoraTokens.s14),
        if (!_hoursOn)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: action(
              l10n.storeHoursSetWeekly,
              Icons.add_rounded,
              () => _setWeeklyHoursOn(true),
            ),
          )
        else ...<Widget>[
          _buildSameEveryDaySwitch(l10n, ink),
          for (final row in rows) ...<Widget>[
            Divider(
              height: AgoraTokens.s22,
              thickness: AgoraTokens.hairlineWidth,
              color: ink.hairline,
            ),
            row,
          ],
          if (noneOpen) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Text(
              l10n.storeHoursIssueNoneOpen,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: ink.danger),
            ),
          ],
          const SizedBox(height: AgoraTokens.s16),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: action(
              l10n.storeHoursRemoveWeekly,
              Icons.close_rounded,
              () => _setWeeklyHoursOn(false),
              isDanger: true,
            ),
          ),
        ],
      ],
    );

    if (onboarding) {
      return _Panel(
        borderColor: blocked ? AgoraTokens.inkDanger : AgoraTokens.hairlineStrong,
        borderWidth:
            blocked ? AgoraTokens.focusRingWidth : AgoraTokens.hairlineWidth,
        child: content,
      );
    }
    return MerchantPanel(
      borderColor: blocked ? ink.danger : null,
      borderWidth: blocked ? AgoraTokens.focusRingWidth : null,
      child: content,
    );
  }

  Widget _buildSameEveryDaySwitch(
    AppLocalizations l10n,
    ({
      Color text,
      Color muted,
      Color danger,
      Color accent,
      Color hairline,
      Color fill,
    }) ink,
  ) {
    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _setSameEveryDay(!_hoursSameEveryDay),
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.storeHoursSameEveryDay,
                    style: ref
                        .localizedStyle(AgoraTokens.body135)
                        .copyWith(color: ink.text),
                  ),
                ),
                const SizedBox(width: kMerchantControlGap),
                Switch(
                  value: _hoursSameEveryDay,
                  onChanged: _setSameEveryDay,
                  thumbColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AgoraTokens.onAccent
                        : ink.muted,
                  ),
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AgoraTokens.accent
                        : ink.fill,
                  ),
                  trackOutlineColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? AgoraTokens.accent
                        : ink.hairline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One day (or "Every day"): its name, Closed / Open 24 hours / Set times,
  /// and for set times each range as two time buttons and a remove control,
  /// with "until 02:00 the next day" under a range that runs past midnight.
  /// "Closed" is not offered for every day at once: that is a week with no
  /// open times, which the save refuses (`_openingHoursBlocker`).
  Widget _buildOpeningDayRow({
    required bool onboarding,
    required OpeningDay day,
    required String label,
    required AppLocalizations l10n,
    required ({
      Color text,
      Color muted,
      Color danger,
      Color accent,
      Color hairline,
      Color fill,
    }) ink,
  }) {
    final ranges = _hoursDays[day]!;
    final closed = ranges.isEmpty;
    final allDay = _isAllDay(ranges);
    final hasTimes = !closed && !allDay;
    final issue = _dayOpeningHoursIssue(l10n, day);

    Widget chip(String text, bool selected, VoidCallback onTap) {
      return onboarding
          ? _CategoryChip(label: text, isSelected: selected, onTap: onTap)
          : MerchantChoiceChip(label: text, isSelected: selected, onTap: onTap);
    }

    Widget rangeRow(int index) {
      final range = ranges[index];
      final openText = formatOpeningMinute(range.open);
      final closeText = formatOpeningMinute(range.close);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _HoursTimeButton(
                text: openText,
                semanticLabel: '${l10n.storeHoursOpensAt} $openText',
                foreground: ink.text,
                border: ink.hairline,
                fill: ink.fill,
                onTap: () => _editOpeningRange(day, index, open: true),
              ),
              Text(
                '-',
                style: AgoraTokens.numerals(AgoraTokens.label125)
                    .copyWith(color: ink.muted),
              ),
              _HoursTimeButton(
                text: closeText,
                semanticLabel: '${l10n.storeHoursClosesAt} $closeText',
                foreground: ink.text,
                border: ink.hairline,
                fill: ink.fill,
                onTap: () => _editOpeningRange(day, index, open: false),
              ),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: AgoraTokens.icon19,
                  color: ink.muted,
                ),
                tooltip: l10n.remove,
                onPressed: () => _removeOpeningRange(day, index),
              ),
            ],
          ),
          if (range.overnight) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              l10n.storeHoursUntilNextDay(closeText),
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: ink.muted),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: ref
              .localizedStyle(AgoraTokens.label125)
              .copyWith(color: ink.text),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            if (!_hoursSameEveryDay)
              chip(l10n.storeHoursClosed, closed, () {
                if (!closed) _setDayRanges(day, const <OpeningRange>[]);
              }),
            chip(l10n.storeHoursOpen24h, allDay, () {
              if (!allDay) {
                _setDayRanges(day, const <OpeningRange>[OpeningRange.allDay]);
              }
            }),
            chip(l10n.storeHoursSetTimes, hasTimes, () {
              if (!hasTimes) _addOpeningRange(day, replace: true);
            }),
          ],
        ),
        if (hasTimes) ...<Widget>[
          for (var i = 0; i < ranges.length; i++) ...<Widget>[
            const SizedBox(height: 8),
            rangeRow(i),
          ],
          if (ranges.length < OpeningHours.maxRangesPerDay) ...<Widget>[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: onboarding
                  ? _PanelAction(
                      label: l10n.storeHoursAddTimes,
                      icon: Icons.add_rounded,
                      isPrimary: false,
                      onPressed: () => _addOpeningRange(day),
                    )
                  : MerchantPanelAction(
                      label: l10n.storeHoursAddTimes,
                      icon: Icons.add_rounded,
                      onPressed: () => _addOpeningRange(day),
                    ),
            ),
          ],
        ],
        if (issue != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            issue,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: ink.danger),
          ),
        ],
      ],
    );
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
    _hoursOutcome = null;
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

    // Optional, so not in `ValidatorProvider`. The field's formatter stops
    // typing past the limit; this catches a longer description already on the
    // store, which the formatter does not cut.
    if (_descriptionTooLong) {
      _showErrorFeedback(l10n.storeDescriptionTooLong);
      return;
    }

    // Weekly hours: a clash (also shown under its day) or a week with no open
    // times stops the save before anything is written.
    final hoursBlocker = _openingHoursBlocker(l10n);
    if (hoursBlocker != null) {
      _showErrorFeedback(hoursBlocker);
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
        // Trimmed; blank is '' (the column is NOT NULL). Null keeps the stored
        // description, see `_descriptionOwned`.
        description: _descriptionOwned ? _descriptionText : null,
      );
      createdStoreId = saveResult.store.id;
      createdStoreInThisAttempt = saveResult.created;

      // 3b. Weekly hours, only when the owner changed them
      // (`_openingHoursChanged`), with their own write once the row exists:
      // `saveStoreDraft` keeps the loaded row's hours as they were, and a
      // create sends none. `saveOpeningHours` never throws, because the catch
      // below deletes a store created in this attempt, and hours must not cost
      // an owner their store. The outcome is told in place of the success
      // message (`_showSuccessFeedback`).
      if (_openingHoursChanged) {
        _hoursOutcome = await store.saveOpeningHours(
          storeId: saveResult.store.id,
          hours: _openingHoursValue,
        );
      }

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
      // Only now, after the whole save: a create that fails later is rolled
      // back, and its retry must write the hours again.
      if (_hoursOutcome == OpeningHoursSaveOutcome.saved) {
        _initialOpeningHours = _openingHoursValue;
        _hoursLoaded = true;
      }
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
    // The store saved and its weekly hours did not. Said instead of the
    // success message, which would replace it (`SnackBarHelper` hides the
    // current snackbar), and before the page navigates away. Neither note
    // blocks: the rest of the store is saved.
    final AppLocalizations l10n = _callbackL10n;
    if (_hoursOutcome == OpeningHoursSaveOutcome.notMigrated ||
        _hoursOutcome == OpeningHoursSaveOutcome.failed) {
      SnackBarHelper.warning(
        context,
        _hoursOutcome == OpeningHoursSaveOutcome.notMigrated
            ? l10n.storeHoursNotSavedYet
            : l10n.storeHoursSaveFailed,
        duration: const Duration(seconds: 6),
      );
      return;
    }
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
  /// Going back means unsaying "I run a store", which is a role write rather
  /// than a pop, so back is never `Navigator.pop`: it is the switch-back dialog
  /// the footer's "Not a business owner?" link opens.
  ///
  /// First run (no customer profile): the step rail reads "Step 2 of 2" and
  /// there is no back arrow; the footer link is the door. A shopper who chose
  /// "Open a store" (feature 15) already has a customer profile, so this is not
  /// step 2 of anything: the rail is hidden and a back arrow opens the same
  /// dialog. The arrow is withheld while a save is running.
  Widget _buildOnboarding() {
    final bool fromShopperAccount = ref
            .watch(authUserStateProvider)
            .valueOrNull
            ?.profile
            ?.hasCustomerProfile ??
        false;
    return OnboardingScaffold(
      title: ref.l((l) => l.storeSetupTitle),
      subtitle: ref.l((l) => l.storeSetupSubtitle),
      stepLabel: fromShopperAccount ? null : ref.l((l) => l.step2of2),
      stepProgress: fromShopperAccount ? null : 1,
      onBack: fromShopperAccount && !_isProcessing
          ? () => _handleSwitchRole(context)
          : null,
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
              onSubmitted: (_) => _focusNext(_descriptionFocus),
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
            _buildDescriptionField(onboarding: true),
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
            _buildHoursField(
              onboarding: true,
              store: store,
              validators: validators,
              errorText: errorFor(
                validators.isHoursValid,
                (l) => l.workingHoursFormatIncorrect,
              ),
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
    final groups = _categoryGroups(selected);

    void choose(String token) => _chooseCategory(store, token);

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
        group(l10n.storeSetupCategoryDelivered, groups.delivered),
        const SizedBox(height: AgoraTokens.s16),
        group(l10n.storeSetupCategoryInStore, groups.inStore),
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

    final String body = _pinBody(l10n, hasPin);
    final String actionLabel = _pinActionLabel(l10n, hasPin);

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
          _OnDarkMaterial(child: _storeMediaUploader(l10n)),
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
  // The same form reached with `isOnboarding: false`: `/EditStoreProfilePage`
  // with the owner's store, and with no store from `/AddBusiness`, the
  // add-product gate and the legacy profile page (the save then creates one).
  // It is a themed page inside the app's own chrome, so it is drawn with the
  // owner form parts in `merchant_form_parts.dart` (the set the product,
  // catalogue, post and table forms use), in the onboarding composition's
  // sections, order and wording. Fields, validation, the location state
  // machine, the photo picker and the save are the ones above; only the paint
  // differs.

  Widget _buildDashboardForm() {
    final bool editing =
        widget.storeModel != null || widget.storeInfo != null;
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    return MerchantFormFrame(
      title: editing ? l10n.youEditStoreAction : l10n.storeSetupTitle,
      subtitle: l10n.storeSetupSubtitle,
      // The page had no way out but the system back. It is pushed from the
      // owner storefront, Settings and both dashboards, so it pops.
      onBack: Navigator.of(context).canPop() ? () => context.pop() : null,
      footer: _buildDashboardFooter(l10n, editing),
      // Scoped so a keystroke rebuilds the fields and not the frame: both of
      // these are ChangeNotifiers that fire on every character.
      child: Consumer(
        builder: (context, ref, _) {
          final store = ref.watch(storeNotifer);
          final validators = ref.watch(validatorProvider);
          final selectedCategory = ref.watch(selectedCategoryProvider);
          return _buildDashboardFields(store, validators, selectedCategory);
        },
      ),
    );
  }

  Widget _buildDashboardFields(
    StoreManager store,
    ValidatorProvider validators,
    String? selectedCategory,
  ) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    String? errorFor(bool isValid, String message) {
      if (!_submitted || isValid) return null;
      return message;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MerchantSection(
          title: l10n.storeSetupSectionStore,
          note: l10n.storeSetupSectionStoreNote,
          showRule: false,
          children: <Widget>[
            MerchantTextField(
              controller: _nameController,
              focusNode: _nameFocus,
              label: l10n.storeSetupNameLabel,
              hint: l10n.businessNameExample,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_descriptionFocus),
              errorText:
                  errorFor(validators.isNameValid, l10n.invalidBusinessName),
              onChanged: (v) {
                if (v.isNotEmpty) {
                  store.changeBusinessName(
                      v[0].toUpperCase() + v.substring(1).toLowerCase());
                }
                validators.validateBusinessName(v);
              },
            ),
            _buildDescriptionField(onboarding: false),
            _buildDashboardCategoryChooser(store, selectedCategory),
            _buildDashboardPhotoPanel(),
          ],
        ),
        MerchantSection(
          title: l10n.storeSetupSectionPlace,
          note: l10n.storeSetupSectionPlaceNote,
          children: <Widget>[
            MerchantTextField(
              controller: _addressController,
              focusNode: _addressFocus,
              label: l10n.physicalLocation,
              hint: l10n.addressHint,
              maxLines: 2,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_cityFocus),
              errorText: errorFor(
                validators.isAddressValid,
                l10n.pleaseProvideFullAddress,
              ),
              onChanged: (v) {
                store.cahangeBusinessAdress(v);
                validators.validateBusinessAddress(v);
              },
            ),
            MerchantTextField(
              controller: _cityController,
              focusNode: _cityFocus,
              label: l10n.cityServiceArea,
              hint: l10n.enterCity,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_phoneFocus),
              errorText:
                  errorFor(validators.isCityValid, l10n.cityNameTooShort),
              onChanged: (v) {
                store.changeCity(v);
                validators.validateBusinessCity(v);
              },
            ),
            _buildDashboardPinPanel(store),
          ],
        ),
        MerchantSection(
          title: l10n.storeSetupSectionReach,
          note: l10n.storeSetupSectionReachNote,
          children: <Widget>[
            MerchantTextField(
              controller: _phoneController,
              focusNode: _phoneFocus,
              label: l10n.storeContact,
              hint: l10n.storeSetupPhoneHint,
              helper: l10n.storeSetupOptional,
              keyboardType: TextInputType.phone,
              // Digits read left to right in both languages, as in onboarding.
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_webFocus),
              errorText:
                  errorFor(validators.isPhoneValid, l10n.invalidPhoneFormat),
              onChanged: (v) {
                store.changeBusinessPhone(v);
                validators.validateBusinessPhone(v);
              },
            ),
            MerchantTextField(
              controller: _webController,
              focusNode: _webFocus,
              label: l10n.emailWebAddress,
              hint: l10n.storeSetupEmailHint,
              helper: l10n.storeSetupOptional,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_hoursFocus),
              errorText:
                  errorFor(validators.isEmailValid, l10n.invalidEmailWebsite),
              onChanged: (v) {
                store.changeBusinessEmail(v);
                validators.validateBusinessEmail(v);
              },
            ),
            _buildHoursField(
              onboarding: false,
              store: store,
              validators: validators,
              errorText: errorFor(
                validators.isHoursValid,
                l10n.workingHoursFormatIncorrect,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// The onboarding chooser in the page's palette: the same two groups, the
  /// same stored English token, the label through `localizedCategoryTitle`.
  /// It replaces the dropdown this page used to draw.
  Widget _buildDashboardCategoryChooser(
    StoreManager store,
    String? selectedCategory,
  ) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final colorScheme = Theme.of(context).colorScheme;
    final selected = selectedCategory?.trim() ?? '';
    final groups = _categoryGroups(selected);
    final missing = _submitted && selected.isEmpty;

    Widget group(String label, List<String> tokens) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(label),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: kMerchantControlGap),
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              for (final token in tokens)
                MerchantChoiceChip(
                  label: localizedCategoryTitle(l10n, token),
                  isSelected: token == selected,
                  onTap: () => _chooseCategory(store, token),
                ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MerchantFieldHeading(
          label: l10n.storeSetupCategoryLabel,
          marker: selected.isEmpty ? l10n.storeSetupRequired : null,
          isMissing: missing,
        ),
        const SizedBox(height: 6),
        MerchantNote(text: l10n.storeSetupCategoryNote),
        const SizedBox(height: AgoraTokens.s14),
        group(l10n.storeSetupCategoryDelivered, groups.delivered),
        const SizedBox(height: AgoraTokens.s16),
        group(l10n.storeSetupCategoryInStore, groups.inStore),
        if (missing) ...<Widget>[
          const SizedBox(height: kMerchantControlGap),
          MerchantNote(
            text: l10n.storeSetupCategoryMissing,
            color: colorScheme.error,
          ),
        ],
      ],
    );
  }

  /// The onboarding pin panel in the page's palette. Same states, sentences
  /// and actions (`_pinBody`, `_pinActionLabel`), same location state machine.
  Widget _buildDashboardPinPanel(StoreManager store) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final colorScheme = Theme.of(context).colorScheme;
    final hasPin = store.hasValidCoordinates;
    final isError = _locationNeedsManualRetry;
    final Color accent = AgoraTokens.accentOn(context);
    final Color tint = isError
        ? colorScheme.error
        : hasPin
            ? accent
            : colorScheme.onSurfaceVariant;

    return MerchantPanel(
      borderColor: isError
          ? colorScheme.error
          : hasPin
              ? AgoraTokens.accent
              : null,
      borderWidth: isError || hasPin ? AgoraTokens.focusRingWidth : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (_isResolvingLocation)
                SizedBox(
                  width: AgoraTokens.icon19,
                  height: AgoraTokens.icon19,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                )
              else
                Icon(_locationIcon, size: AgoraTokens.icon20, color: tint),
              const SizedBox(width: kMerchantControlGap),
              Expanded(
                child: Text(
                  l10n.storeLocation,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              if (!hasPin)
                Text(
                  l10n.storeSetupRequired,
                  style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                        color: isError
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                ),
            ],
          ),
          const SizedBox(height: kMerchantControlGap),
          Text(
            _pinBody(l10n, hasPin),
            style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                  color:
                      isError ? colorScheme.error : colorScheme.onSurfaceVariant,
                ),
          ),
          if (hasPin) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _formatCoordinates(store),
              style: AgoraTokens.numerals(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
              textDirection: TextDirection.ltr,
            ),
          ],
          const SizedBox(height: AgoraTokens.s14),
          Wrap(
            spacing: kMerchantControlGap,
            runSpacing: kMerchantControlGap,
            children: <Widget>[
              MerchantPanelAction(
                label: _pinActionLabel(l10n, hasPin),
                icon: hasPin
                    ? Icons.refresh_rounded
                    : Icons.my_location_rounded,
                isPrimary: true,
                onPressed: _isResolvingLocation
                    ? null
                    : () => _ensureLocationReady(store, explicitRetry: true),
              ),
              if (_locationUiState == _LocationUiState.permissionDeniedForever)
                MerchantPanelAction(
                  label: l10n.storeSetupPinOpenSettings,
                  icon: Icons.settings_rounded,
                  onPressed: _openLocationSettings,
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The onboarding photo panel in the page's palette, around the same
  /// [MediaUploader] (`_storeMediaUploader`), which follows the theme here.
  Widget _buildDashboardPhotoPanel() {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final colorScheme = Theme.of(context).colorScheme;
    final missing = _submitted && !_hasMediaSelected;
    final hasStoredPhoto = (_finalMediaUrl ?? '').isNotEmpty;

    return MerchantPanel(
      borderColor: missing
          ? colorScheme.error
          : _hasMediaSelected
              ? AgoraTokens.accent
              : null,
      borderWidth:
          missing || _hasMediaSelected ? AgoraTokens.focusRingWidth : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantPanelHeader(
            icon: _hasMediaSelected
                ? Icons.check_circle_rounded
                : Icons.add_photo_alternate_outlined,
            title: l10n.storefrontBanner,
            tint: _hasMediaSelected
                ? AgoraTokens.accentOn(context)
                : missing
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
            marker: _hasMediaSelected ? null : l10n.storeSetupRequired,
            markerIsMissing: missing,
          ),
          const SizedBox(height: kMerchantControlGap),
          MerchantNote(text: l10n.storeSetupPhotoNote),
          if (hasStoredPhoto && _cachedMediaPath == null) ...<Widget>[
            const SizedBox(height: 6),
            MerchantNote(text: l10n.storeSetupPhotoOnFile),
          ],
          _storeMediaUploader(l10n),
        ],
      ),
    );
  }

  /// The pinned action, with the save's progress above it while it runs, as
  /// the product form's footer has it.
  Widget _buildDashboardFooter(AppLocalizations l10n, bool editing) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isProcessing) ...<Widget>[
          MerchantProgressLine(
            progress: _uploadProgress,
            status: _currentStepStatus,
          ),
          const SizedBox(height: AgoraTokens.s14),
        ],
        MerchantPrimaryButton(
          label: editing ? l10n.storeEditSave : l10n.storeSetupSubmit,
          isBusy: _isProcessing,
          onPressed: _handleProcess,
        ),
      ],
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
    this.inputFormatters,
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

  /// The description's length cap. See `MerchantTextField.inputFormatters`.
  final List<TextInputFormatter>? inputFormatters;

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
      inputFormatters: inputFormatters,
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

/// One end of an opening range: a time in Western digits, left to right in
/// both languages, that opens the 24-hour picker. Painted in the palette it is
/// given, so both compositions use it.
class _HoursTimeButton extends StatelessWidget {
  const _HoursTimeButton({
    required this.text,
    required this.semanticLabel,
    required this.foreground,
    required this.border,
    required this.fill,
    required this.onTap,
  });

  /// `HH:MM`, from `formatOpeningMinute`.
  final String text;

  /// "Opens at 09:00": the button's whole announcement.
  final String semanticLabel;

  final Color foreground;
  final Color border;
  final Color fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AgoraTokens.r11);
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s14),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: Border.all(color: border, width: AgoraTokens.hairlineWidth),
            ),
            // A Row, not an alignment: `Align` would stretch the button to
            // the whole line the `Wrap` hands it.
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  text,
                  style: AgoraTokens.numerals(AgoraTokens.label125)
                      .copyWith(color: foreground),
                  textDirection: TextDirection.ltr,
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
