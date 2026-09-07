import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/providers/auth_provider.dart';
import 'package:myagoraz/services/supabase/supabase_client.dart';

import '../../Models/review.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/review_providers.dart';

/// Maximum review length. Previously the sheet displayed a `/500` counter with
/// no enforcement behind it, so a user could type past the limit and only find
/// out on submit.
const int kMaxReviewLength = 500;

/// Minimum body length, matching the validator the other review entry point
/// already used.
const int kMinReviewLength = 5;

class WriteReviewSheet extends ConsumerStatefulWidget {
  final String storeId;
  const WriteReviewSheet({super.key, required this.storeId});

  @override
  ConsumerState<WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends ConsumerState<WriteReviewSheet> {
  static const _totalSteps = 3;

  int _step = 1;

  /// 0 means "not yet chosen". The old default of 5 pre-selected the best
  /// possible score on a surface whose entire value is trustworthy ratings.
  int _rating = 0;

  final TextEditingController _textController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  bool _submitting = false;
  String? _textError;

  /// Set once we know the user already has a review here, so the sheet can say
  /// it will update rather than silently replacing.
  bool _isEditing = false;

  /// True until the existing-review lookup settles. Step 1 waits on this so the
  /// header cannot say "Write review" and then flip to "Edit your review" while
  /// the user is already choosing a rating.
  bool _loadingExisting = true;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
    _loadExistingReview();
  }

  @override
  void dispose() {
    // The old code called removeListener with a fresh closure, which removes
    // nothing — the handler has to be the same reference that was added.
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    // Rebuilds on each keystroke because the character counter and the Next
    // button's enabled state both track the current text. Clearing any standing
    // error in the same pass means the message disappears as soon as the user
    // starts correcting it, rather than lingering until the next submit.
    setState(() => _textError = null);
  }

  /// A user holds at most one review per store, so an existing one is loaded
  /// into the form rather than starting blank and overwriting it blind.
  Future<void> _loadExistingReview() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      if (mounted) setState(() => _loadingExisting = false);
      return;
    }
    try {
      final existing = await ref
          .read(reviewRepositoryProvider)
          .getUserReviewForStore(userId: userId, storeId: widget.storeId);
      if (!mounted) return;
      setState(() {
        _loadingExisting = false;
        if (existing == null) return;
        _isEditing = true;
        _rating = (existing['rating'] as num?)?.toInt() ?? 0;
        _textController.text = existing['comment']?.toString() ?? '';
        _titleController.text = existing['title']?.toString() ?? '';
      });
    } catch (_) {
      // Non-fatal: fall back to a blank form. Submitting still updates rather
      // than duplicating, because the repository resolves that server-side.
      if (mounted) setState(() => _loadingExisting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return SafeArea(
      child: KeyboardVisibilityBuilder(builder: (context, isKeyboardVisible) {
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            bottom: isKeyboardVisible
                ? MediaQuery.of(context).viewInsets.bottom
                : 0,
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _header(l),
                const SizedBox(height: 16),
                if (_loadingExisting)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_step == 1)
                  _starStep(l),
                if (_step == 2) _textStep(l),
                if (_step == 3) _previewStep(l),
                const SizedBox(height: 16),
                _navigation(l),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _header(AppLocalizations l) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _isEditing ? l.editYourReview : l.writeReview,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        // Progress was previously invisible: three steps with no indication of
        // where you were or how many remained.
        Row(
          children: <Widget>[
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _step / _totalSteps,
                  minHeight: 4,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              l.reviewStepOf(_step, _totalSteps),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.65),
              ),
            ),
          ],
        ),
        if (_isEditing) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            l.editingExistingReview,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.7),
            ),
          ),
        ],
      ],
    );
  }

  Widget _starStep(AppLocalizations l) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.rateYourExperience,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        // FittedBox keeps five 48dp targets on one line at 320dp width instead
        // of overflowing.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List<Widget>.generate(5, (i) {
              final value = i + 1;
              final filled = value <= _rating;
              return IconButton(
                // Screen readers previously announced only "star", with no way
                // to tell which value was selected.
                tooltip: l.ratingStarsLabel(value),
                icon: Icon(
                  filled ? Icons.star_rounded : Icons.star_border_rounded,
                  color: filled ? Colors.amber : theme.disabledColor,
                  size: 36,
                  semanticLabel: l.ratingStarsLabel(value),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _rating = value);
                },
              );
            }),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _rating == 0 ? l.selectARatingToContinue : _ratingWord(l, _rating),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: _rating == 0
                ? theme.colorScheme.onSurface.withOpacity(0.6)
                : theme.colorScheme.primary,
            fontWeight: _rating == 0 ? FontWeight.normal : FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _ratingWord(AppLocalizations l, int rating) {
    switch (rating) {
      case 1:
        return l.ratingPoor;
      case 2:
        return l.ratingFair;
      case 3:
        return l.ratingGood;
      case 4:
        return l.ratingVeryGood;
      default:
        return l.ratingExcellent;
    }
  }

  Widget _textStep(AppLocalizations l) {
    final theme = Theme.of(context);
    final length = _textController.text.characters.length;
    final overLimit = length > kMaxReviewLength;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        TextField(
          controller: _titleController,
          textInputAction: TextInputAction.next,
          maxLength: 80,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: l.reviewTitleOptional,
            counterText: '',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _textController,
          maxLines: 6,
          // Hard limit, so the counter below now describes something real.
          maxLength: kMaxReviewLength,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: l.reviewTextLabel,
            hintText: l.shareDetails,
            errorText: _textError,
            counterText: '',
          ),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Text(
            '$length/$kMaxReviewLength',
            style: theme.textTheme.bodySmall?.copyWith(
              color: overLimit
                  ? theme.colorScheme.error
                  : theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _previewStep(AppLocalizations l) {
    final theme = Theme.of(context);
    final title = _titleController.text.trim();
    final body = _textController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.preview,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            ...List<Widget>.generate(
              5,
              (i) => Icon(
                i < _rating ? Icons.star_rounded : Icons.star_border_rounded,
                color: i < _rating ? Colors.amber : theme.disabledColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 8),
            Text(_ratingWord(l, _rating),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
        if (title.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Text(title,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 8),
        Text(body.isEmpty ? l.noText : body, style: theme.textTheme.bodyMedium),
      ],
    );
  }

  Widget _navigation(AppLocalizations l) {
    // Gating each step on its own requirement, rather than letting an empty
    // rating or empty body reach the preview and fail at submit.
    final canAdvance = switch (_step) {
      // Also blocked while the existing review loads, so the user cannot skip
      // past step 1 before their current rating has been filled in.
      1 => _rating > 0 && !_loadingExisting,
      2 => _textController.text.trim().length >= kMinReviewLength &&
          _textController.text.characters.length <= kMaxReviewLength,
      _ => true,
    };

    return Row(
      children: <Widget>[
        if (_step > 1)
          TextButton(
            onPressed: _submitting ? null : () => setState(() => _step--),
            child: Text(l.back),
          ),
        const Spacer(),
        FilledButton(
          onPressed: (_submitting || !canAdvance) ? null : _next,
          child: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_step < _totalSteps ? l.next : l.submitReview),
        ),
      ],
    );
  }

  void _next() {
    final l = AppLocalizations.of(context)!;

    if (_step == 2) {
      final body = _textController.text.trim();
      if (body.length < kMinReviewLength) {
        setState(() => _textError = l.pleaseWriteAtLeastFiveCharacters);
        return;
      }
      if (_textController.text.characters.length > kMaxReviewLength) {
        setState(() => _textError = l.reviewTooLong(kMaxReviewLength));
        return;
      }
    }

    if (_step < _totalSteps) {
      setState(() => _step++);
      return;
    }
    _submitReview();
  }

  /// Turns the two database errors the new constraints can raise into readable
  /// messages, instead of surfacing a raw Postgres string to the user.
  ///
  /// - `self_review_not_allowed` / 42501 — the `reviews_reject_self` trigger.
  /// - 23505 — the `reviews_user_store_uniq` index, reachable if the existing
  ///   review could not be loaded (so the form submitted an insert) but one
  ///   does exist.
  String _errorMessage(AppLocalizations l, Object error) {
    final text = error.toString();
    if (text.contains('self_review_not_allowed') ||
        text.contains('your own store')) {
      return l.youCannotReviewYourOwnStore;
    }
    if (text.contains('23505') ||
        text.contains('reviews_user_store_uniq') ||
        text.contains('duplicate key')) {
      return l.editingExistingReview;
    }
    return l.failedToSubmitReviewMessage(text);
  }

  Future<void> _submitReview() async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final userId = ref.read(currentUserIdProvider);
    final user = SupabaseClientManager().user;
    if (userId == null || user == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l.pleaseSignInToSubmitReview)),
      );
      return;
    }

    setState(() => _submitting = true);

    final review = Review(
      id: '',
      storeId: widget.storeId,
      userId: userId,
      rating: _rating,
      title: _titleController.text.trim(),
      text: _textController.text.trim(),
      displayName: user.userMetadata?['full_name'] ?? l.user,
      photoUrl: user.userMetadata?['avatar_url'],
      deviceId: defaultTargetPlatform.name,
    );

    final wasEditing = _isEditing;

    try {
      await ref.read(reviewActionProvider.notifier).submitReview(review);
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(wasEditing ? l.reviewUpdated : l.reviewSubmitted)),
      );
    } catch (e) {
      // The original code touched `context` here with no mounted guard, so a
      // user who dismissed the sheet mid-request hit a use-after-dispose.
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(_errorMessage(l, e))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
