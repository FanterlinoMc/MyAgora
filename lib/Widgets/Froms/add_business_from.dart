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
//   · HOURS (CTO, 2026-11-22; reverses the 2026-09-17 ruling that the text
//     is written only when the owner presses "Fill from weekly hours"). The
//     weekly editor (feature 11, `stores.opening_hours`, what "open now" is
//     computed from) is the one hours input. The free-text `working_hours`
//     column is still required by `ValidatorProvider` (4+ characters) and
//     still reaches shoppers verbatim (`NearMeStore.hoursLabel`, 2b), so it
//     is now WRITTEN FOR the owner: every change to the weekly hours rewrites
//     it with `buildOpeningHoursSummary` (`_afterWeeklyHoursChanged`), and
//     keeps the store manager and the validator in step exactly as typing
//     does. The text stays editable under the section's "More details", with
//     a note saying where it came from. Once the owner types in it, it is
//     theirs (`_hoursTextByHand`) and is never overwritten; clearing it hands
//     it back. A store opened for editing whose text is not the summary of
//     its own weekly hours (typically: text, and no weekly hours) counts as
//     hand-written, so its text is kept, never wiped. With no usable text, a
//     missing-hours refusal points at the weekly editor, not at the text.
//     The "Fill from weekly hours" button and its overwrite dialog are gone.
//   · The photo is the store's cover on its own page and its picture in the
//     ranking. It is required because `_handleProcess` refuses without it,
//     not because a form ought to have an upload in it.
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
//
// ARRANGEMENT (CTO, 2026-09-15: "more organized and reachable"; 2026-11-22:
//   "easier to fill and follow up without being confused"). One set of field
//   builders, arranged two ways, in both palettes:
//   · Steps: creating a store, at every width (onboarding, and
//     `/AddBusiness` with no store). Basics (name, category, the sub-type
//     right under it once a category is picked, photo; the description
//     under "More details") / Location (address, city, pin) / Hours &
//     contact (weekly hours, phone, e-mail; the hours text under "More
//     details") / Review (one row per answer with an Edit link, what is
//     still missing, then Create). A step bar on top ("Step 2 of 4 ·
//     Location", done steps ticked and tappable), Back and Next in the
//     pinned footer. Next checks its own step only; Create checks
//     everything again. Review is a step, not a section: `_StoreSection`
//     keeps the three sections every arrangement shares, and the step index
//     [_reviewStep] follows them.
//   · One page: editing a store, on any width. The same three sections in
//     the same order, with a jump bar (phone) or a section index (desktop),
//     and "N things left" by the action after a refused save. No Review.
//   Either way a refusal goes to the first thing to fix, in reading order:
//   its step, its "More details" group, then a scroll and focus
//   (`_revealField`). Which fields exist and in what order is `_StoreField`.

// `show File`: only the Review step's thumbnail of a picked photo, off the
// web (`kIsWeb` guards it; the web keeps the picked bytes in memory).
import 'dart:io' show File;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:myagoraz/helpers/streams_providers.dart'
    hide selectedCategoryProvider;
import 'package:myagoraz/Models/store.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
// `show`: intl also exports a `TextDirection`, and this file uses Flutter's.
import 'package:intl/intl.dart' show DateFormat;
import 'package:permission_handler/permission_handler.dart';

import '../../Models/opening_hours.dart';
import '../../config/store_sub_types.dart';
import '../../core/constants/store_categories.dart';
import '../../core/utils/store_type_resolver.dart' as resolver;
import '../../features/onboarding/onboarding_scaffold.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/remote_image_decode.dart';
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

/// A compact, one-line summary of a week's structured hours, in the language
/// [dayNames], [closedLabel] and [untilNextDay] are already in. Since
/// 2026-11-22 (CTO) the store form writes this into the free-text
/// `working_hours` field on every change to the weekly hours, unless the
/// owner has typed in that field (`_afterWeeklyHoursChanged`), and compares
/// a loaded store's text against it to tell written-for-you from
/// hand-written (`_prefillHoursTextOwnership`).
///
/// Consecutive days (week order, Saturday first — [OpeningDay.values]'s own
/// order) whose ranges are exactly equal join as one group, "Start–End
/// times"; a day on its own is just its name. A closed day prints
/// [closedLabel] where the times would go. Two or more ranges in one day join
/// with ", ". Times are Western digits, 24h, through [formatOpeningMinute]
/// (so an all-day range reads "00:00–24:00": the "24 hours" case needs no
/// wording of its own). An overnight range's close goes through
/// [untilNextDay] instead of a second time after a dash, so the sentence
/// carries the same words the weekly editor shows under that range
/// (`storeHoursUntilNextDay`) rather than a new one.
///
/// Pure Dart: no Flutter, no `intl`. [dayNames] is exactly seven strings,
/// aligned to [OpeningDay.values] — the caller reads them from
/// `DateFormat.E`/`EEEE` in the form's own language, as the weekly editor's
/// day rows already do (`_openingDayName`/`_openingDayShortName`). Verified
/// standalone: copied beside `Models/opening_hours.dart` into a temp
/// `dart run` script (merchant report, 2026-09-17).
String buildOpeningHoursSummary({
  required Map<OpeningDay, List<OpeningRange>> days,
  required List<String> dayNames,
  required String closedLabel,
  required String Function(String time) untilNextDay,
}) {
  assert(dayNames.length == OpeningDay.values.length);

  String rangeText(OpeningRange range) {
    final open = formatOpeningMinute(range.open);
    if (range.overnight) {
      return '$open ${untilNextDay(formatOpeningMinute(range.close))}';
    }
    return '$open–${formatOpeningMinute(range.close)}';
  }

  String valueText(OpeningDay day) {
    final ranges = days[day] ?? const <OpeningRange>[];
    return ranges.isEmpty ? closedLabel : ranges.map(rangeText).join(', ');
  }

  final values = <String>[for (final day in OpeningDay.values) valueText(day)];

  final groups = <String>[];
  var start = 0;
  for (var i = 1; i <= values.length; i++) {
    if (i == values.length || values[i] != values[start]) {
      final label = i - 1 == start
          ? dayNames[start]
          : '${dayNames[start]}–${dayNames[i - 1]}';
      groups.add('$label ${values[start]}');
      start = i;
    }
  }
  return groups.join(' · ');
}

enum _LocationUiState {
  idle,
  loading,
  success,
  permissionDenied,
  permissionDeniedForever,
  servicesDisabled,
  error,
}

/// The form's three groups, in order: Basics, Location, Hours & contact.
/// Creating a store walks them as steps, then the Review step
/// ([_reviewStep]); editing one draws them as sections of one page.
enum _StoreSection { store, place, reach }

/// The Review step's index: after the three sections. It is a step only,
/// never a section, so the page arrangement, the index and every rule over
/// `_StoreSection` stay as they were.
final int _reviewStep = _StoreSection.values.length;

/// How many steps creating a store has: the sections, then Review.
final int _stepCount = _StoreSection.values.length + 1;

/// Every control that can hold a save up, in reading order, with the section
/// it belongs to and whether it sits in that section's "More details" group.
/// The order is the order a refused Next, Create or Save looks for the first
/// thing to fix, and the order of the Review step's rows and its missing
/// list. (`storeName`, because an enum value may not be `name`.)
///
/// The weekly hours come before the hours text: the text is written from
/// them, so a missing text is fixed in the weekly editor (`_fieldBlocks`).
enum _StoreField {
  storeName(_StoreSection.store),
  category(_StoreSection.store),
  photo(_StoreSection.store),
  description(_StoreSection.store, moreDetails: true),
  address(_StoreSection.place),
  city(_StoreSection.place),
  pin(_StoreSection.place),
  weeklyHours(_StoreSection.reach),
  phone(_StoreSection.reach),
  email(_StoreSection.reach),
  hours(_StoreSection.reach, moreDetails: true);

  const _StoreField(this.section, {this.moreDetails = false});

  final _StoreSection section;
  final bool moreDetails;
}

/// Both palettes' colours: the onboarding `ink` roles, or the page's
/// `colorScheme` (`_formInk`).
typedef _FormInk = ({
  Color text,
  Color muted,
  Color faint,
  Color danger,
  Color accent,
  Color hairline,
  Color fill,
});

/// What one build of the fields reads: the palette, the arrangement, and the
/// watched form state.
typedef _FormPass = ({
  bool onboarding,
  bool steps,
  StoreManager store,
  ValidatorProvider validators,
  String? selectedCategory,
  AppLocalizations l10n,
});

/// How long moving to a step, a section or a field takes.
const Duration _revealDuration = Duration(milliseconds: 280);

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

  /// True once the hours text is the owner's own: typed into, or loaded
  /// with a store whose text is not the summary of its weekly hours
  /// (`_prefillHoursTextOwnership`). While false, every change to the weekly
  /// hours rewrites the text (`_afterWeeklyHoursChanged`). Typing the field
  /// empty sets it back to false, so clearing the text hands it back.
  bool _hoursTextByHand = false;

  /// The owner's sub-type pick (`stores.sub_type`, `lib/config/
  /// store_sub_types.dart`), or null. Prefilled only when the stored value
  /// belongs to the store's category (`subTypeBelongsTo`), and dropped when
  /// the owner chooses a category it does not belong to.
  String? _subTypeId;

  /// The pick the form was opened with, so an unchanged value is not
  /// rewritten (and an unmigrated database is not asked on every save).
  String? _initialSubTypeId;

  /// What the current save did with the sub-type. Read by the success
  /// message, after the hours' own note.
  OpeningHoursSaveOutcome? _subTypeOutcome;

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

  // --- Arrangement: steps, sections, and where an error is ---

  /// The step on show while a store is created (0–3; 3 is [_reviewStep]).
  int _step = 0;

  /// Where the Review step is drawn, to scroll it to its top.
  final GlobalKey _reviewKey = GlobalKey();

  /// Whether the last build drew steps. Read by the callbacks that move
  /// between steps or reveal a field, which run outside a build.
  bool _stepsActive = false;

  /// Sections whose errors are on show because their step's Next was
  /// refused. A Create or Save shows every section's through [_submitted].
  final Set<_StoreSection> _attemptedSections = <_StoreSection>{};

  /// "More details" groups the owner opened or closed, or that a reveal
  /// opened. Absent means undecided: see `_moreDetailsOpen`.
  final Map<_StoreSection, bool> _moreDetailsChoice = <_StoreSection, bool>{};

  /// Where each field and section is drawn, to scroll to it. Each is built
  /// exactly once in every arrangement (hidden steps included), so no key is
  /// ever in the tree twice.
  final Map<_StoreField, GlobalKey> _fieldKeys = <_StoreField, GlobalKey>{
    for (final field in _StoreField.values) field: GlobalKey(),
  };
  final Map<_StoreSection, GlobalKey> _sectionKeys =
      <_StoreSection, GlobalKey>{
    for (final section in _StoreSection.values) section: GlobalKey(),
  };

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
    _hoursFocus.addListener(_onHoursFocusChanged);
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
    _hoursFocus.removeListener(_onHoursFocusChanged);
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
      _prefillHoursTextOwnership();
      _prefillSubType(model.subType, model.categories);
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

    // A blank text over weekly hours that are set is written now; text the
    // owner wrote is left alone (`_hoursTextByHand`).
    _afterWeeklyHoursChanged();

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
      _prefillHoursTextOwnership();
      // Absent before `20261122_store_sub_type.sql`; then nothing is shown.
      _prefillSubType(
        data['sub_type']?.toString(),
        (data['category'] ?? data['categories'] ?? '').toString(),
      );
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

    _afterWeeklyHoursChanged();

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
    // A sub-type belongs to one category; a pick from another one is dropped.
    if (_subTypeId != null && !subTypeBelongsTo(_subTypeId, token)) {
      setState(() => _subTypeId = null);
    }
  }

  /// Called inside the populate methods' `setState`. Shows the stored value
  /// only when it is a known sub-type of the store's category; anything else
  /// (no column yet, an id this build does not know, a stale pick) shows
  /// nothing and is left as stored unless the owner picks.
  void _prefillSubType(String? stored, String categories) {
    final shown = subTypeBelongsTo(stored, categories)
        ? subTypeById(stored)?.id
        : null;
    _subTypeId = shown;
    _initialSubTypeId = shown;
  }

  /// Tapping the picked chip again clears the pick.
  void _chooseSubType(StoreSubType type) {
    setState(() => _subTypeId = _subTypeId == type.id ? null : type.id);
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
            ? l10n.storeFormPinMissing
            : _locationStatusMessage;
      case _LocationUiState.success:
      case _LocationUiState.idle:
        return hasPin ? l10n.storeFormPinReady : l10n.storeFormPinMissing;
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
        final errorText = _errorsShownFor(_StoreSection.store) && over
            ? l10n.storeDescriptionTooLong
            : null;
        final formatters = <TextInputFormatter>[
          LengthLimitingTextInputFormatter(_descriptionMaxLength),
        ];
        void onChanged(String _) => _descriptionOwned = true;

        final Widget field = _storeTextField(
          onboarding: onboarding,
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

  /// The hours text (`working_hours`), in either palette, under the Hours &
  /// contact section's "More details".
  ///
  /// Still required (`ValidatorProvider`, 4+ characters) and still shown to
  /// shoppers verbatim, but no longer typed first: since 2026-11-22 (CTO) it
  /// is written from the weekly hours (`_afterWeeklyHoursChanged`) until the
  /// owner types in it, and its helper line says which of the two it is.
  /// Typing makes it the owner's own (`_hoursTextByHand`); typing it empty
  /// hands it back, and it is written again when the field loses focus or
  /// the weekly hours change. Its error is shown only while it is the
  /// owner's own: a missing text that the weekly hours would write is the
  /// weekly editor's error (`_fieldBlocks`).
  Widget _buildHoursField(_FormPass pass) {
    final l10n = pass.l10n;
    final String text = _hoursController.text.trim();
    final String note = _hoursTextByHand
        ? l10n.storeFormHoursTextOwnNote
        : text.isEmpty
            ? l10n.storeFormHoursTextEmptyNote
            : l10n.storeFormHoursTextAutoNote;
    return _storeTextField(
      onboarding: pass.onboarding,
      controller: _hoursController,
      focusNode: _hoursFocus,
      label: l10n.storeFormHoursTextLabel,
      hint: l10n.enterHours,
      helper: note,
      maxLines: 3,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) {
        if (pass.steps) {
          _onNext(fromKeyboard: true);
        } else {
          FocusScope.of(context).unfocus();
        }
      },
      errorText: _hoursTextByHand
          ? _errorFor(
              _StoreSection.reach,
              pass.validators.isHoursValid,
              l10n.workingHoursFormatIncorrect,
            )
          : null,
      onChanged: (v) {
        final bool byHand = v.trim().isNotEmpty;
        if (byHand != _hoursTextByHand) {
          setState(() => _hoursTextByHand = byHand);
        }
        pass.store.changeWorkingHours(v);
        pass.validators.validateWorkingHours(v);
      },
    );
  }

  /// The weekly hours as one line in the form's language
  /// ([buildOpeningHoursSummary]), or null when they would not save or
  /// leave the store open no day of the week: nothing true to write.
  String? _weeklyHoursSummary() {
    final value = _openingHoursValue;
    if (value == null || value.validate() != null || value.closedAllWeek) {
      return null;
    }
    final locale = ref.read(currentLanguageProvider);
    final l10n = AppLocalizations(locale);
    return buildOpeningHoursSummary(
      days: value.days,
      dayNames: <String>[
        for (final day in OpeningDay.values)
          _openingDayShortName(day, locale),
      ],
      closedLabel: l10n.storeHoursClosed,
      untilNextDay: l10n.storeHoursUntilNextDay,
    );
  }

  /// Called inside the populate methods' `setState`, after the hours text
  /// and the weekly hours are loaded. A loaded text is the owner's own
  /// unless it is exactly the summary of the loaded weekly hours in the
  /// form's language, so a store with text and no weekly hours keeps its
  /// text. (Text written in the other language counts as the owner's own
  /// too, and is kept.)
  void _prefillHoursTextOwnership() {
    final String text = _hoursController.text.trim();
    if (text.isEmpty) {
      _hoursTextByHand = false;
      return;
    }
    _hoursTextByHand = text != _weeklyHoursSummary();
  }

  /// Writes the hours text from the weekly hours, unless the owner wrote it
  /// (`_hoursTextByHand`), and keeps the store manager and the validator in
  /// step exactly as typing does (`_buildHoursField`'s `onChanged`), since
  /// one global `ValidatorProvider` is read by every rule here. Weekly hours
  /// that cannot be summarised (off, a clash, nothing open) write an empty
  /// text rather than leave a stale one: the save then refuses, at the
  /// weekly editor. Runs after every weekly edit, after populating, when the
  /// text field loses focus, on the hours step's Next and before a save;
  /// it does nothing when the text is already right.
  void _afterWeeklyHoursChanged() {
    if (!mounted || _hoursTextByHand) return;
    final String text = _weeklyHoursSummary() ?? '';
    if (_hoursController.text == text) return;
    _hoursController.text = text;
    ref.read(storeNotifer).changeWorkingHours(text);
    ref.read(validatorProvider).validateWorkingHours(text);
  }

  /// A text typed empty is written again once the owner leaves the field,
  /// not while they are about to type their own.
  void _onHoursFocusChanged() {
    if (_hoursFocus.hasFocus) return;
    if (_hoursController.text.trim().isEmpty) _afterWeeklyHoursChanged();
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
    _afterWeeklyHoursChanged();
  }

  /// "Use for every day" on one day's row: its times, copied to all seven.
  /// The days stay separate, so one of them can still be changed after.
  void _copyDayToAll(OpeningDay day) {
    final ranges = <OpeningRange>[..._hoursDays[day]!];
    setState(() {
      for (final target in OpeningDay.values) {
        _hoursDays[target] = <OpeningRange>[...ranges];
      }
    });
    _afterWeeklyHoursChanged();
  }

  /// Opening the editor keeps whatever draft it had (the loaded hours, or the
  /// times set before "Remove"); a store with none starts with nothing set,
  /// so no time is ever saved that the owner did not pick.
  void _setWeeklyHoursOn(bool on) {
    setState(() => _hoursOn = on);
    _afterWeeklyHoursChanged();
  }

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
    _afterWeeklyHoursChanged();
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
    if (_openingHoursNoneOpen) return l10n.storeFormHoursNoneOpen;
    return null;
  }

  /// A changed week with no open times: see [_openingHoursBlocker].
  bool get _openingHoursNoneOpen =>
      (_openingHoursValue?.closedAllWeek ?? false) && _openingHoursChanged;

  /// A fixed 2024-01-01 UTC date advanced to [day]'s weekday, so no device
  /// zone or daylight-saving hour can move the day printed.
  static DateTime _openingDayReference(OpeningDay day) {
    var date = DateTime.utc(2024, 1, 1);
    while (date.weekday != day.dateTimeWeekday) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  /// The full weekday name in the app's language, from intl rather than seven
  /// keys. Used by each day's own row.
  static String _openingDayName(OpeningDay day, String locale) =>
      DateFormat.EEEE(locale).format(_openingDayReference(day));

  /// The short weekday name ("Sat"), for the hours text written from the
  /// weekly hours only (`_weeklyHoursSummary`).
  static String _openingDayShortName(OpeningDay day, String locale) =>
      DateFormat.E(locale).format(_openingDayReference(day));

  // --- Weekly hours: the editor ---

  /// A small text-and-icon action in either palette: `_PanelAction` on the
  /// dark onboarding canvas, `MerchantPanelAction` on the dashboard
  /// composition. The weekly editor's own actions ("Set weekly hours",
  /// "Remove weekly hours", "Use for every day").
  Widget _hoursAction(
    bool onboarding,
    String label,
    IconData icon,
    VoidCallback onPressed, {
    bool isDanger = false,
    bool isPrimary = false,
  }) {
    return onboarding
        ? _PanelAction(
            label: label,
            icon: icon,
            isPrimary: isPrimary,
            onPressed: onPressed,
          )
        : MerchantPanelAction(
            label: label,
            icon: icon,
            isDanger: isDanger,
            isPrimary: isPrimary,
            onPressed: onPressed,
          );
  }

  /// Both palettes' colours, for every part drawn in either composition.
  _FormInk _formInk(bool onboarding) {
    if (onboarding) {
      return (
        text: AgoraTokens.ink,
        muted: AgoraTokens.inkMuted,
        faint: AgoraTokens.inkFaint,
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
      faint: colorScheme.onSurfaceVariant,
      danger: colorScheme.error,
      accent: AgoraTokens.accentOn(context),
      // Redesign: rules are the line role (outlineVariant). The fill sits
      // inside white panels (switch track, time buttons), so it is the quiet
      // inset (surfaceContainer), never the panel's own white.
      hairline: colorScheme.outlineVariant,
      fill: colorScheme.surfaceContainer,
    );
  }

  /// The weekly editor, in a panel: the one hours input (CTO, 2026-11-22),
  /// so it carries no "Optional" marker.
  ///
  /// Closed, it is one sentence and "Set weekly hours" (the panel's primary).
  /// Open: "Same hours every day" (on for a new set, and for loaded hours
  /// that match every day), then one row for every day or seven rows in week
  /// order from Saturday, each with "Use for every day", then "Remove weekly
  /// hours". Every row is a `Wrap`, for the 240 a 320 screen leaves inside a
  /// panel. It is marked when the weekly hours would be refused, and when
  /// the hours text is missing and would be written from them
  /// (`_fieldBlocks`): either way, this is where the owner fixes it.
  Widget _buildWeeklyHoursEditor(_FormPass pass) {
    final bool onboarding = pass.onboarding;
    final locale = ref.watch(currentLanguageProvider);
    final l10n = AppLocalizations(locale);
    final ink = _formInk(onboarding);
    final bool shown = _errorsShownFor(_StoreSection.reach);
    final bool hoursMissing = shown &&
        _openingHoursBlocker(l10n) == null &&
        !_hoursTextByHand &&
        !pass.validators.isHoursValid;
    final bool blocked =
        (shown && _openingHoursBlocker(l10n) != null) || hoursMissing;
    final noneOpen = shown && _openingHoursNoneOpen;

    Widget action(
      String label,
      IconData icon,
      VoidCallback onPressed, {
      bool isDanger = false,
      bool isPrimary = false,
    }) =>
        _hoursAction(
          onboarding,
          label,
          icon,
          onPressed,
          isDanger: isDanger,
          isPrimary: isPrimary,
        );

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
          l10n.storeFormHoursWeeklyNote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: ink.muted),
        ),
        const SizedBox(height: AgoraTokens.s14),
        if (!_hoursOn) ...<Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: action(
              l10n.storeHoursSetWeekly,
              Icons.add_rounded,
              () => _setWeeklyHoursOn(true),
              isPrimary: true,
            ),
          ),
          if (hoursMissing) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Text(
              l10n.storeFormHoursMissing,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: ink.danger),
            ),
          ],
        ] else ...<Widget>[
          _buildSameEveryDaySwitch(l10n, ink),
          for (final row in rows) ...<Widget>[
            Divider(
              height: AgoraTokens.s22,
              thickness: AgoraTokens.hairlineWidth,
              color: ink.hairline,
            ),
            row,
          ],
          if (hoursMissing && !noneOpen) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Text(
              l10n.storeFormHoursMissing,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: ink.danger),
            ),
          ],
          if (noneOpen) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            Text(
              l10n.storeFormHoursNoneOpen,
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

  Widget _buildSameEveryDaySwitch(AppLocalizations l10n, _FormInk ink) {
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
                    // The light plum (onboarding canvas, dark theme) takes a
                    // dark thumb; the themed plum takes onPrimary (white).
                    (states) => states.contains(WidgetState.selected)
                        ? (ink.accent == AgoraTokens.accent
                            ? AgoraTokens.onAccent
                            : Theme.of(context).colorScheme.onPrimary)
                        : ink.muted,
                  ),
                  trackColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.selected)
                        ? ink.accent
                        : ink.fill,
                  ),
                  trackOutlineColor: WidgetStateProperty.resolveWith(
                    // Unselected: a control-strength edge (`onSurfaceVariant`
                    // on the page, `inkFaint` on the dark canvas).
                    (states) => states.contains(WidgetState.selected)
                        ? ink.accent
                        : ink.faint,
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
    required _FormInk ink,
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
        // Day by day only (in "Same hours every day" there is one row), and
        // only for a day that is open and has no clash: copying a closed day
        // to all seven would be a week with nothing open.
        if (!_hoursSameEveryDay && !closed && issue == null) ...<Widget>[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _hoursAction(
              onboarding,
              l10n.storeFormHoursCopyToAll,
              Icons.copy_all_rounded,
              () => _copyDayToAll(day),
            ),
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
    _subTypeOutcome = null;
    // The hours text written from the weekly hours is brought up to date
    // first (a no-op when it already is, or when the owner wrote it), so the
    // checks below read the text the save will send.
    _afterWeeklyHoursChanged();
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

    // Each refusal below also brings the first thing to fix, in reading
    // order, into view (its step, its "More details" group, the field
    // focused). The snackbar still names the first problem in this check's
    // own order; every problem is marked on the form. The pin is left out:
    // this check does not refuse for it, the location step below resolves it.
    if (!isBusinessValid) {
      _showErrorFeedback(_getValidationError(validators));
      _revealFirstBlocking(includePin: false);
      return;
    }

    // Optional, so not in `ValidatorProvider`. The field's formatter stops
    // typing past the limit; this catches a longer description already on the
    // store, which the formatter does not cut.
    if (_descriptionTooLong) {
      _showErrorFeedback(l10n.storeDescriptionTooLong);
      _revealFirstBlocking(includePin: false);
      return;
    }

    // Weekly hours: a clash (also shown under its day) or a week with no open
    // times stops the save before anything is written.
    final hoursBlocker = _openingHoursBlocker(l10n);
    if (hoursBlocker != null) {
      _showErrorFeedback(hoursBlocker);
      _revealFirstBlocking(includePin: false);
      return;
    }

    final selectedCategory = ref.read(selectedCategoryProvider);
    if (selectedCategory == null || selectedCategory.trim().isEmpty) {
      _showErrorFeedback(l10n.storeSetupCategoryMissing);
      _revealFirstBlocking(includePin: false);
      return;
    }

    if (!_hasMediaSelected) {
      _showErrorFeedback(l10n.pleaseSelectPhoto);
      _revealFirstBlocking(includePin: false);
      return;
    }

    setState(() {
      _isProcessing = true;
      _uploadProgress = 0.08;
    });

    String? createdStoreId;
    bool createdStoreInThisAttempt = false;
    String? uploadedObjectPath;
    // The field a failure below belongs to, brought into view with the error:
    // the pin while the location is read, the photo while it uploads. Null
    // for failures no field can fix (auth, the role check).
    _StoreField? failingField;

    try {
      // 2. Location Acquisition
      _updateStatus(l10n.pinpointingLocation);
      setState(() => _uploadProgress = 0.22);
      failingField = _StoreField.pin;
      final locationResolved = await _ensureLocationReady(store);
      if (!locationResolved && !store.hasValidCoordinates) {
        throw Exception(
          _locationStatusMessage,
        );
      }
      failingField = null;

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

      // 3c. The sub-type, only when the owner changed it, by the same rule
      // as the hours: its own write once the row exists (`toMap` omits a
      // null sub-type, so a clear needs it), never throwing, never blocking
      // the save; a database without `stores.sub_type` is told quietly.
      if (_subTypeId != _initialSubTypeId) {
        _subTypeOutcome = await store.saveSubType(
          storeId: saveResult.store.id,
          subTypeId: _subTypeId,
        );
      }

      // 4. Deferred Media Upload
      if (_cachedMediaPath != null && _cachedFileName != null) {
        uploadedObjectPath = _buildStoreImageObjectPath(saveResult.store.id);
        _updateStatus(l10n.uploadingIdentity);
        failingField = _StoreField.photo;
        await _uploadMedia(
          store: store,
          storeId: saveResult.store.id,
          objectPath: uploadedObjectPath,
        );
        failingField = null;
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
      final _StoreField? revealAfterFailure = failingField;
      if (revealAfterFailure != null) _revealField(revealAfterFailure);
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
      if (_subTypeOutcome == OpeningHoursSaveOutcome.saved) {
        _initialSubTypeId = _subTypeId;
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
    // A missing text that the weekly hours would write is the weekly
    // editor's to fix, and says so; a text the owner wrote is theirs.
    if (!validators.isHoursValid) {
      return _hoursTextByHand
          ? l10n.workingHoursFormatIncorrect
          : l10n.storeFormHoursMissing;
    }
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
    // The same for the sub-type. When both failed the hours note is the one
    // shown: one snackbar replaces the other, and an unmigrated database is
    // the usual cause of both. A database without `stores.sub_type` is not
    // the owner's fault and nothing they can fix, so it is told as a calm
    // note (info), not a warning; a failed write still warns.
    if (_subTypeOutcome == OpeningHoursSaveOutcome.notMigrated) {
      SnackBarHelper.info(
        context,
        l10n.storeFormSubTypeSavedLater,
        duration: const Duration(seconds: 6),
      );
      return;
    }
    if (_subTypeOutcome == OpeningHoursSaveOutcome.failed) {
      SnackBarHelper.warning(
        context,
        l10n.storeSubTypeSaveFailed,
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

    // Constraints, not MediaQuery, the way both frames branch: an embedded
    // host can hand this form a narrow box inside a wide window, and the
    // arrangement must then agree with the frame's own phone metrics rather
    // than put a side index into a 424 box.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= AgoraTokens.webBreakpoint;
        // Steps whenever a store is being created, at every width (CTO,
        // 2026-11-22). An owner editing a store has come to change one
        // thing, so editing stays one page.
        final bool steps = !_editing;
        _stepsActive = steps;

        return PopScope(
          // The system back walks the steps back before it leaves the page.
          canPop: !steps || _step == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop || _isProcessing) return;
            _goToStep(_step - 1);
          },
          child: widget.isOnboarding
              ? _buildOnboarding(steps)
              : _buildDashboardForm(steps, wide),
        );
      },
    );
  }

  // ── Arrangement: steps, sections, and the first thing to fix ───────────────
  //
  // One list, [_StoreField] in reading order, decides everything the
  // arrangements need: what a step's Next refuses, where a refused Create or
  // Save jumps, how many things are left, and which sections the step bar and
  // the index mark done. The rules are the save's own: `ValidatorProvider`
  // for the text fields, and the category, the photo, [_descriptionTooLong]
  // and [_openingHoursBlocker] as `_handleProcess` checks them. The pin is the
  // one addition: the save resolves a missing pin itself, so only a step's
  // Next refuses without one.

  bool get _editing => widget.storeModel != null || widget.storeInfo != null;

  /// Whether [section]'s errors are on show: after a refused Next on that
  /// step, or after any Create or Save.
  bool _errorsShownFor(_StoreSection section) =>
      _submitted || _attemptedSections.contains(section);

  String? _errorFor(_StoreSection section, bool isValid, String message) =>
      isValid || !_errorsShownFor(section) ? null : message;

  /// Whether [field] would stop a save as the form stands. Reads the
  /// validators without running them, so it is safe inside a build.
  bool _fieldBlocks(
    _StoreField field, {
    required StoreManager store,
    required ValidatorProvider validators,
    required String? category,
    required AppLocalizations l10n,
  }) {
    return switch (field) {
      _StoreField.storeName => !validators.isNameValid,
      _StoreField.category => (category ?? '').trim().isEmpty,
      _StoreField.photo => !_hasMediaSelected,
      _StoreField.description => _descriptionTooLong,
      _StoreField.address => !validators.isAddressValid,
      _StoreField.city => !validators.isCityValid,
      _StoreField.pin => !store.hasValidCoordinates,
      // The hours text is written from the weekly hours, so while it is not
      // the owner's own, a missing text is the weekly editor's to fix and is
      // counted there, once; the text blocks only when the owner wrote it.
      _StoreField.weeklyHours => _openingHoursBlocker(l10n) != null ||
          (!_hoursTextByHand && !validators.isHoursValid),
      _StoreField.hours => _hoursTextByHand && !validators.isHoursValid,
      // Optional: blank never blocks. The validators start false after
      // `reset()`, so a blank field is not asked.
      _StoreField.phone =>
        _phoneController.text.trim().isNotEmpty && !validators.isPhoneValid,
      _StoreField.email =>
        _webController.text.trim().isNotEmpty && !validators.isEmailValid,
    };
  }

  /// What blocks, in reading order: in [section], or in the whole form.
  List<_StoreField> _blockingFields({
    required StoreManager store,
    required ValidatorProvider validators,
    required String? category,
    required AppLocalizations l10n,
    _StoreSection? section,
  }) {
    return <_StoreField>[
      for (final field in _StoreField.values)
        if ((section == null || field.section == section) &&
            _fieldBlocks(
              field,
              store: store,
              validators: validators,
              category: category,
              l10n: l10n,
            ))
          field,
    ];
  }

  /// A step's Next: runs the validators for that step's text fields only
  /// (`validateAll` would also mark the product form's fields), then says
  /// what still blocks it.
  List<_StoreField> _checkSection(_StoreSection section) {
    final store = ref.read(storeNotifer);
    final validators = ref.read(validatorProvider);
    switch (section) {
      case _StoreSection.store:
        validators.validateBusinessName(_nameController.text);
      case _StoreSection.place:
        validators.validateBusinessAddress(_addressController.text);
        validators.validateBusinessCity(_cityController.text);
      case _StoreSection.reach:
        _afterWeeklyHoursChanged();
        validators.validateWorkingHours(_hoursController.text);
        validators.validateBusinessPhone(_phoneController.text);
        validators.validateBusinessEmail(_webController.text);
    }
    return _blockingFields(
      section: section,
      store: store,
      validators: validators,
      category: ref.read(selectedCategoryProvider),
      l10n: _callbackL10n,
    );
  }

  /// The node a revealed field takes focus on. Null for the controls that
  /// are not text: they are scrolled to, and the keyboard is put away.
  FocusNode? _focusNodeFor(_StoreField field) {
    return switch (field) {
      _StoreField.storeName => _nameFocus,
      _StoreField.description => _descriptionFocus,
      _StoreField.address => _addressFocus,
      _StoreField.city => _cityFocus,
      _StoreField.hours => _hoursFocus,
      _StoreField.phone => _phoneFocus,
      _StoreField.email => _webFocus,
      _StoreField.category ||
      _StoreField.photo ||
      _StoreField.pin ||
      _StoreField.weeklyHours =>
        null,
    };
  }

  /// The first thing typed on a step, focused when the keyboard's Next
  /// moved the owner there. Null where the step opens on a control that is
  /// not text (the weekly hours) or on no field at all (Review).
  FocusNode? _firstFocusOf(int step) {
    if (step >= _reviewStep) return null;
    return switch (_StoreSection.values[step]) {
      _StoreSection.store => _nameFocus,
      _StoreSection.place => _addressFocus,
      _StoreSection.reach => null,
    };
  }

  /// The footer's primary on a step, and the keyboard's Next on a step's
  /// last field. On Review it is Create.
  void _onNext({bool fromKeyboard = false}) {
    if (_isProcessing) return;
    if (_step >= _reviewStep) {
      _handleProcess();
      return;
    }
    _goToStep(_step + 1, focusFirst: fromKeyboard);
  }

  /// Back to any step, always. Forward only past steps with nothing
  /// missing: the first step that is not ready is shown with its errors,
  /// scrolled to its first problem.
  void _goToStep(int target, {bool focusFirst = false}) {
    if (_isProcessing) return;
    if (target < 0 || target >= _stepCount) return;
    if (target == _step) return;
    if (target < _step) {
      _showStep(target);
      return;
    }
    // Every step between is a section (Review is last), checked on its own.
    for (var index = _step; index < target; index++) {
      final blocking = _checkSection(_StoreSection.values[index]);
      if (blocking.isNotEmpty) {
        _revealField(blocking.first);
        return;
      }
    }
    _showStep(target, focus: focusFirst ? _firstFocusOf(target) : null);
  }

  /// Shows [step] from its top: the steps share one scroll view, so the
  /// offset the last step was left at would otherwise carry over.
  void _showStep(int step, {FocusNode? focus}) {
    setState(() => _step = step);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final GlobalKey key = step >= _reviewStep
          ? _reviewKey
          : _sectionKeys[_StoreSection.values[step]]!;
      final BuildContext? section = key.currentContext;
      final ScrollableState? scrollable =
          section == null ? null : Scrollable.maybeOf(section);
      scrollable?.position.animateTo(
        0,
        duration: _revealDuration,
        curve: Curves.easeOutCubic,
      );
      if (focus != null) {
        focus.requestFocus();
      } else {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
  }

  /// Shows [field]'s errors and brings it into view: its step first, its
  /// "More details" group opened, then, once that frame is laid out, a
  /// scroll to it and focus on it. The order matters: a hidden step has no
  /// layout to scroll to. [showErrors] false is the Review step's Edit link:
  /// the owner chose to change an answer, nothing was refused.
  void _revealField(_StoreField field, {bool showErrors = true}) {
    if (!mounted) return;
    setState(() {
      if (showErrors) _attemptedSections.add(field.section);
      if (_stepsActive) _step = field.section.index;
      if (field.moreDetails) _moreDetailsChoice[field.section] = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final FocusNode? node = _focusNodeFor(field);
      if (node == null) FocusManager.instance.primaryFocus?.unfocus();
      final BuildContext? target = _fieldKeys[field]!.currentContext;
      if (target != null) {
        await Scrollable.ensureVisible(
          target,
          alignment: 0.2,
          duration: _revealDuration,
          curve: Curves.easeOutCubic,
        );
      }
      if (!mounted) return;
      node?.requestFocus();
    });
  }

  /// A refused Create or Save: the first thing to fix, in reading order.
  /// [includePin] is false where the save has not refused for the pin,
  /// because it resolves a missing pin itself.
  void _revealFirstBlocking({bool includePin = true}) {
    final blocking = _blockingFields(
      store: ref.read(storeNotifer),
      validators: ref.read(validatorProvider),
      category: ref.read(selectedCategoryProvider),
      l10n: _callbackL10n,
    ).where((field) => includePin || field != _StoreField.pin);
    if (blocking.isNotEmpty) _revealField(blocking.first);
  }

  /// The index and the jump bar: scroll a section's heading to the top.
  void _jumpToSection(_StoreSection section) {
    final BuildContext? target = _sectionKeys[section]!.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: _revealDuration,
      curve: Curves.easeOutCubic,
    );
  }

  /// Whether a "More details" group is open. The owner's choice once made;
  /// before that, open when the group holds something, so an edit never
  /// hides a phone number or a description the store already has. That
  /// case is latched, without a setState, so emptying the field being typed
  /// in does not fold the group shut under the cursor.
  bool _moreDetailsOpen(_StoreSection section) {
    final bool? chosen = _moreDetailsChoice[section];
    if (chosen != null) return chosen;
    // Hours & contact's group holds the hours text, which is usually written
    // for the owner and needs no looking at: it opens on its own only when
    // the text is the owner's own.
    final bool holdsSomething = switch (section) {
      _StoreSection.store => _descriptionController.text.trim().isNotEmpty,
      _StoreSection.place => false,
      _StoreSection.reach => _hoursTextByHand,
    };
    if (holdsSomething) _moreDetailsChoice[section] = true;
    return holdsSomething;
  }

  _FormPass _formPass(
    WidgetRef ref, {
    required bool onboarding,
    required bool steps,
  }) {
    return (
      onboarding: onboarding,
      steps: steps,
      store: ref.watch(storeNotifer),
      validators: ref.watch(validatorProvider),
      selectedCategory: ref.watch(selectedCategoryProvider),
      l10n: AppLocalizations(ref.watch(currentLanguageProvider)),
    );
  }

  // ── The fields, once, for both palettes and both arrangements ──────────────

  /// One name per section, the same in the step bar, the jump bar, the
  /// index and the section heading.
  String _sectionTitle(AppLocalizations l10n, _StoreSection section) {
    return switch (section) {
      _StoreSection.store => l10n.storeFormStepBasics,
      _StoreSection.place => l10n.storeFormStepLocation,
      _StoreSection.reach => l10n.storeSetupSectionHours,
    };
  }

  /// One short line under each heading: what the owner gets from it.
  String _sectionNote(AppLocalizations l10n, _StoreSection section) {
    return switch (section) {
      _StoreSection.store => l10n.storeFormBasicsNote,
      _StoreSection.place => l10n.storeFormLocationNote,
      _StoreSection.reach => l10n.storeFormHoursNote,
    };
  }

  /// A step's name: its section's, or Review.
  String _stepTitle(AppLocalizations l10n, int step) => step >= _reviewStep
      ? l10n.storeFormStepReview
      : _sectionTitle(l10n, _StoreSection.values[step]);

  /// The three sections, as steps (one on show, the others kept built, then
  /// Review) or as one page.
  ///
  /// Hidden steps stay mounted, so nothing typed or picked is lost between
  /// steps and nothing is refilled from the store: [MediaUploader] keeps its
  /// picked file only while it is mounted. `Offstage` rather than an
  /// `IndexedStack`, which would size every step to the tallest; with
  /// `ExcludeFocus`, so a hidden step's fields leave the focus order, and
  /// `TickerMode` off, as the shells do for a hidden tab. Review holds no
  /// state of its own, so it is built only while it is on show.
  Widget _buildFormBody(_FormPass pass) {
    if (pass.steps) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final section in _StoreSection.values)
            Offstage(
              offstage: section.index != _step,
              child: TickerMode(
                enabled: section.index == _step,
                child: ExcludeFocus(
                  excluding: section.index != _step,
                  child: _buildSection(pass, section, showRule: false),
                ),
              ),
            ),
          if (_step >= _reviewStep) _buildReview(pass),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final section in _StoreSection.values)
          _buildSection(
            pass,
            section,
            showRule: section != _StoreSection.store,
          ),
      ],
    );
  }

  Widget _buildSection(
    _FormPass pass,
    _StoreSection section, {
    required bool showRule,
  }) {
    final String title = _sectionTitle(pass.l10n, section);
    final String note = _sectionNote(pass.l10n, section);
    final List<Widget> children = _sectionChildren(pass, section);
    return KeyedSubtree(
      key: _sectionKeys[section],
      child: pass.onboarding
          ? _StoreSetupSection(
              title: title,
              note: note,
              showRule: showRule,
              children: children,
            )
          : MerchantSection(
              title: title,
              note: note,
              showRule: showRule,
              children: children,
            ),
    );
  }

  /// Each section: required first, then its optional "More details".
  List<Widget> _sectionChildren(_FormPass pass, _StoreSection section) {
    final AppLocalizations l10n = pass.l10n;
    Widget slot(_StoreField field, Widget child) =>
        KeyedSubtree(key: _fieldKeys[field], child: child);

    switch (section) {
      case _StoreSection.store:
        return <Widget>[
          slot(_StoreField.storeName, _buildNameField(pass)),
          slot(_StoreField.category, _buildCategoryChooser(pass)),
          slot(_StoreField.photo, _buildPhotoPanel(pass)),
          _buildMoreDetails(
            pass,
            _StoreSection.store,
            summary: l10n.storeDescriptionLabel,
            children: <Widget>[
              slot(
                _StoreField.description,
                _buildDescriptionField(onboarding: pass.onboarding),
              ),
            ],
          ),
        ];
      case _StoreSection.place:
        // Typed first, pin last. Nothing reverse-geocodes, so the pin fills
        // neither field and nothing orders them; the typing costs nothing,
        // while the pin can raise a permission prompt that fails and needs a
        // retry or Settings, and its panel says why it matters right above
        // its button.
        return <Widget>[
          slot(_StoreField.address, _buildAddressField(pass)),
          slot(_StoreField.city, _buildCityField(pass)),
          slot(_StoreField.pin, _buildPinPanel(pass)),
        ];
      case _StoreSection.reach:
        // The weekly hours are the hours input; the text written from them
        // is under "More details", its closed row showing the text itself.
        final String hoursText = _hoursController.text.trim();
        return <Widget>[
          slot(_StoreField.weeklyHours, _buildWeeklyHoursEditor(pass)),
          slot(_StoreField.phone, _buildPhoneField(pass)),
          slot(_StoreField.email, _buildEmailField(pass)),
          _buildMoreDetails(
            pass,
            _StoreSection.reach,
            summary:
                hoursText.isEmpty ? l10n.storeFormHoursTextLabel : hoursText,
            // Not optional: it is written for the owner.
            showOptional: false,
            children: <Widget>[
              slot(_StoreField.hours, _buildHoursField(pass)),
            ],
          ),
        ];
    }
  }

  /// A text field in either palette.
  Widget _storeTextField({
    required bool onboarding,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required TextInputAction textInputAction,
    String? hint,
    String? helper,
    String? errorText,
    TextInputType? keyboardType,
    TextDirection? textDirection,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    ValueChanged<String>? onSubmitted,
  }) {
    if (onboarding) {
      return _StoreSetupField(
        controller: controller,
        focusNode: focusNode,
        label: label,
        hint: hint,
        helper: helper,
        errorText: errorText,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textDirection: textDirection,
        maxLines: maxLines,
        inputFormatters: inputFormatters,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      );
    }
    return MerchantTextField(
      controller: controller,
      focusNode: focusNode,
      label: label,
      hint: hint,
      helper: helper,
      errorText: errorText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );
  }

  // The keyboard chain. On a step, a step's last text field is its Next
  // (name; city; e-mail, or the hours text while "More details" is open).
  // On one page it moves to the next text field in reading order and the
  // last one puts the keyboard away. It is explicit rather than
  // `TextInputAction.next`'s traversal, which would land on a category chip.

  Widget _buildNameField(_FormPass pass) {
    final l10n = pass.l10n;
    return _storeTextField(
      onboarding: pass.onboarding,
      controller: _nameController,
      focusNode: _nameFocus,
      label: l10n.storeSetupNameLabel,
      hint: l10n.businessNameExample,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) {
        if (pass.steps) {
          _onNext(fromKeyboard: true);
        } else {
          _focusNext(_moreDetailsOpen(_StoreSection.store)
              ? _descriptionFocus
              : _addressFocus);
        }
      },
      errorText: _errorFor(
        _StoreSection.store,
        pass.validators.isNameValid,
        l10n.invalidBusinessName,
      ),
      onChanged: (v) {
        if (v.isNotEmpty) {
          pass.store
              .changeBusinessName(v[0].toUpperCase() + v.substring(1).toLowerCase());
        }
        pass.validators.validateBusinessName(v);
      },
    );
  }

  Widget _buildAddressField(_FormPass pass) {
    final l10n = pass.l10n;
    return _storeTextField(
      onboarding: pass.onboarding,
      controller: _addressController,
      focusNode: _addressFocus,
      label: l10n.storeFormAddressLabel,
      hint: l10n.addressHint,
      maxLines: 2,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => _focusNext(_cityFocus),
      errorText: _errorFor(
        _StoreSection.place,
        pass.validators.isAddressValid,
        l10n.pleaseProvideFullAddress,
      ),
      onChanged: (v) {
        pass.store.cahangeBusinessAdress(v);
        pass.validators.validateBusinessAddress(v);
      },
    );
  }

  Widget _buildCityField(_FormPass pass) {
    final l10n = pass.l10n;
    return _storeTextField(
      onboarding: pass.onboarding,
      controller: _cityController,
      focusNode: _cityFocus,
      label: l10n.storeFormCityLabel,
      hint: l10n.enterCity,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) {
        if (pass.steps) {
          _onNext(fromKeyboard: true);
        } else {
          _focusNext(_phoneFocus);
        }
      },
      errorText: _errorFor(
        _StoreSection.place,
        pass.validators.isCityValid,
        l10n.cityNameTooShort,
      ),
      onChanged: (v) {
        pass.store.changeCity(v);
        pass.validators.validateBusinessCity(v);
      },
    );
  }

  Widget _buildPhoneField(_FormPass pass) {
    final l10n = pass.l10n;
    return _storeTextField(
      onboarding: pass.onboarding,
      controller: _phoneController,
      focusNode: _phoneFocus,
      label: l10n.storeFormPhoneLabel,
      hint: l10n.storeSetupPhoneHint,
      helper: l10n.storeSetupOptional,
      keyboardType: TextInputType.phone,
      // A phone number's digits read left to right in both languages, the
      // way they are printed on a shopfront. Same call 2e made.
      textDirection: TextDirection.ltr,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => _focusNext(_webFocus),
      errorText: _errorFor(
        _StoreSection.reach,
        pass.validators.isPhoneValid,
        l10n.invalidPhoneFormat,
      ),
      onChanged: (v) {
        pass.store.changeBusinessPhone(v);
        pass.validators.validateBusinessPhone(v);
      },
    );
  }

  Widget _buildEmailField(_FormPass pass) {
    final l10n = pass.l10n;
    return _storeTextField(
      onboarding: pass.onboarding,
      controller: _webController,
      focusNode: _webFocus,
      label: l10n.emailWebAddress,
      hint: l10n.storeSetupEmailHint,
      helper: l10n.storeSetupOptional,
      keyboardType: TextInputType.emailAddress,
      textDirection: TextDirection.ltr,
      textInputAction: _moreDetailsOpen(_StoreSection.reach)
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: (_) {
        if (_moreDetailsOpen(_StoreSection.reach)) {
          _focusNext(_hoursFocus);
        } else if (pass.steps) {
          _onNext(fromKeyboard: true);
        } else {
          FocusScope.of(context).unfocus();
        }
      },
      errorText: _errorFor(
        _StoreSection.reach,
        pass.validators.isEmailValid,
        l10n.invalidEmailWebsite,
      ),
      onChanged: (v) {
        pass.store.changeBusinessEmail(v);
        pass.validators.validateBusinessEmail(v);
      },
    );
  }

  /// Both palettes' boxes for a panel.
  Widget _formPanel({
    required bool onboarding,
    required Widget child,
    Color? borderColor,
    double? borderWidth,
  }) {
    if (onboarding) {
      return _Panel(
        borderColor: borderColor ?? AgoraTokens.hairlineStrong,
        borderWidth: borderWidth ?? AgoraTokens.hairlineWidth,
        child: child,
      );
    }
    return MerchantPanel(
      borderColor: borderColor,
      borderWidth: borderWidth,
      child: child,
    );
  }

  Widget _formPanelAction({
    required bool onboarding,
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    bool isPrimary = false,
  }) {
    if (onboarding) {
      return _PanelAction(
        label: label,
        icon: icon,
        isPrimary: isPrimary,
        onPressed: onPressed,
      );
    }
    return MerchantPanelAction(
      label: label,
      icon: icon,
      isPrimary: isPrimary,
      onPressed: onPressed,
    );
  }

  /// A control's heading and its Required marker, in either palette. The
  /// text fields carry their own label; a chooser has to be given one.
  Widget _controlHeading(
    _FormInk ink, {
    required String label,
    required String? marker,
    required bool isMissing,
  }) {
    final String? note = marker;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: ink.text),
          ),
        ),
        if (note != null)
          Text(
            note,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: isMissing ? ink.danger : ink.muted),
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
  Widget _buildCategoryChooser(_FormPass pass) {
    final l10n = pass.l10n;
    final ink = _formInk(pass.onboarding);
    final selected = pass.selectedCategory?.trim() ?? '';
    final groups = _categoryGroups(selected);
    final missing = _errorsShownFor(_StoreSection.store) && selected.isEmpty;

    Widget group(String label, List<String> tokens) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(label),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: ink.muted),
          ),
          const SizedBox(height: kMerchantControlGap),
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              for (final token in tokens)
                pass.onboarding
                    ? _CategoryChip(
                        label: localizedCategoryTitle(l10n, token),
                        isSelected: token == selected,
                        onTap: () => _chooseCategory(pass.store, token),
                      )
                    : MerchantChoiceChip(
                        label: localizedCategoryTitle(l10n, token),
                        isSelected: token == selected,
                        onTap: () => _chooseCategory(pass.store, token),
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
        // Only optional controls are marked (CTO, 2026-11-22); a missing
        // category is told by the line under the chips.
        _controlHeading(
          ink,
          label: l10n.storeSetupCategoryLabel,
          marker: null,
          isMissing: missing,
        ),
        const SizedBox(height: 6),
        Text(
          l10n.storeFormCategoryNote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: ink.muted),
        ),
        const SizedBox(height: AgoraTokens.s14),
        group(l10n.storeFormCategoryDelivered, groups.delivered),
        const SizedBox(height: AgoraTokens.s16),
        group(l10n.storeFormCategoryInStore, groups.inStore),
        if (missing) ...<Widget>[
          const SizedBox(height: kMerchantControlGap),
          Text(
            l10n.storeSetupCategoryMissing,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: ink.danger),
          ),
        ],
        ..._buildSubTypePicker(pass, selected),
      ],
    );
  }

  /// The store's kind within its category (Pets → Food, Grooming, Vets …),
  /// optional, under the category chips in both compositions. Hidden when the
  /// chosen category has no sub-types (or none is chosen yet). Tapping the
  /// picked chip clears it. Saved after the row, by `_handleProcess` step 3c.
  List<Widget> _buildSubTypePicker(_FormPass pass, String categories) {
    final options = subTypesForStoreCategories(categories);
    if (options.isEmpty) return const <Widget>[];
    final l10n = pass.l10n;
    final ink = _formInk(pass.onboarding);
    final language = AppLocalizations.of(context)!.deviceLanguage;

    return <Widget>[
      const SizedBox(height: AgoraTokens.s18),
      _controlHeading(
        ink,
        label: l10n.storeSubTypeLabel,
        marker: l10n.storeSetupOptional,
        isMissing: false,
      ),
      const SizedBox(height: 6),
      Text(
        l10n.storeSubTypeNote,
        style: ref
            .localizedStyle(AgoraTokens.footnote115)
            .copyWith(color: ink.muted),
      ),
      const SizedBox(height: AgoraTokens.s14),
      Wrap(
        spacing: AgoraTokens.s10,
        runSpacing: AgoraTokens.s10,
        children: <Widget>[
          for (final type in options)
            pass.onboarding
                ? _CategoryChip(
                    label: subTypeLabel(type, language),
                    isSelected: type.id == _subTypeId,
                    onTap: () => _chooseSubType(type),
                  )
                : MerchantChoiceChip(
                    label: subTypeLabel(type, language),
                    isSelected: type.id == _subTypeId,
                    onTap: () => _chooseSubType(type),
                  ),
        ],
      ),
    ];
  }

  /// What the pin is for, and what it costs to skip it.
  ///
  /// The two consequences named here are the two the code actually enforces:
  /// `NearMeStore.hasPosition` (a (0,0) store is not on the map) and
  /// `checkoutFeeNoStoreLocation` (an unlocated store cannot be priced for
  /// delivery). The panel offers to read the device's position and nothing
  /// else — there is no manual latitude/longitude entry and no default centre,
  /// because a wrong pin prices deliveries wrongly.
  ///
  /// A missing pin is marked (border and icon in the danger colour) once the
  /// section's errors are on show; the body already says what is missing,
  /// and a failed read says so there too. No "Required" marker: only
  /// optional controls are marked (CTO, 2026-11-22).
  Widget _buildPinPanel(_FormPass pass) {
    final l10n = pass.l10n;
    final ink = _formInk(pass.onboarding);
    final store = pass.store;
    final hasPin = store.hasValidCoordinates;
    final isError = _locationNeedsManualRetry;
    final missing = !hasPin && _errorsShownFor(_StoreSection.place);

    final Color tint = isError || missing
        ? ink.danger
        : hasPin
            ? ink.accent
            : ink.muted;

    return _formPanel(
      onboarding: pass.onboarding,
      borderColor: isError || missing
          ? ink.danger
          : hasPin
              ? ink.accent
              : null,
      borderWidth: isError || missing || hasPin
          ? AgoraTokens.focusRingWidth
          : null,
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
                    valueColor: AlwaysStoppedAnimation<Color>(ink.accent),
                  ),
                )
              else
                Icon(_locationIcon, size: AgoraTokens.icon20, color: tint),
              const SizedBox(width: kMerchantControlGap),
              // Expanded against two fixed boxes: at the 240 floor the title
              // still has room, and nothing in this row can overflow.
              Expanded(
                child: Text(
                  l10n.storeFormPinTitle,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: ink.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: kMerchantControlGap),
          Text(
            _pinBody(l10n, hasPin),
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: isError || missing ? ink.danger : ink.muted),
          ),
          if (hasPin) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              _formatCoordinates(store),
              style: AgoraTokens.numerals(AgoraTokens.label125)
                  .copyWith(color: ink.faint),
              textDirection: TextDirection.ltr,
            ),
          ],
          const SizedBox(height: AgoraTokens.s14),
          Wrap(
            spacing: kMerchantControlGap,
            runSpacing: kMerchantControlGap,
            children: <Widget>[
              _formPanelAction(
                onboarding: pass.onboarding,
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
                _formPanelAction(
                  onboarding: pass.onboarding,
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

  /// The storefront photo.
  ///
  /// The picker itself is [MediaUploader] — the same cache-then-upload path the
  /// product and post forms use, and the reason this panel wraps it rather than
  /// replacing it. It reads its colours from `colorScheme`, which onboarding
  /// does not follow, so there it is handed a scheme built from the `ink`
  /// roles for the length of its subtree.
  Widget _buildPhotoPanel(_FormPass pass) {
    final l10n = pass.l10n;
    final ink = _formInk(pass.onboarding);
    final missing = _errorsShownFor(_StoreSection.store) && !_hasMediaSelected;
    final hasStoredPhoto = (_finalMediaUrl ?? '').isNotEmpty;

    return _formPanel(
      onboarding: pass.onboarding,
      borderColor: missing
          ? ink.danger
          : _hasMediaSelected
              ? ink.accent
              : null,
      borderWidth:
          missing || _hasMediaSelected ? AgoraTokens.focusRingWidth : null,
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
                    ? ink.accent
                    : missing
                        ? ink.danger
                        : ink.muted,
              ),
              const SizedBox(width: kMerchantControlGap),
              Expanded(
                child: Text(
                  l10n.storeFormPhotoTitle,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: ink.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: kMerchantControlGap),
          Text(
            l10n.storeFormPhotoNote,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: ink.muted),
          ),
          // The "Required" marker was the panel's only red text; with it
          // gone (only optional controls are marked), a missing photo says
          // so in words.
          if (missing) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.storeFormPhotoMissing,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: ink.danger),
            ),
          ],
          if (hasStoredPhoto && _cachedMediaPath == null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.storeSetupPhotoOnFile,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: ink.faint),
            ),
          ],
          pass.onboarding
              ? _OnDarkMaterial(child: _storeMediaUploader(l10n))
              : _storeMediaUploader(l10n),
        ],
      ),
    );
  }

  /// A section's optional fields, folded under one row.
  ///
  /// Closed, the row says what is inside ([summary]). It opens on its own
  /// when the store already has something in it ([_moreDetailsOpen]) and
  /// when a refused Next, Create or Save points at a field inside it
  /// ([_revealField]). While a field inside is wrong and its errors are on
  /// show, the row is drawn in the danger colour, so a closed group cannot
  /// hide a problem.
  Widget _buildMoreDetails(
    _FormPass pass,
    _StoreSection section, {
    required String summary,
    required List<Widget> children,
    bool showOptional = true,
  }) {
    final l10n = pass.l10n;
    final ink = _formInk(pass.onboarding);
    final bool open = _moreDetailsOpen(section);
    final bool hasError = _errorsShownFor(section) &&
        _StoreField.values.any(
          (field) =>
              field.section == section &&
              field.moreDetails &&
              _fieldBlocks(
                field,
                store: pass.store,
                validators: pass.validators,
                category: pass.selectedCategory,
                l10n: pass.l10n,
              ),
        );

    final Widget header = Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _moreDetailsChoice[section] = !open),
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: <Widget>[
                  Icon(
                    open
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: AgoraTokens.icon20,
                    color: hasError ? ink.danger : ink.muted,
                  ),
                  const SizedBox(width: kMerchantControlGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          l10n.storeSetupMoreDetails,
                          style: ref
                              .localizedStyle(AgoraTokens.title15)
                              .copyWith(
                                color: hasError ? ink.danger : ink.text,
                              ),
                        ),
                        if (!open) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.footnote115)
                                .copyWith(color: ink.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (showOptional) ...<Widget>[
                    const SizedBox(width: kMerchantControlGap),
                    Text(
                      l10n.storeSetupOptional,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: ink.muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        header,
        if (open)
          for (final child in children) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            child,
          ],
      ],
    );
  }

  // ── The Review step (creating only) ────────────────────────────────────────
  //
  // One row per answer, in `_StoreField` reading order, each with an Edit
  // link that goes to its step and field (`_revealField`, without marking
  // errors); above them, what is still missing, each a tap away; Create is
  // the footer's primary. Nothing here is a second copy of a field: the
  // rows read the controllers and the store, so no key and no
  // `MediaUploader` is ever built twice.

  /// A field's name, for the missing list.
  String _fieldLabel(AppLocalizations l10n, _StoreField field) {
    return switch (field) {
      _StoreField.storeName => l10n.storeSetupNameLabel,
      _StoreField.category => l10n.storeSetupCategoryLabel,
      _StoreField.photo => l10n.storeFormPhotoTitle,
      _StoreField.description => l10n.storeDescriptionLabel,
      _StoreField.address => l10n.storeFormAddressLabel,
      _StoreField.city => l10n.storeFormCityLabel,
      _StoreField.pin => l10n.storeFormPinTitle,
      _StoreField.weeklyHours => l10n.storeFormReviewHours,
      _StoreField.phone => l10n.storeFormPhoneLabel,
      _StoreField.email => l10n.emailWebAddress,
      _StoreField.hours => l10n.storeFormHoursTextLabel,
    };
  }

  Widget _buildReview(_FormPass pass) {
    final l10n = pass.l10n;
    final ink = _formInk(pass.onboarding);
    final store = pass.store;
    bool blocks(_StoreField field) => _fieldBlocks(
          field,
          store: store,
          validators: pass.validators,
          category: pass.selectedCategory,
          l10n: l10n,
        );
    final List<_StoreField> missing = _blockingFields(
      store: store,
      validators: pass.validators,
      category: pass.selectedCategory,
      l10n: l10n,
    );

    final String name = _nameController.text.trim();
    final String category = pass.selectedCategory?.trim() ?? '';
    final StoreSubType? subType = subTypeById(_subTypeId);
    final String categoryText = category.isEmpty
        ? ''
        : <String>[
            localizedCategoryTitle(l10n, category),
            if (subType != null) subTypeLabel(subType, l10n.deviceLanguage),
          ].join(' · ');
    final String description = _descriptionText;
    final String place = <String>[
      _addressController.text.trim(),
      _cityController.text.trim(),
    ].where((part) => part.isNotEmpty).join(' · ');
    final bool placeBlocks =
        blocks(_StoreField.address) || blocks(_StoreField.city);
    final String hours = _hoursController.text.trim();
    final bool hoursBlock =
        blocks(_StoreField.weeklyHours) || blocks(_StoreField.hours);
    final String phone = _phoneController.text.trim();
    final String email = _webController.text.trim();

    Widget divider() => Divider(
          height: AgoraTokens.s22,
          thickness: AgoraTokens.hairlineWidth,
          color: ink.hairline,
        );

    final List<Widget> rows = <Widget>[
      _reviewRow(
        pass,
        ink,
        label: l10n.storeFormPhotoTitle,
        value: _hasMediaSelected
            ? l10n.storeFormReviewPhotoAdded
            : l10n.storeFormReviewMissingValue,
        isMissing: !_hasMediaSelected,
        leading: _buildReviewThumbnail(ink),
        field: _StoreField.photo,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeSetupNameLabel,
        value: name.isEmpty ? l10n.storeFormReviewMissingValue : name,
        isMissing: blocks(_StoreField.storeName),
        field: _StoreField.storeName,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeSetupCategoryLabel,
        value: categoryText.isEmpty
            ? l10n.storeFormReviewMissingValue
            : categoryText,
        isMissing: blocks(_StoreField.category),
        field: _StoreField.category,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeDescriptionLabel,
        value: description.isEmpty ? l10n.storeFormReviewNotAdded : description,
        isEmpty: description.isEmpty,
        isMissing: blocks(_StoreField.description),
        field: _StoreField.description,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeFormAddressLabel,
        value: place.isEmpty ? l10n.storeFormReviewMissingValue : place,
        isMissing: placeBlocks,
        field: !blocks(_StoreField.address) && blocks(_StoreField.city)
            ? _StoreField.city
            : _StoreField.address,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeFormPinTitle,
        value: store.hasValidCoordinates
            ? l10n.storeFormReviewPinSet
            : l10n.storeFormReviewPinMissing,
        isMissing: !store.hasValidCoordinates,
        field: _StoreField.pin,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeFormReviewHours,
        value: hours.isEmpty ? l10n.storeFormReviewMissingValue : hours,
        isMissing: hoursBlock,
        // The weekly editor, unless the owner wrote the text and it is the
        // text that is wrong.
        field: blocks(_StoreField.hours)
            ? _StoreField.hours
            : _StoreField.weeklyHours,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.storeFormPhoneLabel,
        value: phone.isEmpty ? l10n.storeFormReviewNotAdded : phone,
        isEmpty: phone.isEmpty,
        isMissing: blocks(_StoreField.phone),
        valueDirection: phone.isEmpty ? null : TextDirection.ltr,
        field: _StoreField.phone,
      ),
      _reviewRow(
        pass,
        ink,
        label: l10n.emailWebAddress,
        value: email.isEmpty ? l10n.storeFormReviewNotAdded : email,
        isEmpty: email.isEmpty,
        isMissing: blocks(_StoreField.email),
        valueDirection: email.isEmpty ? null : TextDirection.ltr,
        field: _StoreField.email,
      ),
    ];

    final Widget status = missing.isEmpty
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.check_circle_rounded,
                size: AgoraTokens.icon20,
                color: ink.accent,
              ),
              const SizedBox(width: kMerchantControlGap),
              Expanded(
                child: Text(
                  l10n.storeFormReviewReady,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: ink.text),
                ),
              ),
            ],
          )
        : _formPanel(
            onboarding: pass.onboarding,
            borderColor: ink.danger,
            borderWidth: AgoraTokens.focusRingWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.error_outline_rounded,
                      size: AgoraTokens.icon20,
                      color: ink.danger,
                    ),
                    const SizedBox(width: kMerchantControlGap),
                    Expanded(
                      child: Text(
                        l10n.storeFormReviewMissingTitle,
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(color: ink.danger),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                for (final field in missing)
                  _buildMissingEntry(ink, _fieldLabel(l10n, field), field),
              ],
            ),
          );

    final List<Widget> children = <Widget>[
      status,
      _formPanel(
        onboarding: pass.onboarding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < rows.length; i++) ...<Widget>[
              if (i > 0) divider(),
              rows[i],
            ],
          ],
        ),
      ),
    ];

    final String title = l10n.storeFormStepReview;
    final String note = l10n.storeFormReviewNote;
    return KeyedSubtree(
      key: _reviewKey,
      child: pass.onboarding
          ? _StoreSetupSection(
              title: title,
              note: note,
              showRule: false,
              children: children,
            )
          : MerchantSection(
              title: title,
              note: note,
              showRule: false,
              children: children,
            ),
    );
  }

  /// One answer: its name, what was given (or "Not added" for an optional
  /// one, or a missing mark), and Edit, which goes to [field].
  Widget _reviewRow(
    _FormPass pass,
    _FormInk ink, {
    required String label,
    required String value,
    required _StoreField field,
    bool isMissing = false,
    bool isEmpty = false,
    Widget? leading,
    TextDirection? valueDirection,
  }) {
    final l10n = pass.l10n;
    final Color valueColor = isMissing
        ? ink.danger
        : isEmpty
            ? ink.muted
            : ink.text;
    final Widget? lead = leading;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (lead != null) ...<Widget>[
          lead,
          const SizedBox(width: AgoraTokens.s14),
        ],
        // Expanded against the Edit link: a long answer wraps (three lines,
        // then ellipsis) instead of pushing the link off the row.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: ref
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: ink.muted),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textDirection: valueDirection,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: valueColor),
              ),
            ],
          ),
        ),
        const SizedBox(width: kMerchantControlGap),
        Semantics(
          button: true,
          label: l10n.storeFormReviewEditField(label),
          excludeSemantics: true,
          child: TextButton(
            onPressed: _isProcessing
                ? null
                : () => _revealField(field, showErrors: false),
            style: TextButton.styleFrom(
              foregroundColor: ink.accent,
              minimumSize: const Size(0, AgoraTokens.minTarget),
              padding:
                  const EdgeInsets.symmetric(horizontal: AgoraTokens.s10),
            ),
            child: Text(
              l10n.edit,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: ink.accent, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  /// One line of the missing list: a tap goes to that field, with its
  /// errors on show.
  Widget _buildMissingEntry(_FormInk ink, String label, _StoreField field) {
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isProcessing ? null : () => _revealField(field),
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: ref
                        .localizedStyle(AgoraTokens.body135)
                        .copyWith(color: ink.text),
                  ),
                ),
                // Declares `matchTextDirection`: points the reading way.
                Icon(
                  Icons.chevron_right_rounded,
                  size: AgoraTokens.icon20,
                  color: ink.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The photo as it will be saved: the picked file (bytes in memory on the
  /// web, a cached file elsewhere) or the store's stored photo, decoded at
  /// the box's size (`coverDecodeWidth`; the stored photo through
  /// `remoteImageWebRender`, which honours it on the web). A video, or no
  /// photo, is an icon.
  Widget _buildReviewThumbnail(_FormInk ink) {
    const double size = 56;
    Widget placeholder(IconData icon) => ColoredBox(
          color: ink.fill,
          child: Center(
            child: Icon(icon, size: AgoraTokens.icon20, color: ink.muted),
          ),
        );
    final int? decode = coverDecodeWidth(context, size, size);
    final String? picked = _cachedMediaPath;
    final String stored = _finalMediaUrl ?? '';

    Widget image;
    if (picked != null) {
      if (_isVideo) {
        image = placeholder(Icons.videocam_rounded);
      } else if (kIsWeb) {
        final bytes = MediaUploaderHelper.getWebMedia(picked);
        image = bytes == null
            ? placeholder(Icons.image_rounded)
            : Image.memory(
                bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: decode,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => placeholder(Icons.image_rounded),
              );
      } else {
        image = Image.file(
          File(picked),
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: decode,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => placeholder(Icons.image_rounded),
        );
      }
    } else if (stored.isNotEmpty) {
      image = CachedNetworkImage(
        imageUrl: stored,
        width: size,
        height: size,
        fit: BoxFit.cover,
        memCacheWidth: decode,
        imageRenderMethodForWeb: remoteImageWebRender,
        placeholder: (_, __) => placeholder(Icons.image_rounded),
        errorWidget: (_, __, ___) => placeholder(Icons.image_rounded),
      );
    } else {
      image = placeholder(Icons.add_photo_alternate_outlined);
    }

    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: SizedBox(width: size, height: size, child: image),
      ),
    );
  }

  /// Editing's navigation: the three sections as labelled segments (the
  /// phone's jump bar), or, [vertical], as the desktop index. Creating uses
  /// [_buildStepBar].
  ///
  /// Done means nothing in the section blocks a save, read live, so a mark
  /// comes and goes as fields are filled. A segment is a bar over a label
  /// that may take two lines and has no fixed height: at 320 each of three
  /// gets about 88px (see the report's width arithmetic).
  Widget _buildSectionNav({
    required bool onboarding,
    required ValueChanged<_StoreSection> onTap,
    bool vertical = false,
  }) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? _) {
        final pass = _formPass(ref, onboarding: onboarding, steps: false);
        final l10n = pass.l10n;
        final ink = _formInk(onboarding);
        bool isDone(_StoreSection section) => _blockingFields(
              section: section,
              store: pass.store,
              validators: pass.validators,
              category: pass.selectedCategory,
              l10n: l10n,
            ).isEmpty;
        if (vertical) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final section in _StoreSection.values)
                _SectionIndexEntry(
                  label: _sectionTitle(l10n, section),
                  doneLabel: l10n.done,
                  isDone: isDone(section),
                  ink: ink,
                  onTap: () => onTap(section),
                ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final section in _StoreSection.values) ...<Widget>[
              if (section.index > 0) const SizedBox(width: 6),
              Expanded(
                child: _SectionSegment(
                  label: _sectionTitle(l10n, section),
                  semanticLabel: <String>[
                    _sectionTitle(l10n, section),
                    if (isDone(section)) l10n.done,
                  ].join(', '),
                  isDone: isDone(section),
                  isCurrent: false,
                  ink: ink,
                  onTap: () => onTap(section),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  /// Creating's step bar, at every width: "Step 2 of 4 · Location" over
  /// four segments (the three sections, then Review).
  ///
  /// The current step is a filled ring; a section with nothing left to fix
  /// is ticked, read live, so a tick comes and goes as fields are filled.
  /// Review is never ticked: it is done when the store is created. Every
  /// segment is tappable: back always, forward through `_goToStep`, which
  /// stops at the first step with something missing. Four segments at 320
  /// get (276 − 3 × 6) ÷ 4 ≈ 64 each, so a label may take its two lines
  /// ("Hours & contact"); the line above names the current step in full.
  Widget _buildStepBar({required bool onboarding}) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? _) {
        final pass = _formPass(ref, onboarding: onboarding, steps: true);
        final l10n = pass.l10n;
        final ink = _formInk(onboarding);
        bool isDone(int step) =>
            step < _reviewStep &&
            _blockingFields(
              section: _StoreSection.values[step],
              store: pass.store,
              validators: pass.validators,
              category: pass.selectedCategory,
              l10n: l10n,
            ).isEmpty;
        final int current = _step;
        final String where =
            '${l10n.reviewStepOf(current + 1, _stepCount)} · '
            '${_stepTitle(l10n, current)}';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(
              liveRegion: true,
              child: Text(
                where,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label12)
                    .copyWith(color: ink.text, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (var step = 0; step < _stepCount; step++) ...<Widget>[
                  if (step > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _SectionSegment(
                      label: _stepTitle(l10n, step),
                      semanticLabel: <String>[
                        l10n.reviewStepOf(step + 1, _stepCount),
                        _stepTitle(l10n, step),
                        if (isDone(step)) l10n.done,
                      ].join(', '),
                      isDone: isDone(step),
                      isCurrent: step == current,
                      ink: ink,
                      onTap: () => _goToStep(step),
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }

  /// "3 things left", beside Create or Save once one has been refused. It
  /// counts what `_handleProcess` and the pin would still refuse, and a tap
  /// goes to the first of them.
  Widget _buildThingsLeft({required bool onboarding}) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? _) {
        final pass = _formPass(ref, onboarding: onboarding, steps: false);
        final AppLocalizations l10n = pass.l10n;
        if (!_submitted || _isProcessing) return const SizedBox.shrink();
        final int count = _blockingFields(
          store: pass.store,
          validators: pass.validators,
          category: pass.selectedCategory,
          l10n: l10n,
        ).length;
        if (count == 0) return const SizedBox.shrink();
        final ink = _formInk(onboarding);
        return Padding(
          padding: const EdgeInsets.only(bottom: kMerchantControlGap),
          child: Semantics(
            button: true,
            liveRegion: true,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _revealFirstBlocking,
                borderRadius: BorderRadius.circular(AgoraTokens.r8),
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(minHeight: AgoraTokens.minTarget),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline_rounded,
                        size: AgoraTokens.icon17,
                        color: ink.danger,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.storeFormThingsLeft(count, '$count'),
                          style: ref
                              .localizedStyle(AgoraTokens.label12)
                              .copyWith(color: ink.danger),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// A step's footer: Back and Next (Create on Review), with the save's
  /// progress above them while it runs.
  ///
  /// Back is hidden where it would do nothing: on the first step when
  /// [firstStepBack] is null. Next takes three fifths of the row and Back
  /// two; see [_StepButton] for why neither label can overflow.
  Widget _buildStepFooter({
    required bool onboarding,
    VoidCallback? firstStepBack,
  }) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final bool last = _step >= _reviewStep;
    final VoidCallback? back =
        _step > 0 ? () => _goToStep(_step - 1) : firstStepBack;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isProcessing) ...<Widget>[
          onboarding
              ? _buildOnboardingProgress()
              : MerchantProgressLine(
                  progress: _uploadProgress,
                  status: _currentStepStatus,
                ),
          const SizedBox(height: AgoraTokens.s14),
        ],
        Row(
          children: <Widget>[
            if (back != null) ...<Widget>[
              Expanded(
                flex: 2,
                child: _StepButton(
                  onboarding: onboarding,
                  label: l10n.back,
                  icon: Icons.arrow_back_rounded,
                  isPrimary: false,
                  onPressed: _isProcessing ? null : back,
                ),
              ),
              const SizedBox(width: kMerchantControlGap),
            ],
            Expanded(
              flex: 3,
              child: _StepButton(
                onboarding: onboarding,
                label: last ? l10n.storeSetupSubmit : l10n.next,
                icon: last ? null : Icons.arrow_forward_rounded,
                iconAfterLabel: true,
                isPrimary: true,
                isBusy: _isProcessing,
                onPressed: _onNext,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── The onboarding composition ─────────────────────────────────────────────

  /// The frame is `OnboardingScaffold`: 4h's value panel beside this form above
  /// [AgoraTokens.webBreakpoint], 2i's stacked treatment below it. It owns the
  /// heading, the step rail and the page padding, and it scrolls [child]
  /// against a pinned [footer] — so nothing here adds a scroll view of its own.
  ///
  /// Going back out of setup means unsaying "I run a store", which is a role
  /// write rather than a pop, so it is never `Navigator.pop`: it is the
  /// switch-back dialog the footer's "Not a business owner?" link opens.
  ///
  /// Creating (every width since 2026-11-22): four steps, and the step bar
  /// at the top of the form is the only progress drawn. The frame keeps its
  /// value panel above the breakpoint; its rail is hidden on both paths,
  /// because "Step 2 of 2" beside "2 of 4" would be two answers to one
  /// question. The frame's back arrow is hidden too: Back is in the footer,
  /// and on the first step it opens the dialog for a shopper who chose "Open
  /// a store" (feature 15), while first run has no Back and keeps the link.
  ///
  /// The one-page arrangement (`steps` false) is reached only if this
  /// composition is handed a store to edit, which no route does today. It
  /// keeps first run's "Step 2 of 2", the shopper's back arrow and the
  /// section index in the pinned footer, as before.
  Widget _buildOnboarding(bool steps) {
    final bool fromShopperAccount = ref
            .watch(authUserStateProvider)
            .valueOrNull
            ?.profile
            ?.hasCustomerProfile ??
        false;
    final bool showRail = !steps && !fromShopperAccount;
    final AppLocalizations l10n =
        AppLocalizations(ref.watch(currentLanguageProvider));
    return OnboardingScaffold(
      title: l10n.storeSetupTitle,
      subtitle: l10n.storeFormSubtitle,
      stepLabel: showRail ? ref.l((l) => l.step2of2) : null,
      stepProgress: showRail ? 1 : null,
      onBack: !steps && fromShopperAccount && !_isProcessing
          ? () => _handleSwitchRole(context)
          : null,
      footer: steps
          ? _buildOnboardingStepFooter(fromShopperAccount)
          : _buildOnboardingFooter(fromShopperAccount),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (steps) ...<Widget>[
                  _buildStepBar(onboarding: true),
                  const SizedBox(height: AgoraTokens.s22),
                ],
                // Scoped so a keystroke rebuilds this column and not the
                // frame: both of these are ChangeNotifiers that fire on every
                // character.
                Consumer(
                  builder: (BuildContext context, WidgetRef ref, Widget? _) =>
                      _buildFormBody(
                    _formPass(ref, onboarding: true, steps: steps),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The steps' footer: Back and Next, then the way out on the first step
  /// of first run, or the reassurance under Create on Review.
  Widget _buildOnboardingStepFooter(bool fromShopperAccount) {
    final bool last = _step >= _reviewStep;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildStepFooter(
          onboarding: true,
          firstStepBack: fromShopperAccount
              ? () => _handleSwitchRole(context)
              : null,
        ),
        if (!_isProcessing && _step == 0 && !fromShopperAccount) ...<Widget>[
          const SizedBox(height: 6),
          _buildSwitchBackLink(),
        ],
        // A shopper resuming "Open a store" can leave from any step and stay
        // a shopper (fix pass D). Their step-0 Back is the switch-back dialog.
        if (!_isProcessing && fromShopperAccount) ...<Widget>[
          const SizedBox(height: 6),
          _buildFinishLaterLink(),
        ],
        if (!_isProcessing && last) ...<Widget>[
          const SizedBox(height: _controlGap),
          _buildSetupFootnote(),
        ],
      ],
    );
  }

  /// The desktop footer: the section index, then the primary button, what
  /// happens next under it, and — while a save is running — the step it has
  /// reached.
  ///
  /// The progress lives here rather than at the top of the form because the
  /// owner presses the button from the bottom of a long scroll, and a progress
  /// bar 1,100px above the press is a progress bar nobody sees. The index is
  /// here for the same reason: the frame's 460 column has no room beside it
  /// for a side index (a 180 index would leave the fields 256 at 1024), and
  /// this is the one place the frame pins.
  Widget _buildOnboardingFooter(bool fromShopperAccount) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _buildSectionNav(onboarding: true, onTap: _jumpToSection),
        const SizedBox(height: AgoraTokens.s14),
        if (_isProcessing) ...<Widget>[
          _buildOnboardingProgress(),
          const SizedBox(height: AgoraTokens.s14),
        ],
        _buildThingsLeft(onboarding: true),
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
          _buildSetupFootnote(),
          const SizedBox(height: 2),
          if (fromShopperAccount)
            // Wrap, not Row: two links with the Arabic labels can outgrow the
            // 460 column, and a Wrap follows the reading direction.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _buildSwitchBackLink(centered: false),
                _buildFinishLaterLink(centered: false),
              ],
            )
          else
            _buildSwitchBackLink(),
        ],
      ],
    );
  }

  Widget _buildSetupFootnote() {
    return Text(
      ref.l((l) => l.storeSetupFootnote),
      textAlign: TextAlign.center,
      style: ref
          .localizedStyle(AgoraTokens.footnote115)
          .copyWith(color: AgoraTokens.inkMuted),
    );
  }

  /// "Not a business owner?": the switch-back dialog.
  ///
  /// [centered] false returns the bare button, for a [Wrap] that places it
  /// (an [Align] there would take the whole line).
  Widget _buildSwitchBackLink({bool centered = true}) {
    final Widget link = TextButton(
      onPressed: () => _handleSwitchRole(context),
      style: _footerLinkStyle,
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
    );
    return centered ? Align(alignment: Alignment.center, child: link) : link;
  }

  /// The quiet footer links' button style ("Not a business owner?",
  /// "Finish later").
  ButtonStyle get _footerLinkStyle => TextButton.styleFrom(
        foregroundColor: AgoraTokens.inkMuted,
        minimumSize: const Size(0, AgoraTokens.minTarget),
        padding: const EdgeInsets.symmetric(
          horizontal: AgoraTokens.s10,
        ),
      );

  /// "Finish later": a shopper part-way through "Open a store" (feature 15)
  /// goes back to the app as they are. No role write and no dialog: the
  /// account stays a shopper and their account shows "Continue store setup"
  /// (the router lets `completedCustomer` stay on `/`). Nothing typed is kept
  /// (the form writes only on Create), so the note says so beside the
  /// action, calmly, with where to come back from (2026-11-22). Never shown
  /// on first-run owner onboarding, which has no shopper app to return to.
  /// Not `_navigateAfterSuccessfulSetup`: that is the success path and calls
  /// `onComplete`.
  ///
  /// [centered] as in [_buildSwitchBackLink].
  Widget _buildFinishLaterLink({bool centered = true}) {
    final AppLocalizations l10n =
        AppLocalizations(ref.watch(currentLanguageProvider));
    final TextStyle base = ref
        .localizedStyle(AgoraTokens.label12)
        .copyWith(color: AgoraTokens.inkMuted);
    final Widget link = TextButton(
      onPressed: _isProcessing ? null : () => context.go('/'),
      style: _footerLinkStyle,
      child: Text.rich(
        TextSpan(
          children: <InlineSpan>[
            TextSpan(
              text: l10n.storeSetupFinishLater,
              style: base.copyWith(
                decoration: TextDecoration.underline,
                decorationColor: AgoraTokens.hairlineStrong,
              ),
            ),
            TextSpan(text: ' · ', style: base),
            TextSpan(
              text: l10n.storeFormFinishLaterNote,
              style: base,
            ),
          ],
        ),
        // Three: the note now says where to come back from.
        maxLines: 3,
        textAlign: TextAlign.center,
      ),
    );
    return centered ? Align(alignment: Alignment.center, child: link) : link;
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
  // catalogue, post and table forms use). Fields, sections, validation, the
  // location state machine, the photo picker and the save are the ones above;
  // only the paint and the chrome differ.
  //
  // With a store (editing): one page on every width, a pinned jump bar on a
  // phone and a sticky index beside the column on a desktop. Without one
  // (creating): the four steps at every width, with the step bar pinned on
  // top and no index (two progress marks would answer one question twice),
  // exactly as onboarding arranges them.

  Widget _buildDashboardForm(bool steps, bool wide) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    return MerchantFormFrame(
      title: _editing ? l10n.youEditStoreAction : l10n.storeSetupTitle,
      subtitle: _editing ? l10n.storeFormEditSubtitle : l10n.storeFormSubtitle,
      // The page had no way out but the system back. It is pushed from the
      // owner storefront, Settings and both dashboards, so it pops. On the
      // steps it stays the way out of the page; the footer's Back is the way
      // to the step before.
      onBack: Navigator.of(context).canPop() ? () => context.pop() : null,
      pinnedHeader: steps
          ? _buildStepBar(onboarding: false)
          : wide
              ? null
              : _buildSectionNav(onboarding: false, onTap: _jumpToSection),
      aside: !steps && wide
          ? _buildSectionNav(
              onboarding: false,
              vertical: true,
              onTap: _jumpToSection,
            )
          : null,
      footer: steps
          ? _buildStepFooter(onboarding: false)
          : _buildDashboardFooter(l10n),
      // Scoped so a keystroke rebuilds the fields and not the frame: both of
      // these are ChangeNotifiers that fire on every character.
      child: Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? _) =>
            _buildFormBody(_formPass(ref, onboarding: false, steps: steps)),
      ),
    );
  }

  /// The pinned action, with the save's progress above it while it runs, as
  /// the product form's footer has it, and what is left once a save was
  /// refused.
  Widget _buildDashboardFooter(AppLocalizations l10n) {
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
        _buildThingsLeft(onboarding: false),
        MerchantPrimaryButton(
          label: _editing ? l10n.storeEditSave : l10n.storeSetupSubmit,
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

/// One segment of the step bar or the jump bar: a state glyph and a bar over
/// the section's name.
///
/// No fixed height: the label may take two lines, then ellipsizes, and the
/// bar is an `Expanded` beside a 13px glyph, so a segment is whatever width
/// its `Expanded` gets. At 320 that is (276 − 2 × 6) ÷ 3 = 88 in onboarding
/// and (284 − 12) ÷ 3 ≈ 90 on the page. Done is a tick, the current step a
/// filled ring, the rest an empty ring; done and current light the bar.
class _SectionSegment extends ConsumerWidget {
  const _SectionSegment({
    required this.label,
    required this.semanticLabel,
    required this.isDone,
    required this.isCurrent,
    required this.ink,
    required this.onTap,
  });

  final String label;

  /// "Step 2 of 4, Location, Done": the segment's whole announcement.
  final String semanticLabel;

  final bool isDone;
  final bool isCurrent;
  final _FormInk ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool lit = isDone || isCurrent;
    final IconData glyph = isCurrent
        ? Icons.radio_button_checked
        : isDone
            ? Icons.check_circle_rounded
            : Icons.radio_button_unchecked;

    return Semantics(
      button: true,
      selected: isCurrent,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        glyph,
                        size: AgoraTokens.icon13,
                        color: lit ? ink.accent : ink.muted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: AgoraTokens.bar4,
                          decoration: BoxDecoration(
                            color: lit ? ink.accent : ink.hairline,
                            borderRadius:
                                BorderRadius.circular(AgoraTokens.r3),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                          color: isCurrent ? ink.text : ink.muted,
                          fontWeight: isCurrent ? FontWeight.w700 : null,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of the desktop section index: done or not, and the section's
/// name, which wraps within the index's 200.
class _SectionIndexEntry extends ConsumerWidget {
  const _SectionIndexEntry({
    required this.label,
    required this.doneLabel,
    required this.isDone,
    required this.ink,
    required this.onTap,
  });

  final String label;
  final String doneLabel;
  final bool isDone;
  final _FormInk ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      label: isDone ? '$label, $doneLabel' : label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Row(
                children: <Widget>[
                  Icon(
                    isDone
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked,
                    size: AgoraTokens.icon17,
                    color: isDone ? ink.accent : ink.muted,
                  ),
                  const SizedBox(width: kMerchantControlGap),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label13)
                          .copyWith(color: ink.text),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back or Next in a step footer, at [AgoraTokens.primaryButtonMax], in
/// either palette.
///
/// The label sits in a `FittedBox` that only scales down, so it can shrink
/// and never overflow or ellipsize. At 320 in onboarding the row is 276:
/// Back gets (276 − 10) × 2/5 ≈ 106 and Next ≈ 160, less 2 × 10 padding,
/// so 86 and 140 of measure. At a 1.6 text scale in Arabic (title15 less
/// 2px, so about 21px): "رجوع" and its 17px arrow need about 65, "التالي"
/// about 80, "إنشاء متجري" about 115, so all fit unscaled. "Create my store"
/// at 24px is about 175 and scales to about 0.8. Estimates from glyph
/// widths, not a render.
class _StepButton extends ConsumerWidget {
  const _StepButton({
    required this.onboarding,
    required this.label,
    required this.isPrimary,
    required this.onPressed,
    this.icon,
    this.iconAfterLabel = false,
    this.isBusy = false,
  });

  final bool onboarding;
  final String label;
  final bool isPrimary;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Next's arrow follows its label; Back's leads it. Both arrows declare
  /// `matchTextDirection`, so they point the right way in Arabic.
  final bool iconAfterLabel;

  final bool isBusy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color disabledBackground = onboarding
        ? AgoraTokens.hairlineStrong
        : colorScheme.surfaceContainerHighest;
    final Color disabledForeground =
        onboarding ? AgoraTokens.inkMuted : colorScheme.onSurfaceVariant;
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AgoraTokens.r14),
    );
    const EdgeInsets padding =
        EdgeInsets.symmetric(horizontal: AgoraTokens.s10);
    final IconData? glyph = icon;

    final Widget content = isBusy
        ? SizedBox(
            width: AgoraTokens.icon19,
            height: AgoraTokens.icon19,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(disabledForeground),
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (glyph != null && !iconAfterLabel) ...<Widget>[
                  Icon(glyph, size: AgoraTokens.icon17),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  maxLines: 1,
                  style: ref.localizedStyle(AgoraTokens.title15),
                ),
                if (glyph != null && iconAfterLabel) ...<Widget>[
                  const SizedBox(width: 6),
                  Icon(glyph, size: AgoraTokens.icon17),
                ],
              ],
            ),
          );

    return SizedBox(
      height: AgoraTokens.primaryButtonMax,
      child: isPrimary
          ? ElevatedButton(
              onPressed: isBusy ? null : onPressed,
              style: ElevatedButton.styleFrom(
                // Navy on accent, never white: white on #4FB8F0 is 2.22:1.
                backgroundColor: AgoraTokens.accent,
                foregroundColor: AgoraTokens.onAccent,
                disabledBackgroundColor: disabledBackground,
                disabledForegroundColor: disabledForeground,
                elevation: 0,
                padding: padding,
                shape: shape,
              ),
              child: content,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    onboarding ? AgoraTokens.ink : colorScheme.onSurface,
                disabledForegroundColor: disabledForeground,
                padding: padding,
                shape: shape,
                side: BorderSide(
                  color: onboarding
                      ? AgoraTokens.hairlineStrong
                      : AgoraTokens.hairlineOn(context),
                ),
              ),
              child: content,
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
