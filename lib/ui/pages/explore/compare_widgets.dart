// Compare — the pieces any screen can carry: the toggle on a store and the
// tray that says how many are picked.
//
// Both read and write the one shared selection (`compareSelectionProvider`,
// `lib/providers/compare_provider.dart`): up to three stores, any category,
// kept on the device. A fourth pick is refused with a note; nothing is
// swapped out silently. The tray opens the Compare page (`/compare`), which
// also works with a single pick, so the shopper can add the rest there.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/compare_provider.dart';
import 'components/ranked_formatting.dart' show localeInt;

/// Adds or removes a store from the compare picks, and says so when the
/// picks are already full.
CompareToggleResult toggleCompare(
  BuildContext context,
  WidgetRef ref, {
  required String storeId,
}) {
  final result = ref.read(compareSelectionProvider.notifier).toggle(storeId);
  if (result == CompareToggleResult.full) {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.compareFullNote),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: l10n.compareOpen,
            onPressed: () => context.push('/compare'),
          ),
        ),
      );
  }
  return result;
}

/// The compare toggle for one store: an outline icon when not picked, a
/// filled check when picked. 44 x 44.
class CompareToggleButton extends ConsumerWidget {
  final String storeId;
  final String storeName;

  /// The unpicked glyph's colour; defaults to `onSurfaceVariant`.
  final Color? color;

  const CompareToggleButton({
    super.key,
    required this.storeId,
    required this.storeName,
    this.color,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final id = storeId.trim();
    if (id.isEmpty) return const SizedBox.shrink();
    final picked = ref.watch(
      compareSelectionProvider.select((ids) => ids.contains(id)),
    );

    return IconButton(
      onPressed: () => toggleCompare(context, ref, storeId: id),
      tooltip: picked
          ? l10n.compareRemoveStore(storeName)
          : l10n.compareAddStore(storeName),
      isSelected: picked,
      icon: Icon(
        Icons.compare_arrows_rounded,
        color: color ?? colorScheme.onSurfaceVariant,
      ),
      selectedIcon: Icon(
        Icons.check_circle_rounded,
        color: colorScheme.primary,
      ),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    );
  }
}

/// "2 picked · Clear · Compare", pinned under a page's content. Draws
/// nothing while no store is picked.
///
/// Put it below the page's scrolling body in a `Column` (content in an
/// `Expanded`), never over the shell's navigation bar.
class CompareTray extends ConsumerWidget {
  /// The widest the tray's content grows (it centres beyond that).
  final double maxWidth;

  const CompareTray({super.key, this.maxWidth = 1120});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(compareSelectionProvider);
    if (ids.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final count = ids.length;

    return Material(
      color: colorScheme.surfaceContainerLow,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 12, 8),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Row(
              children: <Widget>[
                Icon(
                  Icons.compare_arrows_rounded,
                  size: AgoraTokens.icon20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      count < 2
                          ? '${l10n.compareTrayPicked(count, localeInt(context, count))} · ${l10n.compareTrayPickMore}'
                          : l10n.compareTrayPicked(
                              count,
                              localeInt(context, count),
                            ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.label125,
                      ).copyWith(color: colorScheme.onSurface),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () =>
                      ref.read(compareSelectionProvider.notifier).clear(),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                  ),
                  child: Text(l10n.compareClear),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: () => context.push('/compare'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(44, 44),
                  ),
                  child: Text(l10n.compareOpen),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
