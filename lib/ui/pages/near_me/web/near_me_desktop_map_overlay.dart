import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/components/ranked_formatting.dart';
import '../../explore/components/storefront.dart';
import '../near_me_data.dart';
import '../near_me_store_list.dart';
import 'near_me_desktop_data.dart';

/// What floats over the map on screen 4e: the control stack and the card for
/// the selected store.

/// "Map controls 40 r11, stacked gap 8".
///
/// Zoom is only offered while there is a map to zoom — with no store on it the
/// map area is 1e's absent-map message and a zoom button would do nothing.
/// The location control stays either way: it is what turns distances on, and
/// it works whether or not a single pin can be drawn.
class NearMeMapControls extends StatelessWidget {
  final bool hasMap;
  final bool isLocating;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onUseCurrentLocation;

  const NearMeMapControls({
    super.key,
    required this.hasMap,
    required this.isLocating,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onUseCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (hasMap) ...<Widget>[
          _MapControl(
            tooltip: l10n.nearMeZoomIn,
            onPressed: onZoomIn,
            child: const Icon(Icons.add_rounded),
          ),
          const SizedBox(height: AgoraTokens.mapControlGap),
          _MapControl(
            tooltip: l10n.nearMeZoomOut,
            onPressed: onZoomOut,
            child: const Icon(Icons.remove_rounded),
          ),
          const SizedBox(height: AgoraTokens.mapControlGap),
        ],
        _MapControl(
          tooltip: l10n.useCurrentLocation,
          onPressed: isLocating ? null : onUseCurrentLocation,
          accent: true,
          child: isLocating
              ? SizedBox(
                  width: AgoraTokens.icon17,
                  height: AgoraTokens.icon17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AgoraTokens.accentOn(context),
                  ),
                )
              : const Icon(Icons.my_location_rounded),
        ),
      ],
    );
  }
}

class _MapControl extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;
  final bool accent;

  const _MapControl({
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AgoraTokens.r11);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surface.withOpacity(0.96),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: AgoraTokens.mapControlSize,
            height: AgoraTokens.mapControlSize,
            child: Center(
              child: IconTheme.merge(
                data: IconThemeData(
                  size: AgoraTokens.icon19,
                  color: accent
                      ? AgoraTokens.accentOn(context)
                      : colorScheme.onSurface,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Floating card 330 w pad 16 r18 · buttons 38 h r10".
///
/// The spec's "Coffee · 350 m · 4.6 score" is rendered from the same fields
/// the rail shows, so card and row cannot disagree: the meta line is 1e's own
/// ([nearMeMetaLine] — distance only with a location signal, the owner's
/// hours verbatim), and the score is the store's rating over its review count
/// rather than a bare "score" whose reviews the shopper cannot see.
///
/// "Directions" is a Google Maps link to the store's recorded coordinates and
/// is omitted when it has none; "Open store" is the storefront route every
/// other store surface uses.
class NearMeFloatingCard extends StatelessWidget {
  final NearMeStore store;
  final bool isLeader;
  final double width;
  final VoidCallback onClose;

  const NearMeFloatingCard({
    super.key,
    required this.store,
    required this.isLeader,
    required this.width,
    required this.onClose,
  });

  Future<void> _openDirections(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      // A link that will not open leaves the card exactly as it was; there is
      // nothing on this screen that depends on it having opened.
      if (kDebugMode) debugPrint('near_me: directions link failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final meta = nearMeMetaLine(context, l10n, store);
    final directions = nearMeDirectionsUri(store);
    final atFullStrength = ratingIsAtFullStrength(store.reviewCount);

    final reviewLine = store.reviewCount == 0
        ? l10n.noReviewsYet
        : atFullStrength
            ? l10n.rankedReviewCount(
                store.reviewCount,
                localeInt(context, store.reviewCount),
              )
            : '${l10n.rankedReviewCount(store.reviewCount, localeInt(context, store.reviewCount))} · ${l10n.rankedBuildingTrust}';

    return Container(
      width: width,
      padding: const EdgeInsets.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Text(
                  store.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.title17)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              if (store.rank != null) ...<Widget>[
                const SizedBox(width: 6),
                NearMeRankBadge(rank: store.rank!, isLeader: isLeader),
              ],
              const SizedBox(width: 4),
              IconButton(
                onPressed: onClose,
                tooltip: l10n.close,
                visualDensity: VisualDensity.compact,
                iconSize: AgoraTokens.icon17,
                color: colorScheme.onSurfaceVariant,
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          if (meta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              meta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.label115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AgoraTokens.s10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Text(
                store.hasRating ? latinScore(store.averageRating) : '—',
                maxLines: 1,
                style: AgoraTokens.numerals(AgoraTokens.numeral19).copyWith(
                  color: store.hasRating
                      ? AgoraTokens.accentOn(context)
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reviewLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label115)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s14),
          Row(
            children: <Widget>[
              Expanded(
                child: _CardButton(
                  label: l10n.nearMeOpenStore,
                  filled: true,
                  onPressed: store.profileId.isEmpty
                      ? null
                      : () => openStorefront(context, store.profileId),
                ),
              ),
              if (directions != null) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                Expanded(
                  child: _CardButton(
                    label: l10n.nearMeDirections,
                    filled: false,
                    onPressed: () => _openDirections(directions),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// "buttons 38 h r10". A minimum height, so a raised text scale grows the
/// button instead of clipping its label; labels ellipsise rather than push
/// the pair past the card.
class _CardButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback? onPressed;

  const _CardButton({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AgoraTokens.r10);
    final enabled = onPressed != null;

    return Material(
      // Content on the filled accent is navy, never white (2.22:1).
      color: filled
          ? AgoraTokens.accent.withOpacity(enabled ? 1 : 0.4)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: filled
            ? BorderSide.none
            : BorderSide(
                color: AgoraTokens.hairlineOn(context),
                width: AgoraTokens.hairlineWidth,
              ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AgoraTokens.localized(context, AgoraTokens.label13)
                    .copyWith(
                  color: filled ? AgoraTokens.onAccent : colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
