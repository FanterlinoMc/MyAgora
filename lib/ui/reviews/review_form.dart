import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
/// constraint, and validation all live behind that single flow.
class ReviewForm extends ConsumerWidget {
  final String storeId;

  /// Retained for source compatibility with existing call sites; the sheet
  /// resolves the signed-in user itself.
  final String? currentUserId;

  const ReviewForm({required this.storeId, this.currentUserId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Icon(Icons.rate_review_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l.rateYourExperience,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => WriteReviewSheet(storeId: storeId),
              ),
              child: Text(l.writeReview),
            ),
          ],
        ),
      ),
    );
  }
}
