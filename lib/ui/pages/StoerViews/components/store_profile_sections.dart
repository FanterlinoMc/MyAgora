// The section switcher — spec 2b: "Products 34 · Feed 12", underline 3px,
// label 14/700.
//
// Products lead over Feed because that is what a shopper came for. The counts
// are the lengths of the lists actually loaded; until a list has loaded, its
// tab carries no number rather than a zero it has not verified.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import 'store_profile_data.dart';

/// Which half of the profile is showing.
enum StoreProfileSection { products, feed }

/// The selected section. Held above the page so it survives a rebuild of the
/// slivers underneath it.
final storeProfileSectionProvider =
    StateProvider.autoDispose<StoreProfileSection>(
        (ref) => StoreProfileSection.products);

/// Two labels over a 3px rule.
class StoreProfileSectionBar extends ConsumerWidget {
  /// Null while the count is unknown — the tab then shows its label alone.
  final int? productCount;
  final int? postCount;

  const StoreProfileSectionBar({
    super.key,
    required this.productCount,
    required this.postCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(storeProfileSectionProvider);
    final productLabel = ref.l((l) => l.products);
    final feedLabel = ref.l((l) => l.feed);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.mobilePageInset,
        ),
        child: Row(
          children: <Widget>[
            _SectionTab(
              label: productLabel,
              count: productCount,
              selected: selected == StoreProfileSection.products,
              onTap: () => ref
                  .read(storeProfileSectionProvider.notifier)
                  .state = StoreProfileSection.products,
            ),
            const SizedBox(width: AgoraTokens.s22),
            _SectionTab(
              label: feedLabel,
              count: postCount,
              selected: selected == StoreProfileSection.feed,
              onTap: () => ref
                  .read(storeProfileSectionProvider.notifier)
                  .state = StoreProfileSection.feed,
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTab extends ConsumerWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface.withOpacity(0.55);

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 12),
          // The rule is as wide as the label above it, and the label's width
          // is whatever the translation needs. `IntrinsicWidth` is what lets
          // the Column stretch its children to that measured width — inside a
          // Row the cross axis is otherwise unbounded, and a rule asking for
          // infinite width there is a layout error, not a wide rule.
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      style: ref
                          .localizedStyle(AgoraTokens.title14)
                          .copyWith(color: color),
                    ),
                    if (count != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        localeInt(context, count!),
                        maxLines: 1,
                        style:
                            ref.localizedStyle(AgoraTokens.label125).copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 9),
                // The rule is drawn in both states so the label never shifts
                // by 3px on selection; the unselected one is transparent.
                Container(
                  height: AgoraTokens.tabUnderline,
                  decoration: BoxDecoration(
                    color: selected
                        ? AgoraTokens.accentOn(context)
                        : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AgoraTokens.tabUnderline),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
