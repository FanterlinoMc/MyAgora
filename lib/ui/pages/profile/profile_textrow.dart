import 'package:myagoraz/Widgets/coming_soon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../Models/store.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/auth_user_state.dart';
import '../../../providers/unified_favorites_provider.dart';
import '../../Notification/favorite_heart_button.dart';
import '../chat_screen.dart';

// ignore: must_be_immutable
class TextProRow extends ConsumerWidget {
  late dynamic searchInfo;
  TextProRow({super.key, this.searchInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Consumer(builder: (context, ref, child) {
      final router = ref.read(cacheState);
      final saveRoom = ref.watch(sendMessageNotifer);
      final storeId = _storeIdFromSearchInfo();
      final businessName = _storeNameFromSearchInfo();
      final currentUserId = ref.watch(currentUserIdProvider);
      final authUserState = ref.watch(authUserStateProvider);
      final isOwnerProfile = authUserState.valueOrNull?.profile?.role ==
              'store_owner' &&
          currentUserId != null &&
          currentUserId.isNotEmpty &&
          _storeOwnerIdFromSearchInfo() == currentUserId;
      final isFavorite = storeId.isNotEmpty
          ? ref.watch(isStoreFavoritedProvider(storeId))
          : false;
      final isFavoritePending = storeId.isNotEmpty
          ? ref.watch(isStoreFavoritePendingProvider(storeId))
          : false;
      final favoriteCount = isOwnerProfile && storeId.isNotEmpty
          ? ref.watch(storeFavoriteCountProvider(storeId))
          : 0;
      return LayoutBuilder(builder: (context, constraints) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(
                  isOwnerProfile
                      ? Icons.favorite_rounded
                      : isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                  size: 15,
                  color: isOwnerProfile || isFavorite
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
                label: isOwnerProfile
                    ? ref.l((l) => l.arFixCSavedBy(favoriteCount))
                    : ref.l(
                        (localizations) =>
                            localizations.favorite ?? 'Favorite',
                      ),
                onTap: isOwnerProfile
                    ? () => _showFavoriteCustomersSheet(
                          context,
                          storeId,
                          businessName,
                        )
                    : isFavoritePending
                        ? null
                        : () => _handleFavoriteTap(context, ref),
              ),
            ),
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.reviews_outlined,
                    size: 15, color: Theme.of(context).colorScheme.primary),
                label:
                    ref.l((localizations) => localizations.review ?? 'Review'),
                onTap: () => _handleReviewTap(router, context, ref),
              ),
            ),
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.location_pin,
                    size: 15, color: Theme.of(context).colorScheme.primary),
                label: ref
                    .l((localizations) => localizations.location ?? 'Location'),
                onTap: () => _handleLocationTap(router, context),
              ),
            ),
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.message_outlined,
                    size: 15, color: Theme.of(context).colorScheme.primary),
                label: ref.l((localizations) => localizations.chats ?? 'Chats'),
                onTap: () => _handleChatTap(context, ref, saveRoom),
              ),
            ),
          ],
        );
      });
    });
  }

  Widget _buildActionCard({
    required BuildContext context,
    required Icon icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    final size = MediaQuery.of(context).size;
    return InkWell(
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
            String storeId = '';
            if (searchInfo is StoreModel) {
              storeId = (searchInfo as StoreModel).id;
            } else if (searchInfo is Map) {
              final Map data = searchInfo as Map;
              storeId = (data['id'] ?? data['owner_id'] ?? data['userId'])
                      ?.toString() ??
                  '';
            }

            router.chanageRandomString(storeId);
            router.routeSates();
            if (context.mounted) {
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
      double? lat;
      double? lng;
      String categories = '';
      String businessName = 'Store';

      if (searchInfo is StoreModel) {
        final store = searchInfo as StoreModel;
        lat = store.latitude;
        lng = store.longitude;
        categories = store.categories;
        businessName = store.businessName;
      } else if (searchInfo is Map) {
        lat = searchInfo!['latitude']?.toDouble();
        lng = searchInfo!['longitude']?.toDouble();
        categories = searchInfo!['categories']?.toString() ?? '';
        businessName = searchInfo!['businessName']?.toString() ?? 'Store';
      }

      if (lat == null || lng == null) {
        AppLogger.debug('Invalid coordinates: lat=$lat, lng=$lng');
        _showLocationError(
          context,
          AppLocalizations.of(context)?.arFixBInvalidLocationData ??
              'Invalid location data',
        );
        return;
      }

      if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
        AppLogger.debug('Coordinates out of range: lat=$lat, lng=$lng');
        _showLocationError(
          context,
          AppLocalizations.of(context)?.arFixBLocationCoordinatesInvalid ??
              'Location coordinates are invalid',
        );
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
      _showLocationError(
        context,
        AppLocalizations.of(context)?.arFixBLocationNavigateFailed ??
            'Failed to navigate to location',
      );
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

  Future<void> _handleChatTap(
    BuildContext context,
    WidgetRef ref,
    dynamic saveRoom,
  ) async {
    final authState = ref.read(authStateStraem);
    authState.when(
      data: (user) async {
        if (user == null) {
          if (context.mounted) {
            context.go('/SignInPage');
          }
          return;
        }

        final storeId = _storeIdFromSearchInfo();
        if (storeId.isEmpty) {
          return;
        }

        try {
          final chatRoom = await saveRoom.saveRoom(
            senderId: storeId,
            roomId: storeId,
            photoUrl: _storePhotoFromSearchInfo(),
            userName: saveRoom.name,
            storeName: _storeNameFromSearchInfo(),
          );

          if (context.mounted) {
            context.pushNamed(
              'ChatList',
              extra: ChatPageArgs(
                title: _storeNameFromSearchInfo(),
                roomId: chatRoom['roomId']?.toString() ?? '',
                storeId: storeId,
                photoUrl: _storePhotoFromSearchInfo(),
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
              message: AppLocalizations.of(context)?.storeChatUnavailable ??
                  'Could not open chat right now.',
              isError: true,
            );
          }
        }
      },
      loading: () {},
      error: (_, __) {},
    );
  }

  Future<void> _handleFavoriteTap(BuildContext context, WidgetRef ref) async {
    final authState = ref.read(authStateStraem);
    authState.when(
      data: (user) async {
        if (user == null) {
          if (context.mounted) {
            context.go('/SignInPage');
          }
          return;
        }

        final storeId = _storeIdFromSearchInfo();
        if (storeId.isEmpty) {
          return;
        }

        final result =
            await ref.read(unifiedFavoritesProvider.notifier).toggleStore(
                  storeId: storeId,
                  storeName: _storeNameFromSearchInfo(),
                );
        if (context.mounted) {
          showFavoriteFeedback(
            context,
            message: result.message,
            isError: !result.success,
          );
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
                  data: (customers) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ref.l(
                            (l) => l.arFixCStoreFavoritesTitle(businessName),
                          ),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ref.l(
                            (l) => l.arFixCCustomersSaved(customers.length),
                          ),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 16),
                        if (customers.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              ref.l((l) => l.arFixBNoFavoriteCustomers),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          )
                        else
                          Flexible(
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: customers.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final customer = customers[index];
                                final name =
                                    (customer['name'] ??
                                            ref.l((l) => l.customer))
                                        .toString();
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
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, __) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      ref.l((l) => l.arFixBFavoriteCustomersLoadFailed),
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

  String _storeIdFromSearchInfo() {
    if (searchInfo is StoreModel) {
      return (searchInfo as StoreModel).id;
    }
    if (searchInfo is Map) {
      final data = searchInfo as Map;
      return (data['id'] ??
                  data['storeId'] ??
                  data['owner_id'] ??
                  data['userId'])
              ?.toString() ??
          '';
    }
    return '';
  }

  String _storeNameFromSearchInfo() {
    if (searchInfo is StoreModel) {
      return (searchInfo as StoreModel).businessName;
    }
    if (searchInfo is Map) {
      final data = searchInfo as Map;
      return (data['businessName'] ?? data['business_name'] ?? 'Store')
              ?.toString() ??
          'Store';
    }
    return 'Store';
  }

  String _storePhotoFromSearchInfo() {
    if (searchInfo is StoreModel) {
      return (searchInfo as StoreModel).photoUrl;
    }
    if (searchInfo is Map) {
      final data = searchInfo as Map;
      return resolveMediaUrl(
        data['photoUrl'] ?? data['photo_url'] ?? '',
        bucketCandidates: storeImageBuckets,
      );
    }
    return '';
  }

  String _storeOwnerIdFromSearchInfo() {
    if (searchInfo is StoreModel) {
      return (searchInfo as StoreModel).ownerId;
    }
    if (searchInfo is Map) {
      final data = searchInfo as Map;
      return (data['owner_id'] ?? data['ownerId'] ?? data['userId'])
              ?.toString() ??
          '';
    }
    return '';
  }
}
