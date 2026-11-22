// DIRECTION CONTRACT — Notification preferences (`/NotificationSettings`)
//
// NO SPEC SCREEN COVERS THIS. The 26-screen specification has no preferences
// screen, so this EXTENDS the system: it is the Settings page's band structure
// (`settings_page.dart`) with the notifications screen's masthead and its
// furniture (`MessagingIconButton`, `messagingBackIcon`), and every measurement
// comes from `AgoraTokens`.
//
// THESIS: this screen answers one question — what may interrupt me — and it
//   must never be mistaken for the other one, what am I looking at. The inbox's
//   filters are a view (`NotificationFilters`: in memory, reset every launch);
//   these switches are a standing instruction (`NotificationAlertPreferences`:
//   stored on the device, applied in
//   `NotificationCenterController._showLocalNotification`). The screen says so
//   in its first line, because a reader who turns something off here and then
//   sees it in the inbox would otherwise think the switch is broken.
//
// OWN-WORLD: themed throughout, never signage. `colorScheme` roles,
//   `hairlineOn(context)` for the rules, `primary` with `onPrimary` content on
//   the one filled thing on the page (a switch that is on) — the account's own
//   pages, 2g's rule.
//
// REDESIGN PASS, 2026-11-22 (the palette of `docs/design/redesign/`). Same
//   rows, same order. Each band is a flat white card (`surfaceContainerLow`,
//   1px `outlineVariant`, r16) under its title, with a rule between rows; the
//   rows inside are square, inset 16. The switch is plum when on, a control
//   edge (`outline`) when off; a clock is plum; the time sheet is a white card
//   whose picked row wears the plum tint.
//
// HONESTY — WHAT A SWITCH HERE ACTUALLY DOES
//   · It withholds the BANNER — the Android/iOS notification, or the browser
//     one. Nothing else. The row is still written by its sender, still arrives
//     over realtime, still appears in the inbox and still counts on the bell.
//     Dropping the row instead would lose something the reader cannot get back,
//     and this screen has no right to do that. The quiet-hours band says this
//     out loud in one line rather than hiding it in a help page.
//   · Quiet hours are CAIRO time, like the stores' opening hours and the till's
//     day, not the device zone: a reader who types 22:00 means 22:00 at home.
//     `cairoUtcOffset` (`opening_hours.dart`) is the app's only source for that
//     offset, and it answers only from 2023 on; when it cannot answer, the
//     banner is shown. Silence is the thing nobody asked for.
//   · A held banner is DROPPED, not queued for 07:00. The controller records a
//     row's announcement before it reaches the banner, so nothing rings later.
//     The inbox is where a reader catches up, which is what the line says.
//   · There is NO sound or vibration switch, and that is deliberate. The dead
//     model this replaces carried both, but on Android they belong to the
//     channel (`_channelForType`), which is registered once at first use and
//     changed afterwards from the OS's own settings, not from here. A switch
//     that gates nothing is the promise this app already decided not to make.
//   · Five switches, not one per `NotificationType`: the kinds are the ones a
//     person recognises ("orders at my store", "my orders"), and both halves of
//     `orderCancelled` divide along that line — see `notificationAlertKindOf`.
//     The owner-worded switches are shown to everybody, exactly as the inbox's
//     filter rows are: this app does not know from a screen whether the reader
//     also owns a store, and a control that appears the day someone opens one
//     is worse than one that was always there.
//   · The choice lives ON THIS DEVICE (one `SharedPreferences` key). It works
//     against the live database exactly as it is — no migration, no row, no RLS
//     — and it is available before the first notification of a session arrives.
//     It does not follow the reader to another device, and every account that
//     signs in on this device shares it. Stated in the team report as a cost,
//     not hidden.
//
// TIMES ARE WESTERN DIGITS, AND HAND-PICKED
//   `showTimePicker`'s dial prints Arabic-Indic digits under `ar`
//   (`MaterialLocalizations`), which this app spends effort avoiding for
//   prices, ranks and order dates. So a time is chosen from a sheet of
//   half-hour steps drawn by this file, labelled with `formatOpeningMinute` —
//   the same `22:00` the opening-hours form prints — and pinned
//   `TextDirection.ltr` so the colon cannot flip. Each picker excludes the
//   other endpoint, so "from" can never equal "to" (a window of zero length, or
//   of a whole day, depending on how you read it: the screen simply cannot
//   produce it).
//
// WIDTHS THIS WAS BUILT AGAINST
//   A preferences list is prose, so it never spreads. Below 900 it is clamped
//   to the 424 the mobile spec was drawn at, inset 18 a side; at 900 and up it
//   keeps `AgoraTokens.webReadingColumnMax` (720) centred, the arrangement
//   `settings_page.dart` uses.
//     320 → column 284. A switch row spends 52 on the switch and 14 on the gap,
//          leaving 218 for the label and its note, both allowed to wrap; the
//          note is the long side in Arabic and has no fixed-width neighbour.
//     424 → column 388, label column 322.
//     899 → still the mobile branch, still 424.
//     900 → 720 centred, side 90.  1024 → 720 / 152.  1440 → 720 / 360.
//   The time rows put the clock in a non-flexible box beside a flexible label,
//   which is the same 3:2 arrangement the inbox row uses, for the same reason.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/notification_model.dart';
import '../../Models/opening_hours.dart' show formatOpeningMinute;
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/notification_provider.dart';
import '../pages/chat_sections.dart' show MessagingIconButton, messagingBackIcon;

/// Screen: Notification preferences — `/NotificationSettings`, pushed from the
/// notifications page's header and from the account's Settings page.
class NotificationPreferencesPage extends ConsumerWidget {
  const NotificationPreferencesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        // Constraints, not MediaQuery: this route is pushed over either shell,
        // and the width it is actually given is what decides.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop =
                constraints.maxWidth >= AgoraTokens.webBreakpoint;
            final double column = isDesktop
                ? AgoraTokens.webReadingColumnMax
                : AgoraTokens.mobileFrame.width;

            return Center(
              // Still honours a narrower incoming constraint, so this is
              // min(column, viewport).
              child: SizedBox(
                width: column,
                child: _PreferencesBody(isDesktop: isDesktop),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PreferencesBody extends ConsumerWidget {
  final bool isDesktop;

  const _PreferencesBody({required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final NotificationAlertPreferences preferences =
        ref.watch(notificationAlertPreferencesProvider);

    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        isDesktop ? AgoraTokens.s26 : AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      children: <Widget>[
        const _Masthead(),
        const SizedBox(height: AgoraTokens.s18),
        _BandTitle(label: l10n.notificationAlertsTitle),
        _Band(
          children: <Widget>[
            _AlertRow(
              kind: NotificationAlertKind.orderUpdates,
              label: l10n.notificationAlertsMyOrders,
              note: l10n.notificationAlertsMyOrdersNote,
              value: preferences.orderUpdates,
            ),
            _AlertRow(
              kind: NotificationAlertKind.storeOrders,
              label: l10n.notificationAlertsStoreOrders,
              note: l10n.notificationAlertsStoreOrdersNote,
              value: preferences.storeOrders,
            ),
            _AlertRow(
              kind: NotificationAlertKind.messages,
              label: l10n.notificationAlertsMessages,
              note: l10n.notificationAlertsMessagesNote,
              value: preferences.messages,
            ),
            _AlertRow(
              kind: NotificationAlertKind.cafeEvents,
              label: l10n.notificationAlertsTables,
              note: l10n.notificationAlertsTablesNote,
              value: preferences.cafeEvents,
            ),
            _AlertRow(
              kind: NotificationAlertKind.other,
              label: l10n.notificationAlertsEverythingElse,
              note: l10n.notificationAlertsEverythingElseNote,
              value: preferences.other,
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s22),
        _BandTitle(label: l10n.notificationQuietHours),
        _Band(
          children: <Widget>[
            _QuietSwitchRow(preferences: preferences),
            if (preferences.quietHoursEnabled) ...<Widget>[
              _QuietTimeRow(
                endpoint: _QuietEndpoint.from,
                label: l10n.notificationQuietFrom,
                minute: preferences.quietFromMinute,
                excluded: preferences.quietToMinute,
              ),
              _QuietTimeRow(
                endpoint: _QuietEndpoint.to,
                label: l10n.notificationQuietTo,
                minute: preferences.quietToMinute,
                excluded: preferences.quietFromMinute,
              ),
            ],
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            top: AgoraTokens.s14,
            start: AgoraTokens.s10,
            end: AgoraTokens.s10,
          ),
          // The one line that keeps this screen honest: nothing here deletes a
          // notification.
          child: Text(
            l10n.notificationQuietHoursKeptNote,
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// The title, a way back out of a pushed route, and what this screen is for.
class _Masthead extends ConsumerWidget {
  const _Masthead();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              MessagingIconButton(
                icon: messagingBackIcon(context),
                tooltip: l10n.back,
                onTap: () => _goBack(context),
              ),
              const SizedBox(width: AgoraTokens.s14),
              Expanded(
                child: Text(
                  l10n.notificationSettings,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.displayMobile22)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.notificationAlertsIntro,
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  /// `pop` only when there is something to pop back to: this route is reachable
  /// by URL on web, where popping would leave a blank history entry. 2f's rule.
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }
}

class _BandTitle extends ConsumerWidget {
  final String label;

  const _BandTitle({required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AgoraTokens.s10,
        bottom: AgoraTokens.s10,
      ),
      child: Text(
        label,
        style: ref
            .localizedStyle(AgoraTokens.title15)
            .copyWith(color: theme.colorScheme.onSurface),
      ),
    );
  }
}

/// One band: a flat white card, a rule between its rows.
class _Band extends StatelessWidget {
  final List<Widget> children;

  const _Band({required this.children});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BorderRadius radius = BorderRadius.circular(AgoraTokens.r16);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: radius,
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (int index = 0; index < children.length; index++) ...<Widget>[
              if (index > 0) const _Rule(),
              children[index],
            ],
          ],
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: AgoraTokens.hairlineWidth,
      thickness: AgoraTokens.hairlineWidth,
      color: AgoraTokens.hairlineOn(context),
    );
  }
}

/// One kind of notification: what it is, in the reader's words, and whether it
/// may interrupt them.
class _AlertRow extends ConsumerWidget {
  final NotificationAlertKind kind;
  final String label;
  final String note;
  final bool value;

  const _AlertRow({
    required this.kind,
    required this.label,
    required this.note,
    required this.value,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _ToggleRow(
      label: label,
      note: note,
      value: value,
      onChanged: (next) => ref
          .read(notificationAlertPreferencesProvider.notifier)
          .setKind(kind, next),
    );
  }
}

/// The quiet-hours master switch. Its note names the time zone, because "22:00"
/// on a phone set to another one would otherwise be a silent lie.
class _QuietSwitchRow extends ConsumerWidget {
  final NotificationAlertPreferences preferences;

  const _QuietSwitchRow({required this.preferences});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return _ToggleRow(
      label: l10n.notificationQuietHours,
      note: l10n.notificationQuietHoursNote,
      value: preferences.quietHoursEnabled,
      onChanged: (next) => ref
          .read(notificationAlertPreferencesProvider.notifier)
          .setQuietHoursEnabled(next),
    );
  }
}

/// A label, an optional second line, and a switch. One widget for both bands so
/// the two cannot drift apart.
class _ToggleRow extends ConsumerWidget {
  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.label,
    required this.note,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final String? note = this.note;

    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // The whole row is the target: the switch alone is under
          // `minTarget` once its own padding is discounted.
          onTap: () => onChanged(!value),
          hoverColor: AgoraTokens.controlSurfaceOn(context),
          child: Container(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s16,
              vertical: AgoraTokens.s10,
            ),
            child: Row(
              children: <Widget>[
                // The only flexible child, so a long Arabic note wraps instead
                // of pushing the switch off the row.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        label,
                        style: ref
                            .localizedStyle(AgoraTokens.body135)
                            .copyWith(color: theme.colorScheme.onSurface),
                      ),
                      if (note != null && note.trim().isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          note,
                          style: ref
                              .localizedStyle(AgoraTokens.label125)
                              .copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.s14),
                _AgoraSwitch(value: value, onChanged: onChanged),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The app's switch: plum when on (`primary`, an `onPrimary` thumb), a control
/// edge when off (`outline`), in both themes.
///
/// Its own semantics are left in place and merged with the label above it by
/// `MergeSemantics`, so a screen reader hears one toggled control with a name.
class _AgoraSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _AgoraSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Switch(
      value: value,
      onChanged: onChanged,
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? theme.colorScheme.primary
            : AgoraTokens.controlSurfaceOn(context),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? theme.colorScheme.primary
            : theme.colorScheme.outline,
      ),
    );
  }
}

/// Which end of the quiet window a [_QuietTimeRow] sets.
enum _QuietEndpoint { from, to }

/// "From 22:00" — the label, the clock, and a sheet of half-hour steps.
///
/// The row writes the picked minute itself, through its own `ref` and only
/// while its own context is still mounted. A callback closing over the parent's
/// `ref` would have to survive an `await` on a sheet that can outlive the build
/// that made it, and there is nothing to gain by asking whether that is safe.
class _QuietTimeRow extends ConsumerWidget {
  final _QuietEndpoint endpoint;
  final String label;
  final int minute;
  final int excluded;

  const _QuietTimeRow({
    required this.endpoint,
    required this.label,
    required this.minute,
    required this.excluded,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    return Semantics(
      button: true,
      label: '$label ${formatOpeningMinute(minute)}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _pick(context, ref),
          hoverColor: AgoraTokens.controlSurfaceOn(context),
          child: ExcludeSemantics(
            child: Container(
              constraints:
                  const BoxConstraints(minHeight: AgoraTokens.minTarget),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s16,
                vertical: AgoraTokens.s10,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.body135)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: AgoraTokens.s14),
                  _ClockText(
                    minute: minute,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AgoraTokens.icon20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final int? picked = await showModalBottomSheet<int>(
      context: context,
      // A sheet is a card: white on the paper page.
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AgoraTokens.sheetTopRadius),
        ),
      ),
      builder: (_) => _QuietTimeSheet(
        title: label,
        selected: minute,
        excluded: excluded,
      ),
    );

    // The sheet was open while this happened: the row may be gone.
    if (!context.mounted || picked == null || picked == minute) {
      return;
    }

    final NotificationAlertPreferencesNotifier notifier =
        ref.read(notificationAlertPreferencesProvider.notifier);
    switch (endpoint) {
      case _QuietEndpoint.from:
        notifier.setQuietFromMinute(picked);
        break;
      case _QuietEndpoint.to:
        notifier.setQuietToMinute(picked);
        break;
    }
  }
}

/// A clock, Western digits, pinned LTR so the colon cannot flip under RTL.
class _ClockText extends ConsumerWidget {
  final int minute;
  final Color color;

  const _ClockText({required this.minute, required this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(
        formatOpeningMinute(minute),
        maxLines: 1,
        style: AgoraTokens.numerals(
          ref.localizedStyle(AgoraTokens.body135),
        ).copyWith(color: color),
      ),
    );
  }
}

/// Half-hour steps through one Cairo day.
///
/// Half an hour is the grain a quiet window is actually set at, and 48 rows is
/// a sheet a thumb can reach the end of. The other endpoint is missing from the
/// list rather than shown disabled: a row that cannot be chosen is furniture.
class _QuietTimeSheet extends ConsumerWidget {
  final String title;
  final int selected;
  final int excluded;

  const _QuietTimeSheet({
    required this.title,
    required this.selected,
    required this.excluded,
  });

  static const int _step = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final List<int> minutes = <int>[
      for (int minute = 0;
          minute < NotificationAlertPreferences.minutesPerDay;
          minute += _step)
        if (minute != excluded) minute,
    ];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        // Bounded before it is filled.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.mobilePageInset,
                AgoraTokens.s18,
                AgoraTokens.mobilePageInset,
                AgoraTokens.s10,
              ),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
            ),
            Flexible(
              child: ListView.builder(
                padding: const EdgeInsetsDirectional.only(
                  bottom: AgoraTokens.s18,
                ),
                itemCount: minutes.length,
                itemBuilder: (context, index) {
                  final int minute = minutes[index];
                  final bool isSelected = minute == selected;

                  return Semantics(
                    selected: isSelected,
                    button: true,
                    label: formatOpeningMinute(minute),
                    child: Material(
                      // The picked time wears the plum tint, the prototype's
                      // selected-row fill.
                      color: isSelected
                          ? theme.colorScheme.primaryContainer
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () => Navigator.of(context).pop(minute),
                        child: ExcludeSemantics(
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: AgoraTokens.minTarget,
                            ),
                            padding: const EdgeInsetsDirectional.symmetric(
                              horizontal: AgoraTokens.mobilePageInset,
                              vertical: AgoraTokens.s10,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: _ClockText(
                                    minute: minute,
                                    color: isSelected
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_rounded,
                                    size: AgoraTokens.icon18,
                                    color: theme.colorScheme.primary,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
