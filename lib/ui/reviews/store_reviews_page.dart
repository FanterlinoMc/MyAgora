import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/unified_favorites_provider.dart';
import 'reviews_list.dart';
import '../Notification/favorite_heart_button.dart';
import 'write_review_sheet.dart';

class StoreReviewsPage extends ConsumerWidget {
  final String storeId;
  const StoreReviewsPage({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final isFavorited = ref.watch(isStoreFavoritedProvider(storeId));
    final isPending = ref.watch(isStoreFavoritePendingProvider(storeId));
    final authState = ref.watch(authUserStateProvider);
    final isStoreOwner = authState.valueOrNull?.profile?.role == 'store_owner';
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AdaptiveAppBar(
        title: Text(l.reviews),
        centerTitle: true,
        actions: [
          FavoriteHeartButton(
            isFavorited: isFavorited,
            isBusy: isPending,
            tooltip: l.favoriteStore,
            onPressed: () async {
              final result = await ref
                  .read(unifiedFavoritesProvider.notifier)
                  .toggleStore(storeId: storeId, storeName: 'store');
              if (context.mounted) {
                showFavoriteFeedback(
                  context,
                  message: result.message,
                  isError: !result.success,
                );
              }
            },
          ),
        ],
      ),
      body: ReviewsListPage(storeId: storeId),
      floatingActionButton: isStoreOwner
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                showModalBottomSheet(
                    context: context,
                    backgroundColor: theme.colorScheme.surface,
                    isScrollControlled: true,
                    builder: (_) => WriteReviewSheet(storeId: storeId));
              },
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              icon: const Icon(Icons.rate_review),
              label: Text(l.writeReview),
            ),
    );
  }
}
