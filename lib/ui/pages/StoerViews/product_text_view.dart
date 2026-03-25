import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/auth_user_state.dart';
import '../../../providers/unified_favorites_provider.dart';
import '../../Notification/favorite_heart_button.dart';
import '../chat_screen.dart';

class ProductTextView extends ConsumerWidget {
  final StoreModel? searchInfo;

  const ProductTextView({super.key, this.searchInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Consumer(builder: (context, ref, child) {
      final saveRoom = ref.watch(sendMessageNotifer);
      final router = ref.read(cacheState);
      final storeId = searchInfo?.id;
      final currentUserId = ref.watch(currentUserIdProvider);
      final authUserState = ref.watch(authUserStateProvider);
      final isOwnerProfile = authUserState.valueOrNull?.profile?.role ==
              'store_owner' &&
          currentUserId != null &&
          currentUserId.isNotEmpty &&
          searchInfo?.ownerId == currentUserId;
      final isFavorite = storeId != null && storeId.isNotEmpty
          ? ref.watch(isStoreFavoritedProvider(storeId))
          : false;
      final isFavoritePending = storeId != null && storeId.isNotEmpty
          ? ref.watch(isStoreFavoritePendingProvider(storeId))
          : false;
      final favoriteCount = isOwnerProfile && storeId != null && storeId.isNotEmpty
          ? ref.watch(storeFavoriteCountProvider(storeId))
          : 0;

      return Row(
        children: [
          _buildActionCard(
            context: context,
            icon: Icon(
              isOwnerProfile
                  ? Icons.favorite
                  : isFavorite
                      ? Icons.favorite
                      : Icons.favorite_border,
              size: 15,
              color: isOwnerProfile || isFavorite
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
            label: isOwnerProfile
                ? 'Saved by $favoriteCount'
                : ref.l((localizations) => localizations.favorite),
            onTap: isOwnerProfile
                ? () => _showFavoriteCustomersSheet(
                      context,
                      searchInfo!.id,
                      searchInfo!.businessName,
                    )
                : isFavoritePending
                    ? null
                    : () => _handleFavoriteTap(context, ref),
          ),
          _buildActionCard(
            context: context,
            icon: Icon(Icons.reviews_outlined,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.review),
            onTap: () => _handleReviewTap(router, context, ref),
          ),
          _buildActionCard(
            context: context,
            icon: Icon(Icons.location_pin,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.location),
            onTap: () => _handleLocationTap(router, context),
          ),
          _buildActionCard(
            context: context,
            icon: Icon(Icons.message_outlined,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.chats),
            onTap: () => _handleChatTap(saveRoom, context, ref),
          ),
        ],
      );
    });
  }

  Future<void> _handleFavoriteTap(BuildContext context, WidgetRef ref) async {
    if (searchInfo == null) return;

    final authState = ref.read(authStateStraem);
    authState.when(
      data: (user) async {
        if (user == null) {
          _showAuthDialog(context, ref);
        } else {
          final result =
              await ref.read(unifiedFavoritesProvider.notifier).toggleStore(
                    storeId: searchInfo!.id,
                    storeName: searchInfo!.businessName,
                  );
          if (context.mounted) {
            showFavoriteFeedback(
              context,
              message: result.message,
              isError: !result.success,
            );
          }
        }
      },
      loading: () {},
      error: (_, __) {},
    );
  }

  void _showFavoriteCustomersSheet(
    BuildContext context,
    String storeId,
    String businessName,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final customersAsync = ref.watch(storeFavoriteCustomersProvider(storeId));
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: customersAsync.when(
                  data: (customers) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$businessName favorites',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${customers.length} customer${customers.length == 1 ? '' : 's'} saved this store',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color:
                                  Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 16),
                      if (customers.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'No customers have saved this store yet.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: customers.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final customer = customers[index];
                              final name =
                                  (customer['name'] ?? 'Customer').toString();
                              final email =
                                  (customer['email'] ?? '').toString().trim();
                              final photoUrl =
                                  (customer['photo_url'] ?? '').toString().trim();

                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundImage: photoUrl.isNotEmpty
                                      ? NetworkImage(photoUrl)
                                      : null,
                                  child: photoUrl.isEmpty
                                      ? Text(
                                          name.isNotEmpty
                                              ? name.substring(0, 1).toUpperCase()
                                              : 'C',
                                        )
                                      : null,
                                ),
                                title: Text(name),
                                subtitle:
                                    email.isNotEmpty ? Text(email) : null,
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Could not load favorite customers right now.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAuthDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ref.l((l) => l.authenticationRequired)),
        content: Text(ref.l((l) => l.authenticationRequired)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(ref.l((l) => l.dismiss)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              context.go('/SignInPage');
            },
            child: Text(ref.l((l) => l.signIn)),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required BuildContext context,
    required Icon icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Chip(
          labelStyle: rowTextStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurface),
          shadowColor: Theme.of(context).colorScheme.shadow.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              width: 1.5,
            ),
          ),
          label: Text(
              textAlign: TextAlign.center,
              label,
              style: rowTextStyle.copyWith(
                  color: Theme.of(context).colorScheme.onSurface)),
          avatar: icon,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const ComingSoon(),
    );
  }

  void _handleReviewTap(dynamic router, BuildContext context, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    //  final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: MediaQuery.of(context).viewInsets,
              child: AlertDialog(
                title: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                content: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child:
                        Text(ref.l((localizations) => localizations.dismiss)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (context.mounted) {
                        context.go('/SignInPage');
                      }
                    },
                    child: Text(ref.l((localizations) => localizations.signIn)),
                  ),
                ],
              ),
            ),
          );
        } else {
          try {
            final storeId = searchInfo?.id ?? '';
            router.chanageRandomString(storeId);
            router.routeSates();
            if (context.mounted) {
              // Navigate to the store reviews page (uses route added in router.dart)
              if (storeId.isNotEmpty) {
                context.push('/store/$storeId/reviews');
              } else {
                AppLogger.debug(
                    'storeId missing in searchInfo, fallback to /ReviewPage');
                context.push('/ReviewPage');
              }
            }
          } catch (e) {
            AppLogger.debug('Error navigating to review page: $e');
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }

  void _handleLocationTap(dynamic router, BuildContext context) {
    try {
      // Validate store data before navigation
      final lat = searchInfo!.latitude;
      final lng = searchInfo!.longitude;
      final categories = searchInfo!.categories;
      final businessName = searchInfo!.businessName;

      if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
        AppLogger.debug('Coordinates out of range: lat=$lat, lng=$lng');
        _showLocationError(context, 'Location coordinates are invalid');
        return;
      }

      router
        ..chanageLat(lat)
        ..chanageLng(lng)
        ..chanageRandomMap(categories)
        ..chanageName(businessName)
        ..routeSates();

      if (context.mounted) {
        context.push('/NearMe');
      }
    } catch (e) {
      AppLogger.debug('Error navigating to location: $e');
      _showLocationError(context, 'Failed to navigate to location');
    }
  }

  void _showLocationError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _handleChatTap(saveRoom, BuildContext context, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    //  final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: MediaQuery.of(context).viewInsets,
              child: AlertDialog(
                title: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                content: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child:
                        Text(ref.l((localizations) => localizations.dismiss)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (context.mounted) {
                        context.go('/SignInPage');
                      }
                    },
                    child: Text(ref.l((localizations) => localizations.signIn)),
                  ),
                ],
              ),
            ),
          );
        } else {
          try {
            final chatRoom = await saveRoom.saveRoom(
              senderId: searchInfo!.id,
              roomId: searchInfo!.id,
              photoUrl: searchInfo!.photoUrl,
              userName: saveRoom.name,
              storeName: searchInfo!.businessName,
            );

            if (context.mounted) {
              context.pushNamed(
                'chatPage',
                extra: ChatPageArgs(
                  title: searchInfo!.businessName,
                  roomId: chatRoom['roomId']?.toString() ?? '',
                  storeId: searchInfo!.id,
                  photoUrl: searchInfo!.photoUrl,
                  userId: chatRoom['userId']?.toString() ?? '',
                  showFavoriteAction: true,
                ).toMap(),
              );
            }
          } catch (e) {
            AppLogger.debug('Error starting chat: $e');
            if (context.mounted) {
              showFavoriteFeedback(
                context,
                message: 'Could not open chat right now.',
                isError: true,
              );
            }
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }
}
