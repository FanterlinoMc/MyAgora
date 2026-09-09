import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import 'write_review_sheet.dart';

/// Entry point to the review flow from an embedded reviews list.
///
/// This used to be a second, independent review form with its own submit path.
/// It carried the same defects as the sheet (a rating pre-set to 5, no length
/// enforcement, `ScaffoldMessenger` touched after an await with no `mounted`
/// guard) and additionally collected a title that was silently discarded before
/// reaching the database.
///
/// It now opens [WriteReviewSheet], so there is exactly one review submission
/// path to keep correct. The self-review rule, the one-review-per-store
/// constraint, and validation all live behind that single flow. Presentation —
/// the sheet's 120 top inset, its r24 corner and its 44×4 handle — belongs to
/// [WriteReviewSheet.show], not to this card.
class ReviewForm extends ConsumerWidget {
  final String storeId;

  /// Retained for source compatibility with existing call sites; the sheet
  /// resolves the signed-in user itself.
  final String? currentUserId;

  const ReviewForm({required this.storeId, this.currentUserId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.mobilePageInset,
        vertical: AgoraTokens.s10,
      ),
      padding: const EdgeInsets.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      // Prompt above, action below. A button beside the prompt reads tidier at
      // 424, but its label is not flexible: at 320 and a large text scale the
      // two cannot share one row without one of them being cut.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.rate_review_outlined,
                size: AgoraTokens.icon21,
                color: AgoraTokens.accentOn(context),
              ),
              const SizedBox(width: AgoraTokens.s10),
              // The prompt wraps rather than ellipsising: it is a sentence,
              // and the row has no fixed height to protect.
              Expanded(
                child: Text(
                  l.rateYourExperience,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s14),
          FilledButton(
            onPressed: () => WriteReviewSheet.show(context, storeId: storeId),
            style: FilledButton.styleFrom(
              // Navy on accent, per the contrast rule the whole redesign uses.
              backgroundColor: AgoraTokens.accent,
              foregroundColor: AgoraTokens.onAccent,
              minimumSize:
                  const Size.fromHeight(AgoraTokens.secondaryButtonMin),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r11),
              ),
            ),
            child: Text(
              l.writeReview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.label13),
            ),
          ),
        ],
      ),
    );
  }
}
