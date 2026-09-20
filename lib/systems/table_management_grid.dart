// THE CAFÉ FLOOR — `/ManageTables`, the screen a counter tablet lives on.
//
// WHAT THIS FILE IS NOW. A shell, and nothing else: it chooses between three
// surfaces and owns none of them.
//
//   wall mode on          → `pos/wall_display.dart`   (unchanged, Phase 2)
//   width ≥ 900           → `cafe/cafe_floor_tablet.dart`  (#floor-tablet)
//   width < 900           → `cafe/cafe_floor_phone.dart`   (#floor-phone)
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
//   * the per-order status ladder (pending / preparing / ready) — the café
//     ladder in the spec is round-level: sent → served, and the tab closes at
//     the counter. The wall display still writes preparing / ready, so the
//     capability did not leave the suite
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
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              iconTheme: IconThemeData(color: palette.ink),
              title: Text(
                l10n.cafeFloorTitle,
                style: ref
                    .localizedStyle(AgoraTokens.title20)
                    .copyWith(color: palette.ink),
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
                    builder: (context, constraints) =>
                        constraints.maxWidth >= AgoraTokens.webBreakpoint
                            ? const CafeFloorTablet()
                            : const CafeFloorPhone(),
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
