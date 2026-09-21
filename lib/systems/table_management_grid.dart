// THE CAFÉ FLOOR — `/ManageTables`, the screen a counter tablet lives on.
//
// WHAT THIS FILE IS NOW. A shell, and nothing else: it chooses between three
// surfaces and owns none of them.
//
//   wall mode on          → `pos/wall_display.dart`        (#wall, Phase 2)
//   till mode on          → `cafe/cafe_till.dart`          (#till-b; a
//                           one-column phone composition below 900)
//   width ≥ 900           → `cafe/cafe_floor_tablet.dart`  (#floor-tablet)
//   width < 900           → `cafe/cafe_floor_phone.dart`   (#floor-phone)
//
// WHY THE TILL IS A MODE AND NOT A ROUTE. `wallDisplayModeProvider` set the
// precedent: the floor, the till and the wall are one counter screen in three
// postures, and the till's own rail switches between them. A route would also
// mean `router.dart`, which is the lead's file, for no behaviour a mode does
// not already give.
//
// THE TILL AT EVERY WIDTH (café pass 1, 2026-09-21). It used to be offered
// only at ≥ 900, so a phone could not take an order at the counter at all and
// "Seat guests" sent staff through the GUEST menu instead. The mode is now
// honoured at any width: the phone reaches it from its tab bar and from every
// "Seat guests" / "New tab" / "Another round", and the till draws its own
// phone column. The app-bar toggle below stays wide-only, because the phone
// has the tab bar.
//
// The compositions moved out on 2026-09-20 with café suite Phase 1. This file
// used to be 2,823 lines: the board, the tiles, the stats strip, the urgent
// banner, the table details sheet, the orders dialog with its own tab bar,
// order cards, history groups and an order details sheet. The spec
// (`docs/design/CAFE_SUITE_SPEC.txt` §5A, §5B) replaces all of it with two
// surfaces, and keeping them in one file would have made a 3,000-line screen
// nobody could change safely.
//
// WHAT WAS DELIBERATELY DROPPED WITH THE OLD DIALOG, AND WHY:
//   * the Active / History tab bar — the panel shows the open tab and an
//     "Earlier today" strip; a full per-table history was not in the spec and
//     had no reader on the floor
//   * the per-order status ladder (pending / preparing / ready) as a dialog.
//     The wall stopped writing statuses on 2026-09-20 (it is a display), and
//     from then until café pass 1 NOTHING wrote preparing or ready. Since
//     2026-09-21 the table detail and each of the till's open-tab cards carry
//     one next-step button (`CafeTabStatusStep`, `cafe/cafe_table_detail.dart`:
//     placed → preparing → ready), through `pos_set_order_status`. It stops at
//     ready: v1 has no served status on an order, and "Close · cash" is next
//   * "Split", which called a service method that returned null and did
//     nothing at all (pos map, known issue 14). The panel draws it DISABLED,
//     with the reason
//   * the order details sheet — the panel lists every line of every round
//
// WHAT SURVIVED, UNCHANGED IN BEHAVIOUR: the wall-display toggle, the route to
// `/CreateTables`, the notification panel, `clearTable` (now "Close · cash"),
// `assignWaiter`, `deleteTable`, and the table QR actions.
//
// THE PALETTE. Both floors are wrapped in `cafeTheme` (`Widgets/cafe_palette.dart`),
// so they draw the café's warm surfaces rather than the shopper app's navy —
// spec §3: "a barista should learn one set of colour meanings, not four."
// The wall display keeps its own fixed dark signage, as it always has.
//
// BACKEND — Supabase, throughout, whatever any older comment in this folder
// says.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/cafe_palette.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import 'cafe/cafe_floor_parts.dart';
import 'cafe/cafe_floor_phone.dart';
import 'cafe/cafe_floor_tablet.dart';
import 'cafe/cafe_till.dart';
import 'cafe/cafe_till_providers.dart';
import 'pos/notification_panel.dart';
import 'pos/wall_display.dart';
import 'providerstable_providers.dart';

/// Screen: the café floor. Returns the wall display instead when that mode is
/// on — the two are one screen in two modes, which is why they are one widget.
class ManageTablesV2 extends ConsumerWidget {
  const ManageTablesV2({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // PRESERVED: the mode switch, before anything else is read.
    final wallDisplay = ref.watch(wallDisplayModeProvider);
    if (wallDisplay) return const WallDisplayMode();

    return CafeSurface(
      child: Builder(
        builder: (context) {
          final palette = CafePalette.of(context);
          final l10n = AppLocalizations.of(context)!;

          return Scaffold(
            backgroundColor: palette.page,
            appBar: AppBar(
              backgroundColor: palette.card,
              surfaceTintColor: palette.card,
              elevation: 0,
              scrolledUnderElevation: 0,
              foregroundColor: palette.ink,
              iconTheme: IconThemeData(color: palette.ink),
              actionsIconTheme: IconThemeData(color: palette.inkSecondary),
              // The café's hairline instead of a shadow (spec §3.2: cards and
              // bars use hairlines, not shadows).
              shape: BorderDirectional(
                bottom: BorderSide(
                  color: palette.hairline(0.12),
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
              // Names the posture on screen, so a phone in till mode does not
              // say "Floor" over a till.
              title: Consumer(
                builder: (context, ref2, _) => Text(
                  ref2.watch(cafeTillModeProvider)
                      ? l10n.cafeTabTill
                      : l10n.cafeFloorTitle,
                  style: ref2
                      .localizedStyle(AgoraTokens.title20)
                      .copyWith(color: palette.ink),
                ),
              ),
              actions: <Widget>[
                // PRESERVED: the wall-display toggle, watched in its own
                // Consumer so flipping it does not rebuild the floor.
                Consumer(
                  builder: (context, ref2, _) {
                    final wall = ref2.watch(wallDisplayModeProvider);
                    return IconButton(
                      icon: Icon(wall ? Icons.tv : Icons.tv_off),
                      tooltip: wall ? l10n.posFloorWallOff : l10n.posFloorWallOn,
                      onPressed: () => ref2
                          .read(wallDisplayModeProvider.notifier)
                          .state = !wall,
                    );
                  },
                ),
                // The till (spec §5C, 1b). Offered only where it is drawn to
                // be used: a counter tablet, never a phone.
                if (AgoraTokens.isWeb(context))
                  Consumer(
                    builder: (context, ref2, _) {
                      final till = ref2.watch(cafeTillModeProvider);
                      return IconButton(
                        icon: Icon(
                          till
                              ? Icons.table_restaurant_outlined
                              : Icons.point_of_sale_outlined,
                        ),
                        tooltip:
                            till ? l10n.cafeFloorTitle : l10n.cafeTabTill,
                        onPressed: () => ref2
                            .read(cafeTillModeProvider.notifier)
                            .state = !till,
                      );
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: l10n.posFloorAddTable,
                  onPressed: () => context.push('/CreateTables'),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: l10n.refresh,
                  onPressed: () => cafeRefreshFloor(ref),
                ),
              ],
            ),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // PRESERVED: the real-time POS alert strip, first on the page.
                const NotificationPanel(),
                Expanded(
                  child: LayoutBuilder(
                    // The branch is on the incoming constraints, never
                    // `MediaQuery`, so a floor rendered inside a panel is
                    // measured by the panel — the same construction the
                    // merchant dashboard uses.
                    // The till and the floor are the same screen in two
                    // postures, at EVERY width (café pass 1): the till's rail
                    // or the phone's tab bar switches back. The watch sits in
                    // a Consumer so the width branch never subscribes.
                    builder: (context, constraints) => Consumer(
                      builder: (context, ref2, _) {
                        if (ref2.watch(cafeTillModeProvider)) {
                          return const CafeTill();
                        }
                        return constraints.maxWidth < AgoraTokens.webBreakpoint
                            ? const CafeFloorPhone()
                            : const CafeFloorTablet();
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
