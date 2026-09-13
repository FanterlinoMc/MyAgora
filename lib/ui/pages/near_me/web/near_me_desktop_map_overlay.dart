import 'package:flutter/material.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/components/storefront.dart';
import '../near_me_data.dart';
import '../near_me_store_list.dart';

/// What floats over the map on screen 4e: the control stack and the card for
/// the selected store.

/// "Map controls 40 r11, stacked gap 8".
///
/// Zoom is only offered while there is a map to zoom. The location control
/// stays either way: it is what turns distances on.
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
          tooltip: l10n.nearMeV2UseMyLocation,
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
        color: AgoraTokens.controlSurfaceOn(context),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: AgoraTokens.ruleOn(context, 0.18)),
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
/// Distance-first, like the rail: the store's name, "{category} · {address}",
/// the owner's hours as written, its distance when there is a location signal,
/// then "Open store" and "Directions" (the latter only with coordinates). No
/// rank plate and no score — the ranking lives on the Ranked tab.
class NearMeFloatingCard extends StatelessWidget {
  final NearMeStore store;
  final double width;
  final VoidCallback onClose;

  const NearMeFloatingCard({
    super.key,
    required this.store,
    required this.width,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final meta = nearMeRowMeta(l10n, store);
    final directions = nearMeDirectionsUri(store);
    final distance = store.distanceKm;
    const metaStyle =
        TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4);

    return Container(
      width: width,
      padding: const EdgeInsets.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: AgoraTokens.raisedSurfaceOn(context),
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(color: AgoraTokens.ruleOn(context, 0.16)),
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
              if (distance != null) ...<Widget>[
                const SizedBox(width: 8),
                NearMeDistance(km: distance),
              ],
              const SizedBox(width: 4),
              IconButton(
                onPressed: onClose,
                tooltip: l10n.close,
                visualDensity: VisualDensity.compact,
                iconSize: AgoraTokens.icon17,
                color: AgoraTokens.metaInkOn(context),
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
              style: AgoraTokens.localized(context, metaStyle)
                  .copyWith(color: AgoraTokens.metaInkOn(context)),
            ),
          ],
          const SizedBox(height: 2),
          Text(
            nearMeHoursLine(l10n, store),
            style: AgoraTokens.localized(context, metaStyle)
                .copyWith(color: AgoraTokens.metaInkOn(context)),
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
                    onPressed: () => openNearMeDirections(directions),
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

/// "buttons 38 h r10", with a 44 minimum so the tap floor holds; a raised
/// text scale grows the button instead of clipping its label.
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
            : BorderSide(color: AgoraTokens.ruleOn(context, 0.26)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: nearMeHitTarget),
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
                  color: filled
                      ? AgoraTokens.onAccent
                      : AgoraTokens.accentOn(context),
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
