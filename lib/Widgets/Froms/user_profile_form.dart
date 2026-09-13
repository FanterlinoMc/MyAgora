// DIRECTION CONTRACT — onboarding, the customer profile step (after 2i / 4h)
//
// THESIS: 2i's shopper card ends a decision; this screen is the receipt for it.
//   It asks the three things the spec's role card promises — a name, a city, and
//   the categories you shop — and nothing else it cannot put to use. It is drawn
//   inside `OnboardingScaffold`, so the canvas, the headline, the step rail and
//   the pinned footer are the frame's and not this file's.
// OWN-WORLD: Onboarding is fixed signage in both themes (see the scaffold), so
//   every colour on the onboarding path comes from [_FormPalette.signage] —
//   the `ink` roles on `surfaceDark`, accent fills carrying navy. The *same*
//   widgets take [_FormPalette.themed] on the non-onboarding path, which is a
//   page inside the app and must follow the reader's theme. One code path, two
//   palettes; there is no second field style.
// HONESTY: `users.metadata` is where the city and the categories land (jsonb,
//   already on the table — no migration). Nothing reads them yet: the ranking
//   is computed from reviews and the discovery city filter is session state
//   defaulting to 'All'. So the note under them says they are kept on the
//   profile and that nothing is filtered by them yet, rather than promising a
//   personalisation that does not exist. The phone's note claims only what
//   2e already relies on — the profile is how a store reaches a shopper about
//   an order, because `orders` carries no contact.
//   The category list is `discoverCategoryOrder` minus its 'All' pseudo-entry:
//   14 tokens, already de-duplicated. `deliverableCategories +
//   inStoreCategories` is *not* used — it contains 'Restaurants', which
//   `localizedCategoryTitle` normalises onto 'Local & Flavor', so two chips
//   would carry one label while storing different tokens. The label is
//   localised; the value written to the row is always the English token,
//   because every query filters on it.
//
// WIDTHS THIS WAS BUILT AGAINST (the frame's own, see AgoraTokens)
//   Mobile (<900): scaffold pad 22 both sides.
//     424 → 380 of column. 320 → 276, the narrowest this screen ever sees.
//   Desktop split (≥ onboardingSplitFloor, 1008): form column capped at 460
//     inside a 64 pad.
//     1440 → form side 920, column 460.  1272 → 752, column 460.
//     1024 → 504, column 376.  1008 → 488, column 360, the narrowest split.
//   900–1007: the value panel stacks as a band; the column is still 460.
//   The longest chip, "Event Planning & Services", measures about 208 at 12.5
//   × 600 (43 of chrome + ~165 of label) and fits every one of those columns.
//   At a raised text scale a chip is handed the Wrap's full width and its label
//   wraps to a second line — the chip has a *minimum* height
//   ([AgoraTokens.minTarget]) and no maximum, so it grows instead of clipping.
//   Nothing here has a fixed height except the 52 primary action.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Data/firestore_service.dart'; // Compatibility layer
import '../../features/onboarding/onboarding_scaffold.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/error_mapper.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/language_provider.dart';
import '../../ui/pages/explore/category_theme.dart';
import '../design_tokens.dart';

/// Field geometry, copied from the shipped treatment in
/// `lib/ui/checkout/widgets/checkout_shipping.dart` so this screen does not
/// invent a second one: "field 44 h r11", a floating label, and a 1.5px accent
/// focus ring. The two paddings are off the spacing rhythm and are private
/// there for the same reason they are private here.
const double _fieldRadius = AgoraTokens.r11;
const double _fieldPadH = 12;
const double _fieldPadV = 12;

/// The categories this screen offers, in the order the discover rail shows
/// them, without its 'All' pseudo-category. See the HONESTY note above.
final List<String> _profileCategoryTokens = discoverCategoryOrder
    .where((String token) => token != 'All')
    .toList(growable: false);

/// Where the optional answers are kept on `users.metadata` / `customers.metadata`.
/// Snake case, like every other column and metadata key in this schema.
const String _kCityKey = 'city';
const String _kCategoriesKey = 'favorite_categories';

/// The customer profile form.
///
/// Two hosts, one form. With [isOnboarding] it is step 2 of 2 and is drawn in
/// [OnboardingScaffold]; without it, it is a settings page on the app's own
/// themed surface. Only the chrome and the palette differ — the fields, the
/// validation and the save path are shared.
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

class _UserProfileFormState extends ConsumerState<UserProfileForm> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _cityController;

  /// The chosen category tokens. A [Set] because the order the reader taps in
  /// is not the order they are stored in — the write sorts them back into
  /// [_profileCategoryTokens] order, so two shoppers who picked the same
  /// categories hold the same value.
  final Set<String> _selectedCategories = <String>{};

  File? _profileImage;
  Uint8List? _profileImageBytes;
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
    _cityController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  /// Strings for a callback, where `ref.watch` is not allowed. Reads the same
  /// preference `ref.l` watches, so a dialog and the page behind it are never
  /// in two different languages.
  AppLocalizations get _l10n =>
      AppLocalizations(ref.read(currentLanguageProvider));

  bool get _hasPickedPhoto =>
      _profileImage != null || _profileImageBytes != null;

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
          _errorMessage = _l10n.customerSetupPhotoFailed;
        });
      }
    }
  }

  /// The optional answers, as the row will hold them.
  ///
  /// Only non-empty values are written. `updateUserProfile` *replaces*
  /// `users.metadata` rather than patching it — it now merges what is already
  /// there first, but a key it is handed empty would still overwrite a good
  /// value with a blank one.
  Map<String, dynamic> _optionalMetadata() {
    final metadata = <String, dynamic>{};

    final city = _cityController.text.trim();
    if (city.isNotEmpty) {
      metadata[_kCityKey] = city;
    }

    if (_selectedCategories.isNotEmpty) {
      metadata[_kCategoriesKey] = _profileCategoryTokens
          .where(_selectedCategories.contains)
          .toList(growable: false);
    }

    return metadata;
  }

  Future<void> _submitForm() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final l10n = _l10n;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final userId = ref.read(currentUserIdProvider) ??
          Supabase.instance.client.auth.currentUser?.id;

      if (userId == null) {
        throw Exception(l10n.userNotAuthenticated);
      }

      final firestoreService = FirestoreService();

      await firestoreService.updateUserProfile(
        userId: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        profileImage: _profileImage,
        profileImageBytes: _profileImageBytes,
        setProfileCompleted: true,
        metadata: _optionalMetadata(),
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
        throw Exception(l10n.customerSetupUnconfirmed);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.customerSetupSaved),
            duration: const Duration(milliseconds: 1200),
          ),
        );

        await _navigateAfterSuccessfulSetup();
      }
    } catch (e) {
      // A failed photo upload fails the save before anything is written
      // (`FirestoreService.updateUserProfile`), so say so rather than showing
      // the generic mapped error.
      final String? photoFailure =
          e is ProfilePhotoUploadException ? l10n.profilePhotoUploadFailed : null;
      if (mounted) {
        await ErrorHandler.showErrorDialog(
          context,
          e,
          title: l10n.customerSetupSaveFailedTitle,
          customMessage: photoFailure,
          onRetry: () async {
            setState(() {
              _isLoading = true;
              _errorMessage = null;
            });
            await _submitForm();
          },
        );

        setState(() {
          _errorMessage = photoFailure ?? ErrorMapper.mapFirebaseException(e);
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
    ref.listen<AsyncValue<AuthUserState>>(authUserStateProvider,
        (previous, next) {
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

    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    if (widget.isOnboarding) {
      // The frame owns the canvas, the headline, the rail and the pinned
      // footer. Everything below is what goes inside them.
      return OnboardingScaffold(
        title: l10n.customerSetupTitle,
        subtitle: l10n.customerSetupSubtitle,
        stepLabel: l10n.step2of2,
        stepProgress: 1,
        footer: _buildFooter(l10n, _FormPalette.signage),
        child: _buildFields(l10n, _FormPalette.signage),
      );
    }

    // Not onboarding: a page inside the app, so it follows the theme and
    // scrolls as one piece with its action at the end of the form rather than
    // pinned over it.
    final palette = _FormPalette.themed(context);
    final headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayMobile27)
        : AgoraTokens.displayMobile27.copyWith(letterSpacing: -1);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AgoraTokens.s22),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // A field measure, not a prose measure — see the token.
              constraints: const BoxConstraints(
                maxWidth: AgoraTokens.webFormColumnMax,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    l10n.customerSetupSettingsTitle,
                    style: headlineStyle.copyWith(color: palette.ink),
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  Text(
                    l10n.customerSetupSettingsSubtitle,
                    style: ref
                        .localizedStyle(AgoraTokens.body135)
                        .copyWith(color: palette.inkMuted),
                  ),
                  const SizedBox(height: AgoraTokens.s22),
                  _buildFields(l10n, palette),
                  const SizedBox(height: AgoraTokens.s26),
                  _buildFooter(l10n, palette),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// What the step asks for. A [Column] that sizes to its content and scrolls
  /// as part of whatever holds it — the frame supplies the scroll view, so
  /// there is deliberately none here.
  Widget _buildFields(AppLocalizations l10n, _FormPalette palette) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _PhotoRow(
            palette: palette,
            image: _profileImage,
            imageBytes: _profileImageBytes,
            label: _hasPickedPhoto
                ? l10n.customerSetupPhotoChange
                : l10n.addPhoto,
            note: l10n.customerSetupPhotoNote,
            onTap: _isLoading ? null : _pickImage,
          ),
          const SizedBox(height: AgoraTokens.s22),
          _ProfileField(
            controller: _nameController,
            label: l10n.fullName,
            palette: palette,
            enabled: !_isLoading,
            textInputAction: TextInputAction.next,
            validator: (value) => (value == null || value.trim().isEmpty)
                ? l10n.customerSetupNameRequired
                : null,
          ),
          const SizedBox(height: AgoraTokens.s14),
          _ProfileField(
            controller: _phoneController,
            label: l10n.phoneNumber,
            palette: palette,
            enabled: !_isLoading,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            // The digits of a phone number read left to right in both
            // languages, the way they are printed on a shopfront (2e).
            textDirection: TextDirection.ltr,
          ),
          const SizedBox(height: 6),
          _Note(text: l10n.customerSetupPhoneNote, palette: palette),
          const SizedBox(height: AgoraTokens.s18),
          _ProfileField(
            controller: _cityController,
            label: l10n.city,
            palette: palette,
            enabled: !_isLoading,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 6),
          _Note(text: l10n.customerSetupCityNote, palette: palette),
          const SizedBox(height: AgoraTokens.s22),
          Text(
            l10n.customerSetupCategoriesTitle,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: palette.ink),
          ),
          const SizedBox(height: 6),
          _Note(text: l10n.customerSetupCategoriesNote, palette: palette),
          const SizedBox(height: AgoraTokens.s14),
          // A Wrap, not a horizontal rail: every category has to be reachable
          // without scrolling sideways past it, and a rail at 276 would hide
          // most of the list. The Wrap hands each chip its own full width as a
          // maximum, so a long label wraps inside the chip instead of
          // overflowing the line.
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              for (final token in _profileCategoryTokens)
                _CategoryChip(
                  // Localised label, English token. The token is what every
                  // query filters on and it is what gets written.
                  label: localizedCategoryTitle(l10n, token),
                  palette: palette,
                  isSelected: _selectedCategories.contains(token),
                  onTap: _isLoading
                      ? null
                      : () => setState(() {
                            if (!_selectedCategories.remove(token)) {
                              _selectedCategories.add(token);
                            }
                          }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// The action, and what is happening to it.
  ///
  /// On the onboarding path this is the frame's pinned footer, so it holds only
  /// what must stay in reach: the error, the save state, the button, and the
  /// way out to a store account.
  Widget _buildFooter(AppLocalizations l10n, _FormPalette palette) {
    final message = _errorMessage;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (message != null) ...<Widget>[
          _ErrorNote(message: message, palette: palette),
          const SizedBox(height: AgoraTokens.s14),
        ],
        if (_isLoading) ...<Widget>[
          _ProgressNote(
            label: _hasPickedPhoto
                ? l10n.customerSetupUploading
                : l10n.customerSetupSaving,
            // Indeterminate unless there is a photo to measure: the row write
            // itself reports no progress.
            progress: _hasPickedPhoto ? _uploadProgress : null,
            palette: palette,
          ),
          const SizedBox(height: AgoraTokens.s14),
        ],
        SizedBox(
          height: AgoraTokens.primaryButtonMax,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submitForm,
            style: ElevatedButton.styleFrom(
              // Navy on accent, never white: white on #4FB8F0 is 2.22:1.
              backgroundColor: palette.accentFill,
              foregroundColor: AgoraTokens.onAccent,
              // Busy is not the same as unavailable. The only disabled state
              // this button has is "saving", and it keeps its fill so the
              // spinner on it stays navy-on-accent.
              disabledBackgroundColor:
                  _isLoading ? palette.accentFill : palette.disabled,
              disabledForegroundColor:
                  _isLoading ? AgoraTokens.onAccent : palette.inkMuted,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
              ),
            ),
            // The label keeps its width while saving, so the button does not
            // shrink to the spinner (4h's CTA does the same).
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                Visibility(
                  visible: !_isLoading,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Text(
                    widget.isOnboarding ? l10n.customerSetupCta : l10n.save,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.title15),
                  ),
                ),
                if (_isLoading)
                  const SizedBox(
                    width: AgoraTokens.icon19,
                    height: AgoraTokens.icon19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AgoraTokens.onAccent),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (widget.isOnboarding) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          _SwitchRoleLink(
            label: l10n.customerSetupSwitchLink,
            palette: palette,
            onTap: _isLoading ? null : () => _handleSwitchRole(context),
          ),
        ],
      ],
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

  /// The way out for someone who picked the wrong side on 2i.
  ///
  /// The role write and the route it ends on are unchanged; only the dialog's
  /// surface and its wording are. Styles here read `Localizations` through
  /// [AgoraTokens.localized] rather than `ref` — this is a callback, and
  /// `ref.watch` outside build is not allowed.
  void _handleSwitchRole(BuildContext context) {
    final l10n = _l10n;

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: AgoraTokens.surfaceDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
        ),
        title: Text(
          l10n.customerSetupSwitchTitle,
          style: AgoraTokens.localized(dialogContext, AgoraTokens.title17)
              .copyWith(color: AgoraTokens.ink),
        ),
        content: Text(
          l10n.customerSetupSwitchBody,
          style: AgoraTokens.localized(dialogContext, AgoraTokens.body135)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AgoraTokens.inkMuted,
              minimumSize: const Size(0, AgoraTokens.minTarget),
            ),
            child: Text(
              l10n.cancel,
              style: AgoraTokens.localized(dialogContext, AgoraTokens.title15),
            ),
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
                  throw Exception(l10n.userNotAuthenticated);
                }

                // Switch to business (true = store owner)
                final success =
                    await ref.read(authProvider.notifier).switchRole(true);
                if (!success) {
                  throw Exception(l10n.customerSetupSwitchFailed);
                }

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.customerSetupSwitched),
                      duration: const Duration(seconds: 2),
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
                  setState(() {
                    _isLoading = false;
                    _errorMessage = ErrorMapper.mapFirebaseException(e);
                  });
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AgoraTokens.accent,
              foregroundColor: AgoraTokens.onAccent,
              elevation: 0,
              minimumSize: const Size(0, AgoraTokens.secondaryButtonMin),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r13),
              ),
            ),
            child: Text(
              l10n.customerSetupSwitchConfirm,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(dialogContext, AgoraTokens.title15),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Palette ──────────────────────────────────────────────────────────────────

/// The colours this form draws itself in.
///
/// Onboarding is fixed signage in both themes and the rest of the app is not,
/// so the two hosts hand the same widgets different roles rather than each
/// growing its own copy of them. [accentFill] is separate from [accent] on
/// purpose: a filled accent surface keeps #4FB8F0 with navy content in both
/// themes, while accent *text* on a light page has to darken to #0166A0 to
/// stay legible.
@immutable
class _FormPalette {
  const _FormPalette({
    required this.ink,
    required this.inkMuted,
    required this.hairline,
    required this.hairlineStrong,
    required this.field,
    required this.accent,
    required this.accentFill,
    required this.danger,
    required this.disabled,
  });

  /// Spec 2i / 4h: the onboarding canvas, in both themes.
  static const _FormPalette signage = _FormPalette(
    ink: AgoraTokens.ink,
    inkMuted: AgoraTokens.inkMuted,
    hairline: AgoraTokens.hairline,
    hairlineStrong: AgoraTokens.hairlineStrong,
    field: AgoraTokens.surfaceDark,
    accent: AgoraTokens.accent,
    accentFill: AgoraTokens.accent,
    // The movement-down role, not `colorScheme.error`: this surface is dark in
    // both themes, and a light theme's error red is not measured against it.
    danger: AgoraTokens.movementDown,
    disabled: AgoraTokens.hairlineStrong,
  );

  /// The same form on the app's own surface, following the reader's theme.
  factory _FormPalette.themed(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hairline = AgoraTokens.hairlineOn(context);

    return _FormPalette(
      ink: colorScheme.onSurface,
      inkMuted: colorScheme.onSurfaceVariant,
      hairline: hairline,
      hairlineStrong: hairline,
      field: colorScheme.surfaceContainerHighest.withOpacity(0.4),
      accent: AgoraTokens.accentOn(context),
      accentFill: AgoraTokens.accent,
      danger: colorScheme.error,
      disabled: colorScheme.surfaceContainerHighest,
    );
  }

  final Color ink;
  final Color inkMuted;
  final Color hairline;
  final Color hairlineStrong;
  final Color field;

  /// Accent for text, icons, borders and the focus ring.
  final Color accent;

  /// Accent for a filled surface. Its content is always [AgoraTokens.onAccent].
  final Color accentFill;

  final Color danger;
  final Color disabled;
}

// ── Pieces ───────────────────────────────────────────────────────────────────

/// One field, in the shipped checkout treatment: 44 minimum height, r11, a
/// floating label that turns accent on focus, and a 1.5px accent ring.
///
/// The height is a minimum rather than a fixed height — a 44 that is enforced
/// clips the text it exists to hold at a large text scale.
class _ProfileField extends ConsumerWidget {
  const _ProfileField({
    required this.controller,
    required this.label,
    required this.palette,
    this.enabled = true,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.textDirection,
  });

  final TextEditingController controller;
  final String label;
  final _FormPalette palette;
  final bool enabled;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: palette.hairline),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: palette.danger),
    );

    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      cursorColor: palette.accent,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: palette.ink),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: palette.inkMuted),
        // Lifted onto the border once the field holds text or focus, accent
        // only while focused — the same signal the ring gives.
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => ref.localizedStyle(AgoraTokens.label12).copyWith(
                color: states.contains(WidgetState.error)
                    ? palette.danger
                    : states.contains(WidgetState.focused)
                        ? palette.accent
                        : palette.inkMuted,
              ),
        ),
        isDense: true,
        filled: true,
        fillColor: palette.field,
        constraints: const BoxConstraints(
          minHeight: AgoraTokens.textInputMin,
        ),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: _fieldPadH,
          vertical: _fieldPadV,
        ),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: BorderSide(
            color: palette.accent,
            width: AgoraTokens.focusRingWidth,
          ),
        ),
        errorBorder: errorBorder,
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: BorderSide(
            color: palette.danger,
            width: AgoraTokens.focusRingWidth,
          ),
        ),
        errorStyle: ref
            .localizedStyle(AgoraTokens.footnote115)
            .copyWith(color: palette.danger),
      ),
    );
  }
}

/// The avatar and the one control that changes it.
///
/// The whole row is the target, so there is no 30px badge to hit and nothing to
/// mirror by hand in Arabic — a [Row] lays out start-to-end already. It draws
/// the picked bytes (web) or the picked file, and otherwise the placeholder.
///
/// It deliberately does NOT draw an existing `users.photo_url`. The form that
/// was here carried an `_existingPhotoUrl` field, an `Image.network` branch for
/// it and a "photo loaded" state — and nothing ever assigned it, so the branch
/// could not run. Nothing here reads the profile before it writes it, so the
/// only photograph this screen can honestly show is one just picked. A
/// Google-account avatar already sitting on the row is therefore not shown; see
/// the report.
class _PhotoRow extends ConsumerWidget {
  const _PhotoRow({
    required this.palette,
    required this.image,
    required this.imageBytes,
    required this.label,
    required this.note,
    required this.onTap,
  });

  final _FormPalette palette;
  final File? image;
  final Uint8List? imageBytes;
  final String label;
  final String note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r18),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: <Widget>[
                Container(
                  width: AgoraTokens.avatar62,
                  height: AgoraTokens.avatar62,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.field,
                    border: Border.all(color: palette.hairlineStrong),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _buildImage(),
                ),
                const SizedBox(width: AgoraTokens.s14),
                // Expanded against a fixed 62 box: the copy absorbs every
                // width from 320 up, so the row cannot overflow.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        label,
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(color: palette.accent),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        note,
                        style: ref
                            .localizedStyle(AgoraTokens.footnote115)
                            .copyWith(color: palette.inkMuted),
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
  }

  Widget _buildImage() {
    final bytes = imageBytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.cover);
    }

    final file = image;
    if (file != null) {
      return Image.file(file, fit: BoxFit.cover);
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Center(
      child: Icon(
        Icons.photo_camera_outlined,
        size: AgoraTokens.icon21,
        color: palette.inkMuted,
      ),
    );
  }
}

/// One category, selected or not.
///
/// The check mark occupies its 13px whether or not it is set — a ring when it
/// is not — so choosing a category never reflows the [Wrap] around it. Same
/// reasoning as 2i's role-card badge. The painted height follows the feed's
/// chip rhythm, but the *minimum* is [AgoraTokens.minTarget]: this is a form
/// control the reader has to hit, not a decorative filter.
class _CategoryChip extends ConsumerWidget {
  const _CategoryChip({
    required this.label,
    required this.palette,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final _FormPalette palette;
  final bool isSelected;
  final VoidCallback? onTap;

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
            constraints: const BoxConstraints(
              minHeight: AgoraTokens.minTarget,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.selectChipPadH,
              vertical: AgoraTokens.selectChipPadV,
            ),
            decoration: BoxDecoration(
              color: isSelected ? palette.accentFill : palette.field,
              borderRadius: BorderRadius.circular(AgoraTokens.pill),
              border: Border.all(
                color: isSelected ? palette.accentFill : palette.hairlineStrong,
                width: isSelected
                    ? AgoraTokens.focusRingWidth
                    : AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ExcludeSemantics(
                  child: SizedBox(
                    width: AgoraTokens.icon13,
                    height: AgoraTokens.icon13,
                    child: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            size: AgoraTokens.icon13,
                            color: AgoraTokens.onAccent,
                          )
                        : DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: palette.hairlineStrong,
                                width: AgoraTokens.hairlineWidth,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 6),
                // Flexible, not Expanded: the chip is as wide as its label up
                // to the Wrap's width, and only then does the label wrap.
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                          color:
                              isSelected ? AgoraTokens.onAccent : palette.ink,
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

/// A quiet sentence under a field — what it is for, or what it is not.
class _Note extends ConsumerWidget {
  const _Note({required this.text, required this.palette});

  final String text;
  final _FormPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.footnote115)
          .copyWith(color: palette.inkMuted),
    );
  }
}

/// Why the save did not happen, beside the action that would retry it.
class _ErrorNote extends ConsumerWidget {
  const _ErrorNote({required this.message, required this.palette});

  final String message;
  final _FormPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s14,
        vertical: AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        color: palette.danger.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
        border: Border.all(color: palette.danger.withOpacity(0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            size: AgoraTokens.icon17,
            color: palette.danger,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              message,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: palette.danger),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the save is doing, and how far through the photo upload it is.
class _ProgressNote extends ConsumerWidget {
  const _ProgressNote({
    required this.label,
    required this.progress,
    required this.palette,
  });

  final String label;

  /// 0–1 while a photo is uploading; null for work that reports none.
  final double? progress;
  final _FormPalette palette;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = progress;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        LinearProgressIndicator(
          value: value,
          minHeight: AgoraTokens.bar4,
          borderRadius: BorderRadius.circular(AgoraTokens.r3),
          backgroundColor: palette.hairlineStrong,
          valueColor: AlwaysStoppedAnimation<Color>(palette.accentFill),
        ),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: palette.inkMuted),
              ),
            ),
            if (value != null) ...<Widget>[
              const SizedBox(width: AgoraTokens.s10),
              // Western digits in both languages, like every other numeral.
              Text(
                '${(value * 100).round()}%',
                style: AgoraTokens.numerals(AgoraTokens.label115)
                    .copyWith(color: palette.accent),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// "Not a shopper? Set up a store instead" — the way back out of the choice
/// 2i made, under the action that completes it.
class _SwitchRoleLink extends ConsumerWidget {
  const _SwitchRoleLink({
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final _FormPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.center,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: palette.accent,
          minimumSize: const Size(0, AgoraTokens.minTarget),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s10,
            vertical: 6,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: ref.localizedStyle(AgoraTokens.footnote115),
        ),
      ),
    );
  }
}
