import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/error_mapper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/delivery_fee.dart';
import '../../../providers/realtime_ranking_providers.dart';
import '../explore/category_theme.dart' show localizedCategoryTitle;
import '../explore/components/ranked_formatting.dart';
import '../explore/components/storefront.dart';
import 'near_me_store_list.dart' show nearMeHitTarget;

/// Near me without a location (spec 8f) — the primary state, because it is
/// what a first-time shopper sees: a permission card that says what turning
/// location on changes, and, meanwhile, the ranked list labelled as the
/// substitute it is.

/// True where a typed address can be turned into a point.
///
/// Not on web: the web Maps key is not yet allowed to use the Geocoding API
/// (every request answers REQUEST_DENIED), so a typed address can never be
/// located there — see "Enable the Geocoding API for the web Maps key" in
/// CLAUDE.md. `kIsWeb` is the right test: it is a platform capability, not a
/// layout width. Once the API is enabled this can simply return true.
bool get nearMeCanTypeAddress => !kIsWeb;

/// The shopper-facing words for a failed location request, or null.
String? nearMeLocationIssueText(
  AppLocalizations l10n,
  DeliveryLocationIssue? issue,
) {
  return switch (issue) {
    DeliveryLocationIssue.locationDenied => l10n.nearMeV2LocationDenied,
    DeliveryLocationIssue.locationServicesOff =>
      l10n.nearMeV2LocationServicesOff,
    DeliveryLocationIssue.locationFailed => l10n.nearMeV2LocationFailed,
    DeliveryLocationIssue.addressNotFound => l10n.checkoutAddressNotFound,
    DeliveryLocationIssue.lookupUnavailable =>
      l10n.checkoutAddressLookupUnavailable,
    DeliveryLocationIssue.lookupFailed => l10n.checkoutAddressLookupFailed,
    null => null,
  };
}

// Redesign `.nm-perm__head`: the heading face at semibold.
const TextStyle _headline = TextStyle(
  fontFamily: AgoraTokens.headingFamily,
  fontSize: 21,
  fontWeight: FontWeight.w600,
  height: 1.25,
);
const TextStyle _reasonTitle = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w600,
  height: 1.3,
);
const TextStyle _reasonLine = TextStyle(
  fontSize: 11.5,
  fontWeight: FontWeight.w400,
  height: 1.45,
);

/// Spec 8f's permission card, in the redesign's `.nm-perm`: margin 18 18 0
/// (the caller's), padding 20, radius 24, the card surface and a 1px
/// `outlineVariant` border, the mint-tint location mark, and the screen's
/// one filled plum button ("Use my location").
class NearMePermissionCard extends StatelessWidget {
  final VoidCallback onUseLocation;
  final bool isLocating;

  /// Null hides "Type an address instead" — where it cannot work, it is not
  /// shown at all rather than shown dead.
  final VoidCallback? onTypeAddress;

  /// Why the last request from this screen failed, already worded.
  final String? issue;

  const NearMePermissionCard({
    super.key,
    required this.onUseLocation,
    required this.isLocating,
    required this.onTypeAddress,
    required this.issue,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final accent = colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ExcludeSemantics(
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.my_location_rounded,
                  size: 26,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              l10n.nearMeV2PermissionHeadline,
              style: AgoraTokens.localized(context, _headline)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          const SizedBox(height: 16),
          _Reason(
            icon: Icons.straighten_rounded,
            title: l10n.nearMeV2ReasonDistanceTitle,
            line: l10n.nearMeV2ReasonDistanceBody,
          ),
          const SizedBox(height: 13),
          // Guardrail: this describes a recorded per-order fee
          // (20260912_add_order_delivery_fee.sql). It must not drift toward
          // dispatch, tracking or an ETA — order tracking is banned (M-16).
          _Reason(
            icon: Icons.local_shipping_rounded,
            title: l10n.nearMeV2ReasonFeeTitle,
            line: l10n.nearMeV2ReasonFeeBody,
          ),
          const SizedBox(height: 13),
          // The spec's "The board gets local" would be false: the Ranked
          // board is not location-scoped. What is true is that the one
          // location feeds checkout's fee and the board's distance line
          // (`ranked_board.dart` passes `storeDistanceKm` to its hero).
          _Reason(
            icon: Icons.leaderboard_rounded,
            title: l10n.nearMeV2ReasonSharedTitle,
            line: l10n.nearMeV2ReasonSharedBody,
          ),
          const SizedBox(height: 20),
          Material(
            color: colorScheme.primary,
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: isLocating ? null : onUseLocation,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      if (isLocating)
                        SizedBox(
                          width: 19,
                          height: 19,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      else
                        Icon(
                          Icons.my_location_rounded,
                          size: 19,
                          color: colorScheme.onPrimary,
                        ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l10n.nearMeV2UseMyLocation,
                          textAlign: TextAlign.center,
                          style: AgoraTokens.localized(
                            context,
                            const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                            ),
                          ).copyWith(color: colorScheme.onPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (onTypeAddress != null) ...<Widget>[
            const SizedBox(height: 4),
            InkWell(
              onTap: onTypeAddress,
              borderRadius: BorderRadius.circular(AgoraTokens.r12),
              child: ConstrainedBox(
                // Spec 42 tall; the tap floor is 44.
                constraints: const BoxConstraints(minHeight: nearMeHitTarget),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.edit_location_alt_rounded, size: 17, color: accent),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        l10n.nearMeV2TypeAddress,
                        textAlign: TextAlign.center,
                        style: AgoraTokens.localized(
                          context,
                          const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ).copyWith(color: accent),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (issue != null) ...<Widget>[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                issue!,
                textAlign: TextAlign.center,
                style: AgoraTokens.localized(context, _reasonLine)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Reason extends StatelessWidget {
  final IconData icon;
  final String title;
  final String line;

  const _Reason({required this.icon, required this.title, required this.line});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Redesign `.nm-reason__n`: the mark sits in a plum-tint disc.
          ExcludeSemantics(
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: colorScheme.primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: AgoraTokens.localized(context, _reasonTitle)
                      .copyWith(color: colorScheme.onSurface),
                ),
                const SizedBox(height: 2),
                Text(
                  line,
                  style: AgoraTokens.localized(context, _reasonLine)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How many ranked stores the fallback shows.
const int nearMeFallbackCount = 5;

/// "MEANWHILE — RANKED" · "no distance", then the board's top five.
///
/// The spec's eyebrow says "ranked in Cairo"; the ranking is not limited to
/// Cairo, so the place is dropped. Stores come from
/// `rankingStreamProvider('All')` (the spec names `storeRankIndexProvider`,
/// which carries rank and category but no score).
///
/// The number is the one Ranked prints, by Ranked's rule: the store's average
/// review rating, one decimal, or an em dash when it has no reviews
/// (`storefront.dart`, `rank_ladder.dart`). It used to be `rankingScore`, the
/// ordering formula, so the same store read 5.0 on Ranked and 3.5 here, and a
/// store with no reviews read "0.0" instead of "not rated".
/// A score only: no breakdown, no movement arrow, no tier chip.
///
/// Its own widget so the ranking stream is only listened to while this block
/// is on screen; once a location exists the block is absent, not collapsed.
class NearMeRankedFallback extends ConsumerWidget {
  const NearMeRankedFallback({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isArabic = AgoraTokens.isArabic(context);
    final rankingAsync = ref.watch(rankingStreamProvider('All'));
    final top = (rankingAsync.valueOrNull ?? const <RankedStoreWithMovement>[])
        .take(nearMeFallbackCount)
        .toList(growable: false);

    final eyebrow = AgoraTokens.localized(
      context,
      const TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
        height: 1,
        letterSpacing: 1.26, // .12em
      ),
    ).copyWith(color: colorScheme.onSurfaceVariant);

    Widget body;
    if (top.isNotEmpty) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < top.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 10),
            _FallbackRow(store: top[i], position: i + 1),
          ],
        ],
      );
    } else if (rankingAsync.isLoading) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      final error = rankingAsync.error;
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: error != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    ErrorMapper.mapFirebaseException(error),
                    textAlign: TextAlign.center,
                    style: AgoraTokens.localized(context, _reasonLine)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  TextButton(
                    onPressed: () =>
                        ref.invalidate(rankingStreamProvider('All')),
                    child: Text(l10n.retry),
                  ),
                ],
              )
            : Text(
                l10n.rankedBoardEmptyBody,
                textAlign: TextAlign.center,
                style: AgoraTokens.localized(context, _reasonLine)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  isArabic
                      ? l10n.nearMeV2FallbackEyebrow
                      : l10n.nearMeV2FallbackEyebrow.toUpperCase(),
                  style: eyebrow,
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Required: the sentence that keeps the fallback honest.
            Text(
              l10n.nearMeV2NoDistance,
              style: AgoraTokens.localized(
                context,
                const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
              ).copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 12),
        body,
      ],
    );
  }
}

class _FallbackRow extends StatelessWidget {
  final RankedStoreWithMovement store;
  final int position;

  const _FallbackRow({required this.store, required this.position});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final lead = position == 1;
    final category = primaryCategory(store);
    final meta = <String>[
      if (category.isNotEmpty)
        localizedCategoryTitle(AppLocalizations.of(context)!, category),
      if (storePlace(store).isNotEmpty) storePlace(store),
    ].join(' · ');
    final radius = BorderRadius.circular(AgoraTokens.r16);

    // Redesign `.ma-rankrow` as a flat card: the card surface, a 1px
    // `outlineVariant` border, the place in the numeral face (no tier fill).
    return Material(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: store.profileId.isEmpty
            ? null
            : () => openStorefront(context, store.profileId),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 13,
            vertical: 11,
          ),
          child: Row(
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 20),
                child: Text(
                  latinInt(position),
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                  style: AgoraTokens.numerals(
                    const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
                  ).copyWith(
                    color: lead
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                child: ColoredBox(
                  color: colorScheme.surfaceContainer,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: StorefrontFrontage(
                      imageUrl: store.photoUrl,
                      category: store.category,
                      iconSize: AgoraTokens.icon17,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      store.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        const TextStyle(
                          fontFamily: AgoraTokens.headingFamily,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ).copyWith(color: colorScheme.onSurface),
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 3),
                      Text(
                        meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            height: 1.35,
                          ),
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                store.reviewCount > 0 && store.averageRating > 0
                    ? latinScore(store.averageRating)
                    : '—',
                maxLines: 1,
                textDirection: TextDirection.ltr,
                style: AgoraTokens.numerals(
                  const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1,
                  ),
                ).copyWith(
                  color: store.reviewCount > 0 && store.averageRating > 0
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The address entry behind "Type an address instead", and the location
/// chooser behind the header's area on native.
///
/// It hands the text to `DeliveryFeeNotifier.setCustomerAddressBySearch`, the
/// same location store checkout reads, so a typed address prices delivery
/// and lights distances everywhere, not just here. That method owns the
/// geocoding (`address_geocoder.dart`), the stale-result guard and the
/// source flag; this sheet only collects the words and reports the outcome.
///
/// Note the store's rule: a failed lookup clears the previous coordinates,
/// because they belonged to different text.
Future<void> showNearMeAddressSheet(
  BuildContext context, {
  VoidCallback? onUseLocation,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _AddressSheet(onUseLocation: onUseLocation),
  );
}

class _AddressSheet extends ConsumerStatefulWidget {
  final VoidCallback? onUseLocation;

  const _AddressSheet({required this.onUseLocation});

  @override
  ConsumerState<_AddressSheet> createState() => _AddressSheetState();
}

class _AddressSheetState extends ConsumerState<_AddressSheet> {
  late final TextEditingController _controller;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final delivery = ref.read(deliveryFeeNotifierProvider);
    _controller = TextEditingController(
      text: delivery.locationSource == CustomerLocationSource.search
          ? (delivery.customerAddressInput ?? '')
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final delivery = ref.read(deliveryFeeNotifierProvider);
    setState(() => _submitted = true);
    await delivery.setCustomerAddressBySearch(
      text,
      languageCode: Localizations.localeOf(context).languageCode,
    );
    if (!mounted) return;
    // The same "located" test as the page (`near_me_page.dart`): both
    // coordinates set. `||` let a half-set location close the sheet.
    final located = delivery.customerLat != 0 && delivery.customerLng != 0;
    if (located && delivery.issue == null) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final issue =
        _submitted ? nearMeLocationIssueText(l10n, delivery.issue) : null;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        MediaQuery.viewInsetsOf(context).bottom + AgoraTokens.s18,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.nearMeV2AddressTitle,
              style: AgoraTokens.localized(context, AgoraTokens.title17)
                  .copyWith(color: colorScheme.onSurface),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submit(),
              cursorColor: colorScheme.primary,
              style: AgoraTokens.localized(context, AgoraTokens.body135)
                  .copyWith(color: colorScheme.onSurface),
              // Redesign `.ma-input`: the card surface, a control edge, plum
              // when focused.
              decoration: InputDecoration(
                hintText: l10n.nearMeV2AddressHint,
                filled: true,
                fillColor: colorScheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  borderSide: BorderSide(color: colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  borderSide: BorderSide(color: colorScheme.primary),
                ),
              ),
            ),
            if (issue != null) ...<Widget>[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  issue,
                  style: AgoraTokens.localized(context, _reasonLine)
                      .copyWith(color: colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 14),
            FilledButton(
              onPressed: delivery.isLoading ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                elevation: 0,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                ),
              ),
              child: delivery.isLoading
                  ? SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : Text(
                      l10n.nearMeV2AddressFind,
                      style: AgoraTokens.localized(context, AgoraTokens.title14),
                    ),
            ),
            if (widget.onUseLocation != null) ...<Widget>[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: delivery.isLoading
                    ? null
                    : () {
                        Navigator.of(context).pop();
                        widget.onUseLocation!();
                      },
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  minimumSize: const Size.fromHeight(nearMeHitTarget),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 17),
                label: Text(
                  l10n.nearMeV2UseMyLocation,
                  style: AgoraTokens.localized(context, AgoraTokens.label13),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
