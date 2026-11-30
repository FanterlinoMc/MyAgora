// DIRECTION CONTRACT — Edit profile (`/EditProfilePage`)
//
// NO SPEC PAGE. The 26-screen redesign has no profile-editing screen; 2g draws
// an "Edit" chip on the profile card and 4f's rail makes the whole card a
// target, and both of them push here. So this screen EXTENDS the system rather
// than following a drawing, and what it extends is the account's own world.
//
// THESIS: one short form, in the app's chrome, with the same field treatment
//   the rebuilt `user_profile_form.dart` uses — a filled field on a hairline,
//   an accent focus ring, a floating label that goes accent only while focused.
//   This screen does NOT host that widget (it never has; it carries its own
//   two-field form against `FirestoreService`), so the borrowing is of the
//   treatment, not of the code.
// OWN-WORLD: themed throughout — `colorScheme` roles only (plum `primary` for
//   the photo link, 2026-11-30). Onboarding draws in MyAgora's fixed brand
//   scheme; this is the account editing itself inside the running app, so it
//   follows the reader's theme and colour palette.
// HONESTY:
//   · The save path is untouched. `updateUserProfile` was fixed this week to
//     MERGE `users.metadata` rather than replace it, and it does that by
//     reading the existing column when the caller passes none. This call
//     passes none — no `metadata:` argument — which is exactly what that fix
//     wants. Adding one here would start overwriting keys again.
//   · Every platform-conditional line is frozen: the `dart:io` import,
//     `_pickImage`, and the `File` / `Uint8List` branches are byte-identical
//     to what compiles and ships today. No agent can run a web build to prove
//     a change there.
//   · Email is not a field. `updateUserProfile` accepts one, but the address
//     is the Supabase identity this account signed in with and changing it in
//     `users` would leave the two disagreeing. 2g renders it read-only for the
//     same reason.
//   · The strings were hard-coded English — "Edit Profile", "Full Name",
//     "Save Changes", "Profile updated successfully!" — inside a bilingual
//     app. Every one of them is now a key present in BOTH maps.
//
// A BUG THIS FIXES: the save popped unconditionally (`context.pop()`), and this
// route is reachable by URL on web, where popping an empty stack leaves a blank
// history entry. It is `canPop` guarded now, as the back button is.
//
// The AppBar's check glyph is gone. It was a second save path beside the form's
// own "Save changes" button, one of them disabled while saving and the other
// merely hidden; one primary action is the system's rule and the button is it.
//
// WIDTHS THIS WAS BUILT AGAINST
//   A form is prose-shaped and never spreads. Below 900 it is clamped to the
//   424 the mobile spec was drawn at, inset 18 a side; at 900 and up it keeps
//   `AgoraTokens.webFormColumnMax` (700), centred.
//     320 → column 284. The photo row is avatar 62 + 14 gap + a `Flexible`
//          chip, so the chip ellipsises rather than pushing the avatar off;
//          the fields are full width and the save button is full width.
//     424 → column 388.  899 → still the mobile branch, still 424.
//     900 → 700 centred, side 100.  1440 → 700, side 370.  1920 → 700, side
//          610. Nothing on this page grows past 700 at any viewport.

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../Data/firestore_service.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart';

/// The field's own radius and inner padding — the rebuilt profile form's
/// figures, so the two surfaces that edit a person look like one.
const double _fieldRadius = AgoraTokens.r12;
const double _fieldPadH = 14;
const double _fieldPadV = 12;

/// Edit Profile.
class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;

  File? _profileImage;
  Uint8List? _profileImageBytes;
  XFile? _pickedFile;
  String? _existingPhotoUrl;
  bool _isLoading = false;
  bool _isSaving = false;
  final ImagePicker _imagePicker = ImagePicker();
  final FirestoreService _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    // The monogram behind an empty photograph is the first letter of the name,
    // so it has to follow the field rather than the last load: without this a
    // cleared name keeps showing the initial it was loaded with. Two fields is
    // a cheap thing to rebuild on a keystroke.
    _nameController.addListener(_onNameChanged);

    // Fetch current user data
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadUserData());
  }

  void _onNameChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadUserData() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    try {
      setState(() => _isLoading = true);
      final userData = await _firestoreService.getUserProfile(userId);
      if (userData != null && mounted) {
        final rawName =
            (userData['name'] ?? userData['userName']) as String? ?? '';
        _nameController.text = rawName;
        _phoneController.text = userData['phone'] ?? '';
        setState(() {
          _existingPhotoUrl = userData['photo_url'] ?? userData['photoUrl'];
        });
      }
    } catch (e) {
      AppLogger.error('Failed to load user data: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // FROZEN — the platform-conditional half of this screen. `File` cannot be
  // constructed on web and `kIsWeb` is what keeps it out of that build; this
  // compiles and ships today and no agent here can run a web build to prove a
  // change to it.
  Future<void> _pickImage() async {
    try {
      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 512,
        maxHeight: 512,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _pickedFile = pickedFile;
          _profileImageBytes = bytes;
          _existingPhotoUrl = null; // Clear existing when a new one is picked
          if (!kIsWeb) {
            _profileImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      AppLogger.error('Error picking image: $e');
    }
  }

  /// The shipped save, unchanged in behaviour.
  ///
  /// It deliberately passes no `metadata:`. `FirestoreService.updateUserProfile`
  /// reads the existing `users.metadata` and merges the caller's keys on top —
  /// the fix that stopped a two-key save from deleting `profile_completed` —
  /// so passing a map from here is how that bug comes back.
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) throw Exception('Not authenticated');

      Uint8List? bytes = _profileImageBytes;

      await _firestoreService.updateUserProfile(
        userId: userId,
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        profileImage: _profileImage,
        profileImageBytes: bytes,
      );

      if (mounted) {
        messenger.showSnackBar(_snack(l10n.editProfileSaved));
        // Reachable by URL on web, where popping an empty stack leaves a blank
        // history entry.
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      }
    } catch (e) {
      AppLogger.error('Error saving profile: $e');
      if (mounted) {
        messenger.showSnackBar(
          _snack(
            // A failed photo upload fails the whole save before anything is
            // written, so it gets its own message rather than the generic one.
            e is ProfilePhotoUploadException
                ? l10n.profilePhotoUploadFailed
                : l10n.editProfileSaveFailed,
            background: Theme.of(context).colorScheme.error,
            foreground: Theme.of(context).colorScheme.onError,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  SnackBar _snack(String message, {Color? background, Color? foreground}) {
    return SnackBar(
      content: Text(
        message,
        style: foreground == null ? null : TextStyle(color: foreground),
      ),
      backgroundColor: background,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        // Constraints, not MediaQuery: this route can be pushed over either
        // shell, and the width it is actually given is what decides.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop =
                constraints.maxWidth >= AgoraTokens.webBreakpoint;
            final double column = isDesktop
                ? AgoraTokens.webFormColumnMax
                : AgoraTokens.mobileFrame.width;

            return Center(
              // `SizedBox` still honours a narrower incoming constraint, so
              // this is min(column, viewport).
              child: SizedBox(
                width: column,
                child: _isLoading
                    ? const Center(
                        child: SizedBox.square(
                          dimension: AgoraTokens.icon24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _body(context, isDesktop),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _body(BuildContext context, bool isDesktop) {
    final l10n = AppLocalizations.of(context)!;

    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        isDesktop ? AgoraTokens.s26 : AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Masthead(isDesktop: isDesktop),
            const SizedBox(height: AgoraTokens.s22),
            _PhotoRow(
              bytes: _profileImageBytes,
              existingPhotoUrl: _existingPhotoUrl,
              name: _nameController.text,
              onPick: _pickImage,
            ),
            const SizedBox(height: AgoraTokens.s22),
            _ProfileField(
              controller: _nameController,
              label: l10n.fullName,
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? l10n.pleaseEnterYourName
                  : null,
            ),
            const SizedBox(height: AgoraTokens.s16),
            _ProfileField(
              controller: _phoneController,
              label: l10n.phoneNumber,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              // A telephone number is a Latin string; mirroring it corrupts
              // it. 2g renders it LTR for the same reason.
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: AgoraTokens.s26),
            _SaveButton(
              isSaving: _isSaving,
              onPressed: _isSaving ? null : _saveProfile,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Edit profile", and a way back out of a pushed route.
class _Masthead extends ConsumerWidget {
  final bool isDesktop;

  const _Masthead({required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final TextStyle titleStyle = isDesktop
        ? (AgoraTokens.isArabic(context)
            ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
            : AgoraTokens.displayMobile30.copyWith(letterSpacing: -0.5))
        : ref.localizedStyle(AgoraTokens.displayMobile22);

    return Row(
      children: <Widget>[
        const _BackButton(),
        const SizedBox(width: AgoraTokens.s14),
        Expanded(
          child: Text(
            l10n.editProfile,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
      ],
    );
  }
}

/// 4f's back button, restated because 4f keeps it private.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // A back chevron carries reading direction, so it mirrors: the glyph
    // declares `matchTextDirection`, and `Icon` flips it in RTL itself.
    const icon = Icons.chevron_left_rounded;

    return Semantics(
      button: true,
      label: l10n.back,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              border: Border.all(
                color: theme.colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Icon(
              icon,
              size: AgoraTokens.icon19,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// The avatar and the one control that changes it.
///
/// The whole row is the target, so there is no 30px camera badge to hit and
/// nothing to mirror by hand in Arabic — a [Row] lays out start-to-end
/// already. It draws the picked bytes first, then whatever `users.photo_url`
/// held, and a monogram last: the same fallback ladder 2g and 4f use, because
/// a generic person glyph says "we have nothing" where an initial says "this
/// is you".
class _PhotoRow extends ConsumerWidget {
  final Uint8List? bytes;
  final String? existingPhotoUrl;
  final String name;
  final VoidCallback onPick;

  const _PhotoRow({
    required this.bytes,
    required this.existingPhotoUrl,
    required this.name,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final label = ref.l((l) => l.editProfilePhotoAction);
    final trimmed = name.trim();
    final initial =
        trimmed.isEmpty ? '' : trimmed.characters.first.toUpperCase();
    final url = existingPhotoUrl ?? '';

    final Widget fallback = Container(
      alignment: Alignment.center,
      color: theme.colorScheme.surfaceContainer,
      child: initial.isEmpty
          ? Icon(
              Icons.person_outline_rounded,
              size: AgoraTokens.icon24,
              color: theme.colorScheme.onSurfaceVariant,
            )
          : Text(
              initial,
              // A mark, not prose: it cannot burst a 62px circle at any scale.
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title22
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
    );

    final Widget avatar = ClipOval(
      child: SizedBox.square(
        dimension: AgoraTokens.avatar62,
        child: bytes != null
            ? Image.memory(bytes!, fit: BoxFit.cover)
            : (url.isEmpty
                ? fallback
                : Image.network(
                    url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => fallback,
                  )),
      ),
    );

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r15),
        child: InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(AgoraTokens.r15),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AgoraTokens.s10),
              child: Row(
                children: <Widget>[
                  avatar,
                  const SizedBox(width: AgoraTokens.s14),
                  // The only flexible child against a fixed 62: it absorbs
                  // whatever the column leaves and ellipsises at 284.
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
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

/// A filled field on a hairline, with an accent focus ring — the treatment the
/// rebuilt `user_profile_form.dart` uses, measured here against the theme
/// rather than against the onboarding canvas.
class _ProfileField extends ConsumerWidget {
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;

  const _ProfileField({
    required this.controller,
    required this.label,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.textDirection,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final danger = theme.colorScheme.error;

    // Redesign: the prototype's `.ma-input` — a `surface` field with a
    // control edge (`outline`, 3:1), `primary` when focused.
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(
        color: theme.colorScheme.outline,
        width: AgoraTokens.hairlineWidth,
      ),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: danger, width: AgoraTokens.hairlineWidth),
    );

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      cursorColor: accent,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: theme.colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: theme.colorScheme.onSurfaceVariant),
        // Lifted onto the border once the field holds text or focus, accent
        // only while focused — the same signal the ring gives.
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => ref.localizedStyle(AgoraTokens.label12).copyWith(
                color: states.contains(WidgetState.error)
                    ? danger
                    : states.contains(WidgetState.focused)
                        ? accent
                        : theme.colorScheme.onSurfaceVariant,
              ),
        ),
        isDense: true,
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerLow,
        constraints: const BoxConstraints(minHeight: AgoraTokens.textInputMin),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: _fieldPadH,
          vertical: _fieldPadV,
        ),
        border: border,
        enabledBorder: border,
        disabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide:
              BorderSide(color: accent, width: AgoraTokens.focusRingWidth),
        ),
        errorBorder: errorBorder,
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide:
              BorderSide(color: danger, width: AgoraTokens.focusRingWidth),
        ),
        errorStyle:
            ref.localizedStyle(AgoraTokens.footnote115).copyWith(color: danger),
      ),
    );
  }
}

/// The page's one primary action: a filled accent surface, and so navy
/// content — never white.
class _SaveButton extends ConsumerWidget {
  final bool isSaving;
  final VoidCallback? onPressed;

  const _SaveButton({required this.isSaving, required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.l((l) => l.save);
    // Redesign: the page's one filled plum button.
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      enabled: !isSaving,
      label: label,
      child: SizedBox(
        height: AgoraTokens.primaryButtonMin,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r14),
            ),
          ),
          child: isSaving
              // Sized to the label's line so the button does not change
              // height the moment it starts working.
              ? SizedBox.square(
                  dimension: AgoraTokens.icon20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: scheme.onPrimary,
                  ),
                )
              : Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.title15),
                ),
        ),
      ),
    );
  }
}
