import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/providers/auth_provider.dart';
import 'package:myagoraz/services/supabase/supabase_client.dart';

import '../../Models/review.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/review_providers.dart';
import '../../helpers/streams_providers.dart' show selectedStoreStream;
import '../../providers/repository_providers.dart' show storeRepositoryProvider;
import '../../providers/store_review_provider.dart' show storeDetailProvider;
import '../pages/explore/components/ranked_formatting.dart';

/// Maximum review length. Previously the sheet displayed a `/500` counter with
/// no enforcement behind it, so a user could type past the limit and only find
/// out on submit.
const int kMaxReviewLength = 500;

/// Minimum body length, matching the validator the other review entry point
/// already used.
const int kMinReviewLength = 5;

/// Write a review — spec 2d.
///
/// Three steps behind a visible rail: choose a rating, write the review, read
/// it back. The rating stays summarised and re-editable while you type, the
/// character count is honest about the five-character floor, and the note
/// under the textarea states the real ±0.05 wording effect rather than
/// implying a verdict — `SentimentService` feeds
/// `RealtimeRankingService.calculateRankingScore` a modifier of exactly
/// +0.05 / 0 / −0.05, and nothing wider.
///
/// Nothing here is fixed-height. The spec's boxes (title field 46, textarea
/// 104, buttons 48) are *minimums*, because a locale or a text scale that
/// needs a second line has to get one rather than be clipped.
class WriteReviewSheet extends ConsumerStatefulWidget {
  final String storeId;
  const WriteReviewSheet({super.key, required this.storeId});

  /// The one way to present this sheet.
  ///
  /// Shape, extent and the drag handle belong to `showModalBottomSheet`, not
  /// to the widget, so a call site that rolled its own lost the spec's
  /// "Sheet top 120 · r24 · handle 44×4". Both entry points route through
  /// here; the handle is drawn by the sheet itself because Material's own is a
  /// fixed 32×4 that no parameter can resize.
  ///
  /// Refuses the store's owner with a snackbar (`reviewOwnerCannotReview`)
  /// instead of opening, so every entry point is covered, including ones
  /// outside 2c/4g. The check reads the store row the screen already holds
  /// when it can, else asks once; a failed lookup opens the sheet, because
  /// the `reviews_reject_self` trigger is the rule and a shopper must not be
  /// locked out by a network blip.
  static Future<void> show(
    BuildContext context, {
    required String storeId,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context)!;
    final userId = container.read(currentUserIdProvider)?.trim() ?? '';
    if (userId.isNotEmpty) {
      bool owns;
      // Only when the screen already holds the store row: reading the
      // provider cold would start a fetch and drop it at once.
      final known = container.exists(selectedStoreStream(storeId))
          ? container.read(storeOwnershipProvider(storeId))
          : StoreOwnership.unknown;
      if (known != StoreOwnership.unknown) {
        owns = known == StoreOwnership.owner;
      } else {
        try {
          final store = await container
              .read(storeRepositoryProvider)
              .getStoreById(storeId)
              .timeout(const Duration(seconds: 8));
          owns = storeOwnedByUser(store, userId);
        } catch (_) {
          owns = false;
        }
      }
      if (owns) {
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n.reviewOwnerCannotReview)),
        );
        return;
      }
      if (!context.mounted) return;
    }
    final double height = MediaQuery.sizeOf(context).height;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      constraints: BoxConstraints(
        // Half the viewport is the floor, so a short window (a folded phone,
        // a browser with a toolbar) does not end up with a sheet of negative
        // height.
        maxHeight: math.max(
          height * 0.5,
          height - AgoraTokens.sheetTopInset,
        ),
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AgoraTokens.sheetTopRadiusMax),
        ),
      ),
      builder: (_) => WriteReviewSheet(storeId: storeId),
    );
  }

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

  // ── Layout ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;

    return KeyboardVisibilityBuilder(builder: (context, isKeyboardVisible) {
      return Padding(
        // The whole sheet lifts, not just its scroll view: the footer carries
        // Next, and a footer under the keyboard is a form you cannot finish.
        padding: EdgeInsets.only(
          bottom:
              isKeyboardVisible ? MediaQuery.viewInsetsOf(context).bottom : 0,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _handle(),
              _header(l),
              // Flexible, so the body scrolls and the header and footer stay
              // put. `mainAxisSize.min` keeps a short step from stretching the
              // sheet to the full 120-inset extent.
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.mobilePageInset,
                    0,
                    AgoraTokens.mobilePageInset,
                    AgoraTokens.s18,
                  ),
                  child: _body(l),
                ),
              ),
              _footer(l),
            ],
          ),
        ),
      );
    });
  }

  Widget _handle() {
    return Padding(
      padding: const EdgeInsets.only(
        top: AgoraTokens.s10,
        bottom: AgoraTokens.s14,
      ),
      child: Center(
        child: Container(
          width: AgoraTokens.sheetHandleWidthWide,
          height: AgoraTokens.bar4,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.outline,
            // Radius is half the height, so the handle reads as a lozenge —
            // the same treatment every bar in the spec gets.
            borderRadius: BorderRadius.circular(AgoraTokens.bar4 / 2),
          ),
        ),
      ),
    );
  }

  Widget _header(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;
    // Real data or nothing: the store's name comes from `stores.business_name`
    // and simply does not render until it has arrived.
    final storeName =
        ref.watch(storeDetailProvider(widget.storeId)).valueOrNull?.businessName;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              // Both cells flex. The eyebrow is short in either language, but
              // an unbounded Text beside an Expanded is the one arrangement
              // that can overflow a 320 row at a large text scale.
              Flexible(
                flex: 4,
                child: Text(
                  l.reviewStepOf(_step, _totalSteps).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.eyebrow11)
                      .copyWith(color: colorScheme.primary),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              Expanded(
                flex: 6,
                child: Text(
                  storeName ?? '',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label125)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s10),
          _progressRail(l),
        ],
      ),
    );
  }

  /// The question, and the edit-mode note under it.
  ///
  /// It scrolls with the body rather than being pinned beside the rail: with
  /// the keyboard open on a short window the sheet has very little height
  /// left, and a pinned two-line 24/900 heading is what would push the footer
  /// out of the column.
  Widget _questionBlock(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          _question(l),
          style: ref
              .localizedStyle(AgoraTokens.displayMobile24)
              .copyWith(color: colorScheme.onSurface),
        ),
        if (_isEditing) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            l.editingExistingReview,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AgoraTokens.s18),
      ],
    );
  }

  String _question(AppLocalizations l) {
    switch (_step) {
      case 1:
        return l.rateYourExperience;
      case 2:
        return l.reviewQuestionStep2;
      default:
        return l.preview;
    }
  }

  /// Three discrete segments, not a continuous bar — the spec draws steps, and
  /// a filling bar would suggest progress it cannot measure.
  ///
  /// A plain `Row` fills from the start edge, which is the right edge in
  /// Arabic, so no mirroring code is needed here.
  Widget _progressRail(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      label: l.reviewStepOf(_step, _totalSteps),
      child: ExcludeSemantics(
        child: Row(
          children: List<Widget>.generate(_totalSteps, (i) {
            final bool reached = i < _step;
            return Expanded(
              child: Padding(
                // The gap between segments is their own height, which is what
                // makes three bars read as three rather than as one rule.
                padding: EdgeInsetsDirectional.only(
                  end: i == _totalSteps - 1 ? 0 : AgoraTokens.bar4,
                ),
                child: Container(
                  height: AgoraTokens.bar4,
                  decoration: BoxDecoration(
                    color: reached
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AgoraTokens.bar4 / 2),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _questionBlock(l),
        if (_loadingExisting)
          const SizedBox(
            width: double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AgoraTokens.s26),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (_step == 1)
          _ratingStep(l)
        else if (_step == 2)
          _writeStep(l)
        else
          _previewStep(l),
      ],
    );
  }

  // ── Step 1: the rating ────────────────────────────────────────────────────

  Widget _ratingStep(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // FittedBox keeps five 48dp targets on one line at 320dp width instead
        // of overflowing.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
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
                  color: filled
                      ? colorScheme.tertiary
                      : colorScheme.onSurfaceVariant,
                  size: AgoraTokens.icon24,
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
        const SizedBox(height: AgoraTokens.s10),
        Text(
          _rating == 0 ? l.selectARatingToContinue : _ratingWord(l, _rating),
          style: ref
              .localizedStyle(
                  _rating == 0 ? AgoraTokens.body135 : AgoraTokens.title15)
              .copyWith(
                color: _rating == 0
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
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

  // ── Step 2: the writing ───────────────────────────────────────────────────

  /// The rating from step 1, summarised and still editable — spec 2d:
  /// "Rating strip pad 11/13 r12 · stars 18px".
  ///
  /// "Change" returns to step 1 rather than opening a second star editor. Two
  /// editors would mean two pieces of state for one value.
  Widget _ratingStrip(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.reviewRatingStripPadH,
        vertical: AgoraTokens.reviewRatingStripPadV,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            label: l.ratingStarsLabel(_rating),
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(
                  5,
                  (i) => Icon(
                    i < _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: AgoraTokens.icon18,
                    color: i < _rating
                        ? colorScheme.tertiary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          // The action takes the rest of the row and aligns to the end, so a
          // long "Change" at a large text scale ellipsises inside its own
          // button instead of pushing the stars off the strip.
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed:
                    _submitting ? null : () => setState(() => _step = 1),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s10,
                  ),
                  minimumSize: const Size(0, AgoraTokens.minTarget),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  l.reviewChangeRating,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.label13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _writeStep(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;
    final length = _textController.text.characters.length;
    final overLimit = length > kMaxReviewLength;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _ratingStrip(l),
        const SizedBox(height: AgoraTokens.s18),
        _fieldLabel(l.reviewTitleOptional),
        const SizedBox(height: AgoraTokens.s10),
        ConstrainedBox(
          // A minimum, not a fixed height: the spec's 46 box would clip the
          // line the user is typing at a large text scale.
          constraints: const BoxConstraints(minHeight: AgoraTokens.textInputMax),
          child: TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            maxLength: 80,
            cursorColor: colorScheme.primary,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurface),
            decoration: _inputDecoration(hint: l.reviewTitleHint),
          ),
        ),
        const SizedBox(height: AgoraTokens.s18),
        Row(
          children: <Widget>[
            Expanded(child: _fieldLabel(l.reviewTextLabel)),
            const SizedBox(width: AgoraTokens.s10),
            Text(
              // Western digits at both ends, the treatment the spec gives
              // every count in the app.
              '${latinInt(length)} / ${latinInt(kMaxReviewLength)}',
              style: AgoraTokens.numerals(AgoraTokens.label12).copyWith(
                color: overLimit
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: AgoraTokens.textareaHeight),
          child: TextField(
            controller: _textController,
            minLines: 4,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textAlignVertical: TextAlignVertical.top,
            // Hard limit, so the counter above now describes something real.
            maxLength: kMaxReviewLength,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            cursorColor: colorScheme.primary,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurface),
            decoration: _inputDecoration(
              hint: l.shareDetails,
              // The spec draws this one with a 1.5px ring at rest, not only on
              // focus: it is the field the whole sheet exists for.
              restingRingWidth: AgoraTokens.focusRingWidth,
            ),
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        // The validator's message replaces the note rather than adding a third
        // line under a 104-high box.
        Text(
          _textError ?? l.reviewToneNote,
          style: ref.localizedStyle(AgoraTokens.footnote115).copyWith(
                color: _textError != null
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String text) => Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref.localizedStyle(AgoraTokens.label125).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      );

  InputDecoration _inputDecoration({
    required String hint,
    double restingRingWidth = AgoraTokens.hairlineWidth,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    OutlineInputBorder ring(Color color, double width) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.reviewRatingStripPadH,
        vertical: AgoraTokens.reviewRatingStripPadV,
      ),
      hintText: hint,
      hintStyle: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: colorScheme.onSurfaceVariant),
      filled: true,
      fillColor: colorScheme.surfaceContainerLow,
      // The counter lives on the label row above the field, where the spec
      // draws it; Material's built-in one would be a second, duplicate count.
      counterText: '',
      border: ring(colorScheme.outline, restingRingWidth),
      enabledBorder: ring(colorScheme.outline, restingRingWidth),
      focusedBorder:
          ring(colorScheme.primary, AgoraTokens.focusRingWidth),
    );
  }

  // ── Step 3: reading it back ───────────────────────────────────────────────

  Widget _previewStep(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;
    final title = _titleController.text.trim();
    final body = _textController.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _ratingStrip(l),
        const SizedBox(height: AgoraTokens.s18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AgoraTokens.s14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
            border: Border.all(
              color: colorScheme.outlineVariant,
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (title.isNotEmpty) ...<Widget>[
                Text(
                  title,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: colorScheme.onSurface),
                ),
                const SizedBox(height: AgoraTokens.s10),
              ],
              Text(
                body.isEmpty ? l.noText : body,
                style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                      color: body.isEmpty
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onSurface,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          l.reviewToneNote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  // ── Footer ────────────────────────────────────────────────────────────────

  Widget _footer(AppLocalizations l) {
    final colorScheme = Theme.of(context).colorScheme;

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

    return Container(
      decoration: BoxDecoration(
        border: BorderDirectional(
          top: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      padding: const EdgeInsets.all(AgoraTokens.mobilePageInset),
      child: Row(
        children: <Widget>[
          if (_step > 1) ...<Widget>[
            SizedBox(
              width: AgoraTokens.sheetBackWidth,
              child: OutlinedButton(
                onPressed: _submitting ? null : () => setState(() => _step--),
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.onSurface,
                  minimumSize:
                      const Size.fromHeight(AgoraTokens.primaryButtonMin),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s10,
                  ),
                  side: BorderSide(
                    color: colorScheme.outline,
                    width: AgoraTokens.hairlineWidth,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                ),
                child: Text(
                  l.back,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.label13),
                ),
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
          ],
          Expanded(
            child: FilledButton(
              onPressed: (_submitting || !canAdvance) ? null : _next,
              style: FilledButton.styleFrom(
                // The sheet's one filled primary: plum with white ink on
                // paper, light plum with dark plum ink in dark.
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                disabledBackgroundColor:
                    colorScheme.surfaceContainerHigh,
                disabledForegroundColor: colorScheme.onSurfaceVariant,
                minimumSize:
                    const Size.fromHeight(AgoraTokens.primaryButtonMin),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                ),
              ),
              child: _submitting
                  ? SizedBox(
                      width: AgoraTokens.icon17,
                      height: AgoraTokens.icon17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : Text(
                      _step < _totalSteps ? l.next : l.submitReview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.title15),
                    ),
            ),
          ),
        ],
      ),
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
