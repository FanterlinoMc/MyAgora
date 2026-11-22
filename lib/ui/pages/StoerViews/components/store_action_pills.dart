// Chat · Reviews · Map — spec 2b, "action pills 38 h r11 gap 8 · icon 17".
//
// Every pill here goes somewhere that exists: chat opens a real conversation
// through `MessagesPro.saveRoom`, reviews open `/store/:storeId/reviews`, and
// the map opens `/NearMe` centred on the store. A store that never pinned
// coordinates gets no map pill rather than a pill that apologises.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/app_logger.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/compare_provider.dart';
import '../../chat_screen.dart';
import '../../explore/compare_widgets.dart' show toggleCompare;
import 'store_profile_data.dart';

/// Spec 2b: pills are 38 high, r11, with an 8 gap.
const double _pillGap = 8;

/// The three secondary actions.
///
/// A horizontally scrolling strip rather than three equal columns, for the
/// reason screen 2a's tab strip already documents: at a 320-wide frame each of
/// three columns gets about 89px, and "Reviews" — let alone "المراجعات" — needs
/// more than that beside a 17px glyph. Equal columns would clip the labels;
/// intrinsic widths and a strip that moves do not.
class StoreActionPills extends ConsumerWidget {
  final StoreModel store;

  const StoreActionPills({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final inCompare = ref.watch(
      compareSelectionProvider.select((ids) => ids.contains(store.id.trim())),
    );

    final pills = <Widget>[
      // Chatting with your own store opens a room with yourself.
      if (!viewerOwnsStore(ref, store))
        _ActionPill(
          icon: Icons.chat_bubble_outline_rounded,
          label: l10n.storeChatAction,
          onTap: () => openStoreChat(context, ref, store),
        ),
      _ActionPill(
        icon: Icons.star_border_rounded,
        label: l10n.reviews,
        onTap: () => context.push('/store/${store.id}/reviews'),
      ),
      // Adds or removes this store from the shared compare picks; the tray
      // under the page opens the comparison.
      if (store.id.trim().isNotEmpty)
        _ActionPill(
          icon: inCompare
              ? Icons.check_circle_rounded
              : Icons.compare_arrows_rounded,
          label: inCompare ? l10n.compareInComparison : l10n.compareTitle,
          onTap: () => toggleCompare(context, ref, storeId: store.id.trim()),
        ),
      if (storeHasLocation(store))
        _ActionPill(
          icon: Icons.map_outlined,
          label: l10n.map,
          onTap: () => _openMap(context, ref),
        ),
    ];

    // The strip's height has to be bounded because it scrolls horizontally, so
    // the 38 grows with the user's text scale rather than clipping the pill.
    final stripHeight =
        MediaQuery.textScalerOf(context).scale(AgoraTokens.minTarget);

    return SizedBox(
      height: stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.mobilePageInset,
        ),
        itemCount: pills.length,
        separatorBuilder: (_, __) => const SizedBox(width: _pillGap),
        itemBuilder: (context, index) => pills[index],
      ),
    );
  }

  /// Centres `/NearMe` on this store. Only reachable when the coordinates are
  /// real — see [storeHasLocation].
  void _openMap(BuildContext context, WidgetRef ref) {
    ref.read(cacheState)
      ..chanageLat(store.latitude)
      ..chanageLng(store.longitude)
      ..chanageRandomMap(store.categories)
      ..chanageName(store.businessName)
      ..routeSates();

    context.push('/NearMe');
  }
}

/// Opens [store]'s conversation, creating it if this is the first message.
///
/// Top-level rather than a method on [StoreActionPills] so screen 4b's desktop
/// card opens the same real conversation instead of a second copy of the
/// wiring. Behaviour is unchanged from 2b's pill.
///
/// Signed out, this routes to sign-in — the same outcome the follow control
/// takes, and a real one. Silently doing nothing would make the control
/// decorative for every signed-out visitor, which is most of the traffic a
/// shared profile link brings.
Future<void> openStoreChat(
  BuildContext context,
  WidgetRef ref,
  StoreModel store,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context)!;
  final user = ref.read(authStateStraem).valueOrNull;

  if (user == null) {
    context.push('/SignInPage');
    return;
  }

  final messages = ref.read(sendMessageNotifer);

  try {
    final room = await messages.saveRoom(
      senderId: store.id,
      roomId: store.id,
      photoUrl: store.photoUrl,
      userName: messages.name,
      storeName: store.businessName,
    );

    if (!context.mounted) return;

    context.pushNamed(
      'chatPage',
      extra: ChatPageArgs(
        title: store.businessName,
        roomId: room['roomId']?.toString() ?? '',
        storeId: store.id,
        photoUrl: store.photoUrl,
        userId: room['userId']?.toString() ?? '',
        showFavoriteAction: true,
      ).toMap(),
    );
  } catch (error) {
    AppLogger.error('Could not open chat for store ${store.id}: $error');
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.storeChatUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// One pill: 38 h, r11, hairline, a 17 glyph and a 14/700 label.
class _ActionPill extends ConsumerWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: label,
      // The redesign's chip: a white (`--surface`) fill with a control edge
      // (`--line-strong`). Flat; no shadow.
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            // No explicit height: a horizontal ListView hands its children a
            // tight cross-axis constraint, so the pill is exactly the strip's
            // 38 — and grows with it when the user scales text up.
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              border: Border.all(
                color: theme.colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: AgoraTokens.icon17,
                  color: theme.colorScheme.onSurface,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title14)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
