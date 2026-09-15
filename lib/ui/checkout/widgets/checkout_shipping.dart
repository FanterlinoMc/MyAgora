// Steps 1 and 2 of screen 2e — who the order is for, and where it goes.
//
// THE FEE IS SHOWN WHERE THE ADDRESS IS ENTERED. That is the spec's thesis for
// this screen ("rather than discovered at the end"), and it only works if the
// figure beside the field is real. It is drawn from `deliveryFeeProvider` —
// the fee this app already charges, 5 EGP per straight-line kilometre — and
// only once both ends of that line are genuinely known. Until then the row
// says what is missing instead of showing a zero; see the (0,0) note at the
// top of `checkout_data.dart`.
//
// What was here before: a second copy of the personal-details form, a "View on
// Map" dialog, and a delivery card that printed `formattedDeliveryFee`
// unconditionally — which is "0.00 EGP" whenever either end is unlocated. The
// file was also dead code: nothing imported it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/delivery_fee.dart';
import '../checkout_data.dart';
import 'checkout_metrics.dart';
import 'checkout_step.dart';
import 'money_text.dart';

/// Gap between two fields inside a step, and around the fee rule.
const double _fieldGap = AgoraTokens.s10;
const double _feeRuleGap = 12;

/// The settled contact, once it is a summary rather than two fields: the
/// field's name, then its value.
///
/// 84 leaves 160 of a 320 phone's 254-wide step for the value ("010 0000 0000"
/// is about 90 at body 13.5) and 280 of the desktop step's 374. The label is
/// allowed two lines rather than a fixed one, so "رقم الهاتف" at a raised text
/// setting wraps instead of losing its last glyph.
const double _summaryLabelWidth = 84;
const double _summaryRowGap = 6;

/// How many lines of the street field are shown before it scrolls inside its
/// own box.
///
/// The address is two fields now, the spec's "Street and building" and
/// "Area", on 2e and 4c alike. The street half ("12 Tahrir St, building 5,
/// floor 3") still runs past one line of a 254-wide field on a 320 phone, so
/// it opens at the spec's one line and grows to three, where the shopper can
/// read back all of it. The area is one line.
const int _streetMinLines = 1;
const int _streetMaxLines = 3;

/// The server's limits on the two halves of the address
/// (`orders_delivery_street_length` / `orders_delivery_area_length` and the
/// checkout RPCs' `delivery_address_too_long`,
/// 20260916_checkout_server_fee_and_address.sql). Enforced by the fields, so
/// that code cannot come back from this screen.
const int checkoutStreetMaxLength = 200;
const int checkoutAreaMaxLength = 100;

/// Spec 2e: "Address field 44 h r11"; spec 4c: "Fields 46 h r11".
///
/// The height is a minimum rather than a fixed height — at a large text scale
/// a 44 that is enforced clips the text it exists to hold — and it comes from
/// [CheckoutMetrics.of]: 44 on the mobile composition, 46 on the desktop one.
/// The radius is the same 11 in both.
const double _fieldRadius = AgoraTokens.r11;
const double _fieldPadHorizontal = 12;
const double _fieldPadVertical = 12;

/// Step 1 — who to hand the order to.
///
/// The name and phone are the account's own, read from and written back to
/// `users`. They are not checkout-only fields: nothing in the orders schema
/// carries a contact, so a phone number typed here and kept only in memory
/// would be a control that collects and discards. Writing to the profile is
/// what makes it reach the store, which can already resolve an order's user.
class CheckoutContactStep extends ConsumerWidget {
  const CheckoutContactStep({
    super.key,
    required this.number,
    required this.nameController,
    required this.phoneController,
    required this.isEditing,
    required this.onToggleEdit,
    required this.errorText,
  });

  final int number;
  final TextEditingController nameController;
  final TextEditingController phoneController;

  /// True while the two fields are shown. Forced true by the page whenever
  /// either value is missing — there is nothing to summarise then.
  final bool isEditing;

  final VoidCallback onToggleEdit;

  /// Why the step is not satisfied, in the app's existing wording.
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final isComplete = name.isNotEmpty && phone.isNotEmpty;

    return CheckoutStep(
      number: number,
      title: l10n.checkoutStepContact,
      isComplete: isComplete,
      action: isComplete && !isEditing
          ? _StepTextAction(label: l10n.edit, onPressed: onToggleEdit)
          : null,
      child: isEditing || !isComplete
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CheckoutTextField(
                  controller: nameController,
                  label: l10n.name,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: _fieldGap),
                CheckoutTextField(
                  controller: phoneController,
                  label: l10n.phoneNumber,
                  keyboardType: TextInputType.phone,
                  // The digits of a phone number read left to right in both
                  // languages, the way they are printed on a shopfront.
                  textDirection: TextDirection.ltr,
                ),
                if (errorText != null) ...<Widget>[
                  const SizedBox(height: 6),
                  _StepNote(text: errorText!, color: colorScheme.error),
                ],
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _StepValueRow(label: l10n.name, value: name),
                const SizedBox(height: _summaryRowGap),
                _StepValueRow(label: l10n.phoneNumber, value: phone),
              ],
            ),
    );
  }
}

/// Step 2 — where it goes, and what that costs.
///
/// Rendered only when something in the order actually needs delivering. An
/// in-store-pickup order asked for an address would be asking for a fact it
/// has no use for.
///
/// Two fields, street and area, both required for a delivery. The page joins
/// them as `street, area` for the geocoder and for `p_delivery_address`, and
/// sends each half on its own as well; [onChanged] fires for an edit to either.
class CheckoutAddressStep extends ConsumerWidget {
  const CheckoutAddressStep({
    super.key,
    required this.number,
    required this.streetController,
    required this.areaController,
    required this.onChanged,
    required this.onUseMyLocation,
    required this.isLocating,
    required this.errorText,
  });

  final int number;
  final TextEditingController streetController;
  final TextEditingController areaController;
  final VoidCallback onChanged;
  final VoidCallback onUseMyLocation;
  final bool isLocating;

  /// Why the step is not satisfied; one slot for both fields, worded for the
  /// one that is missing.
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final money = ref.watch(checkoutMoneyProvider);
    final storeLocated = ref.watch(checkoutStoreLatLngProvider) != null;
    final storeLocating = ref.watch(checkoutStoreLocatingProvider);
    final delivery = ref.watch(deliveryFeeProvider);
    final fromDevice = delivery.locationSource == CustomerLocationSource.device;
    final street = streetController.text.trim();
    final area = areaController.text.trim();

    return CheckoutStep(
      number: number,
      title: l10n.deliveryAddress,
      isComplete: street.isNotEmpty && area.isNotEmpty,
      action: _StepTextAction(
        label: l10n.useCurrentLocation,
        icon: Icons.my_location_rounded,
        // Disabled while a fix is in flight rather than merely spinning: two
        // overlapping location requests is what `_isUpdatingLocation` in
        // `delivery_fee.dart` exists to refuse, and a control that looks live
        // and is ignored is worse than one that looks busy.
        onPressed: isLocating ? null : onUseMyLocation,
        isBusy: isLocating,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CheckoutTextField(
            controller: streetController,
            // "Street, building, floor": the spec's "Street and building",
            // in copy both languages already have.
            label: l10n.checkoutAddressHint,
            onChanged: (_) => onChanged(),
            // Not multiline: the action key moves on to the area rather than
            // writing a line break into the address a courier reads.
            keyboardType: TextInputType.streetAddress,
            textInputAction: TextInputAction.next,
            minLines: _streetMinLines,
            maxLines: _streetMaxLines,
            maxLength: checkoutStreetMaxLength,
          ),
          const SizedBox(height: _fieldGap),
          CheckoutTextField(
            controller: areaController,
            label: l10n.checkoutAreaLabel,
            onChanged: (_) => onChanged(),
            keyboardType: TextInputType.streetAddress,
            maxLength: checkoutAreaMaxLength,
          ),
          if (errorText != null) ...<Widget>[
            const SizedBox(height: 6),
            _StepNote(text: errorText!, color: colorScheme.error),
          ] else if (fromDevice && street.isEmpty) ...<Widget>[
            // Located, but no readable address came back for the spot — on
            // the web build that is every time, until the Geocoding API is
            // enabled. The fee is real; the courier still needs a street.
            const SizedBox(height: 6),
            _StepNote(
              text: l10n.checkoutLocationFoundTypeStreet,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
          const SizedBox(height: _feeRuleGap),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineOn(context),
          ),
          const SizedBox(height: _feeRuleGap),
          if (money.deliveryFee != null)
            _FeePricedRow(
              fee: money.deliveryFee!,
              distanceKm: money.distanceKm,
              fromDevice: fromDevice,
            )
          else
            _StepNote(
              text: _unpricedReason(
                l10n,
                delivery,
                storeLocated: storeLocated,
                storeLocating: storeLocating,
              ),
              color: colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );
  }

  /// Why there is no fee yet, most fundamental cause first.
  ///
  /// Each is a different truth calling for a different action. An unlocated
  /// store comes first because nothing the shopper does can fix it. A failed
  /// lookup has to be said as such: before, the row went on saying "add your
  /// address" to a shopper who had just added it, because the only failure it
  /// could express was an empty field. A store whose row is still being read
  /// (Buy now) is not yet known to be unlocated, so it only says "not priced
  /// yet".
  static String _unpricedReason(
    AppLocalizations l10n,
    DeliveryFeeNotifier delivery, {
    required bool storeLocated,
    required bool storeLocating,
  }) {
    if (!storeLocated) {
      return storeLocating
          ? l10n.checkoutFeePending
          : l10n.checkoutFeeNoStoreLocation;
    }
    if (delivery.isLoading) return l10n.checkoutFeeLocating;
    return switch (delivery.issue) {
      DeliveryLocationIssue.addressNotFound => l10n.checkoutAddressNotFound,
      DeliveryLocationIssue.lookupUnavailable =>
        l10n.checkoutAddressLookupUnavailable,
      DeliveryLocationIssue.lookupFailed => l10n.checkoutAddressLookupFailed,
      // Location failures are shown under the field, where the button that
      // caused them is; repeating them here would say it twice.
      _ => l10n.checkoutFeeNeedsAddress,
    };
  }
}

/// "Delivery fee, by distance — 35 EGP", with the distance it came from.
class _FeePricedRow extends ConsumerWidget {
  const _FeePricedRow({
    required this.fee,
    required this.distanceKm,
    required this.fromDevice,
  });

  final double fee;
  final double? distanceKm;

  /// True when the distance was measured from the device's location rather
  /// than a typed address, which the footnote then says.
  final bool fromDevice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            // The label gives way first; the figure never truncates.
            Expanded(
              child: Text(
                l10n.checkoutFeeByDistance,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            MoneyText(
              amount: fee,
              numeralStyle: AgoraTokens.title15,
              currencyStyle: AgoraTokens.label115.copyWith(fontSize: 10),
            ),
          ],
        ),
        if (distanceKm != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            // Straight line, and it says so: this is a Haversine distance, not
            // a routed one, and a shopper comparing it to a map app should be
            // told which they are looking at.
            fromDevice
                ? l10n.checkoutFeeFromCurrentLocation(
                    localeDistance(context, distanceKm!),
                  )
                : l10n.checkoutFeeStraightLine(
                    localeDistance(context, distanceKm!),
                  ),
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// Spec 2e: "Address field 44 h r11". Shared by both steps so the three fields
/// on this screen are one control rendered three times.
///
/// The name is a floating label, not a placeholder. It used to be a
/// placeholder (`hintText`), which vanishes the moment the field holds text —
/// and name and phone arrive pre-filled from the profile, so the shopper saw
/// two bare values with nothing saying which was which. The screen this
/// replaced used labels; this restores them.
class CheckoutTextField extends ConsumerWidget {
  const CheckoutTextField({
    super.key,
    required this.controller,
    required this.label,
    this.onChanged,
    this.keyboardType,
    this.textInputAction,
    this.textDirection,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
  });

  final TextEditingController controller;
  final String label;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;

  /// The height the box opens at, when it may grow past one line.
  final int? minLines;

  final int maxLines;

  /// The most characters the field accepts, or null for no limit. Enforced
  /// without a visible counter: the limits are far above a real address, and
  /// a "0/200" under every field would be noise on a 44-high form.
  final int? maxLength;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: AgoraTokens.hairlineOn(context)),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      // Null builds no counter at all, and reserves no row for one
      // (`counterText: ''` would still reserve the row).
      buildCounter: (
        BuildContext context, {
        required int currentLength,
        required bool isFocused,
        required int? maxLength,
      }) =>
          null,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: colorScheme.onSurface),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: colorScheme.onSurfaceVariant),
        // Lifted onto the border once the field holds text or focus. The
        // accent only while focused, the same signal the focus ring gives.
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => ref.localizedStyle(AgoraTokens.label12).copyWith(
                color: states.contains(WidgetState.focused)
                    ? AgoraTokens.accentOn(context)
                    : colorScheme.onSurfaceVariant,
              ),
        ),
        isDense: true,
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.4),
        constraints: BoxConstraints(
          minHeight: CheckoutMetrics.of(context).fieldMinHeight,
        ),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: _fieldPadHorizontal,
          vertical: _fieldPadVertical,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: BorderSide(
            color: AgoraTokens.accentOn(context),
            width: AgoraTokens.focusRingWidth,
          ),
        ),
      ),
    );
  }
}

/// The compact action that sits opposite a step's title.
class _StepTextAction extends ConsumerWidget {
  const _StepTextAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isBusy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isBusy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tint = onPressed == null
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : AgoraTokens.accentOn(context);

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
          child: ConstrainedBox(
            // The spec's minimum target. This is a secondary action on a page
            // whose primary action is the 50h Place order button.
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 6,
                vertical: 6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (isBusy)
                    SizedBox(
                      width: AgoraTokens.icon15,
                      height: AgoraTokens.icon15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tint,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, size: AgoraTokens.icon15, color: tint),
                  if (isBusy || icon != null) const SizedBox(width: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label12)
                        .copyWith(color: tint),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One settled value inside a step: the name of the field, then what is in it.
///
/// The spec draws the collapsed contact step as a single line, "Name · 010
/// 0000 0000". On a phone that line is the ONLY sight the shopper gets of what
/// will be sent with the order — the fields are gone until they tap Edit — and
/// an unlabelled "·" between two strings does not say which half is which when
/// a phone arrives with a country code or a name is an initial. Naming both
/// costs one line of type and turns a summary into something checkable, which
/// is the whole point of showing it at all.
///
/// THIS CHANGES 4c TOO, deliberately. The steps in this file are built once by
/// `_CheckOutState._steps` and handed to both compositions, so the desktop
/// checkout's collapsed contact step gets the same two named rows. That is an
/// improvement at its 374–700 of step width and not merely a tolerated side
/// effect: the desktop summary beside it already names every figure it prints,
/// and the contact was the one block on that page stating two facts with a
/// separator between them.
class _StepValueRow extends ConsumerWidget {
  const _StepValueRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: _summaryLabelWidth,
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        Expanded(
          child: Text(
            // The value at full strength, the label muted: the thing being
            // checked is the value. A phone number is digits and spaces, which
            // Unicode lays out left to right inside an Arabic paragraph on its
            // own — no direction override is needed here, unlike in the field,
            // where the caret's direction is what is being pinned.
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
      ],
    );
  }
}

/// A sentence under a field — why the step is not done, or what the fee is
/// waiting for.
class _StepNote extends ConsumerWidget {
  const _StepNote({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref.localizedStyle(AgoraTokens.footnote115).copyWith(color: color),
    );
  }
}
