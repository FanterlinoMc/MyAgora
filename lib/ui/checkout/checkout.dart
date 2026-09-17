// DIRECTION CONTRACT — Cart & checkout (spec 2e)
//
// THESIS: one scroll of numbered steps with the totals pinned under them. The
//   delivery fee is shown beside the address field that determines it rather
//   than discovered at the end, and payment says plainly that cash on delivery
//   is the only live method instead of offering a chooser with one option.
// OWN-WORLD: this is a page inside the app's chrome, so it is theme-driven
//   throughout — `colorScheme` roles, `hairlineOn(context)`, `accentOn`. The
//   fixed navy and dark canvases belong to signage (1a) and onboarding (2i).
// HONESTY: this is the screen where money changes hands, so no figure on it is
//   a fallback. The delivery fee appears only when both ends of the distance
//   are genuinely known — see the (0,0) note in `checkout_data.dart` — and the
//   totals bar says the total is not final rather than presenting a short one.
//   Those coordinate checks test for NON-ZERO, not merely for non-null, and
//   that is not redundant: `stores.latitude/longitude` and the product columns
//   behind them are `DEFAULT 0.0`, so an unlocated store arrives here as a
//   real-looking pair of numbers off the coast of west Africa and prices a
//   Cairo delivery at four figures. Do not "simplify" them to null checks.
//   The repository's own `isCheckoutBlocked` disables Place order instead of
//   letting it fail server-side. The card form that used to sit under
//   "payment" collected a card number and threw it away; it is gone.
//
// WHO PRICES THE DELIVERY: `marketplace_checkout` writes `total_price` as the
//   goods alone, and the carriage the shopper also pays in cash goes in
//   `orders.delivery_fee`. `_placeOrder` sends the shopper's location
//   (`p_delivery_lat` / `p_delivery_lng`) and the address in two halves
//   (`p_delivery_street` / `p_delivery_area`), and still sends the fee and
//   distance this screen priced plus the combined address. Which of those
//   the database uses is a fact about the database, not about this screen:
//   with 20260916 applied the server prices the delivery itself, from its
//   store row and that location, and ignores the client fee; without it
//   `OrderRepository` walks down to the 20260912 signature and the client's
//   fee is what is recorded (see its `_rpcNewestSignature`). So the figures
//   before Place order are this screen's own, and the totals bar's footnote
//   keeps disclosing the goods-only row. The CONFIRMATION prints what the
//   server answered: the `delivery_fee` and `amount_due` in the RPC's `data`,
//   and the screen's figures only when the response carries none. The two
//   formulas are the same (5 EGP per straight-line km, rounded to the
//   nearest pound, halves up; 20260918 on the server) over the same
//   coordinates, store row first on both entry paths, so they agree whenever
//   both ends are located. `ShopperOrder.deliveryFee` is still null unless a
//   fee was genuinely stored, and the order surfaces print a fee line only
//   then.
//
// SCOPE: below `AgoraTokens.webBreakpoint` this is the mobile composition,
//   clamped to the 424 frame the spec was drawn at, and it is unchanged by 4c.
//   From 900 up the page hands its body to `CheckoutDesktop`
//   (web/checkout_desktop.dart) — screen 4c, a two-column split rather than
//   one scroll. The composition lives in its own file; the STATE does not.
//   There is one checkout: this State owns the controllers, validation,
//   location handling, the address debounce and `_placeOrder`, and both
//   compositions are fed the same steps and the same callbacks. A second copy
//   of the money path is the one thing this split must never produce.
//   Every provider is watched in `build`, above the `LayoutBuilder` — its
//   builder runs during layout, and a `ref.watch` there would subscribe to the
//   autoDispose providers after this frame's dependencies were settled.
//
// ⚠️ NEVER PUT A BARE `Center` OR `Align` IN `bottomNavigationBar`. This is
//   the bug the shopper reported as "the checkout doesn't show the full
//   details on a phone", and it made the whole mobile composition invisible.
//   `_ScaffoldLayout.performLayout` lays that slot out with
//   `fullWidthConstraints` — `BoxConstraints.loose(size).tighten(width:)` —
//   so its `maxHeight` is the SCREEN HEIGHT, finite.
//   `RenderPositionedBox` shrink-wraps its height only when `heightFactor` is
//   set or `maxHeight` is infinite; neither held, so the `Center` that used to
//   wrap the totals bar here sized itself to the whole screen. The Scaffold
//   then computed `bottomWidgetsHeight = H`, hence
//   `contentBottom = max(0, H - H) = 0`, hence **body maxHeight 0**: the
//   `ListView` below became a zero-height viewport that painted nothing —
//   no items, no steps, nothing to scroll — and the totals bar drew itself
//   vertically centred in a screen-tall slot. It survived every review
//   because this branch only runs below 900, which is only ever a real phone,
//   and no static check can see it. The bar clamps itself to the 424 frame
//   internally (`show_order_summary.dart`, `Center(heightFactor: 1)` — same
//   trap, same fix); this slot gets the widget bare.
//   The body's `Center` (in `_mobileScaffold`) is the OPPOSITE case and must
//   keep expanding: the `Expanded` under it needs a bounded height. Do not
//   "fix" both with one sweep.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/delivery_fee.dart';
import '../../providers/direct_checkout_provider.dart';
import '../../providers/order_cart_provider.dart';
import '../../providers/repository_providers.dart';
import '../Notification/commerce_ui.dart';
import 'checkout_data.dart';
import 'web/checkout_desktop.dart';
import 'widgets/cart_product_widget.dart';
import 'widgets/checkout_payment.dart';
import 'widgets/checkout_shipping.dart';
import 'widgets/money_text.dart';
import 'widgets/show_order_summary.dart';

/// Spec 2e: "Step rows … gap 10".
const double _stepGap = AgoraTokens.s10;

/// Spec 4c: "Step cards pad 18 r18 gap 14".
const double _stepGapDesktop = AgoraTokens.s14;

/// Gap between the item card and the first step.
const double _listToSteps = AgoraTokens.s16;

/// How long to wait after the last keystroke before geocoding an address.
///
/// Inherited from the screen this replaces. Geocoding is a network call per
/// invocation, and a shopper types an Egyptian street address faster than it
/// can answer.
const Duration _addressDebounce = Duration(milliseconds: 800);

/// Screen 2e — cart and checkout, in one scroll.
class CheckOut extends ConsumerStatefulWidget {
  const CheckOut({super.key});

  @override
  ConsumerState<CheckOut> createState() => _CheckOutState();
}

class _CheckOutState extends ConsumerState<CheckOut> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  /// The address, in the spec's two halves: "Street and building", "Area".
  final TextEditingController _streetController = TextEditingController();
  final TextEditingController _areaController = TextEditingController();

  Timer? _debounce;

  /// True once the account's name and phone have been copied in. The profile
  /// arrives asynchronously and must not overwrite something already typed.
  bool _contactSeeded = false;

  /// Whether step 1 shows its fields rather than its summary.
  bool _isEditingContact = false;

  bool _isPlacingOrder = false;

  /// True once this checkout came back `checkout_queued`: the repository saved
  /// the order on this device, under its idempotency key, to be sent when the
  /// connection returns. Place order is held from then on and says the order
  /// is saved, so a second tap cannot place a second order once the network
  /// is back. Local to this State on purpose: leaving checkout clears it,
  /// which is the scope the hold is meant to have. Nothing about the queued
  /// write, its key or what it charges is touched here.
  bool _isQueued = false;

  bool _isLocating = false;

  String? _contactError;
  String? _addressError;

  @override
  void dispose() {
    _debounce?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  /// The address as one line, `street, area`, whichever halves are filled.
  ///
  /// What the geocoder is asked about and what is sent as
  /// `p_delivery_address`, and the same text a 20260916 server writes there
  /// from the two halves (`concat_ws(', ', street, area)`), so the two
  /// signatures record one address alike.
  String get _combinedAddress => <String>[
        _streetController.text.trim(),
        _areaController.text.trim(),
      ].where((part) => part.isNotEmpty).join(', ');

  // ── Wiring ────────────────────────────────────────────────────────────────

  /// Copies the account's name and phone into step 1, once.
  ///
  /// The contact on an order is the account's contact — nothing in the orders
  /// schema carries one — so these fields start from `users` and are written
  /// back to it when the order is placed.
  /// Deferred to after the frame. This is called from `build`, off a watched
  /// provider — and assigning to a `TextEditingController` or calling
  /// `setState` there is a markNeedsBuild during build. The state this sets is
  /// not needed until the next frame anyway.
  void _seedContact(Map<String, dynamic>? user) {
    if (_contactSeeded || user == null) return;
    _contactSeeded = true;

    final name = (user['name'] ?? '').toString().trim();
    final phone = (user['phone'] ?? '').toString().trim();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_nameController.text.isEmpty) _nameController.text = name;
      if (_phoneController.text.isEmpty) _phoneController.text = phone;

      // Nothing to summarise until both are there, so the step opens as
      // fields rather than as an empty "  ·  ".
      setState(() {
        _isEditingContact = _nameController.text.trim().isEmpty ||
            _phoneController.text.trim().isEmpty;
      });
    });
  }

  /// Hands the store's coordinates to the fee calculator, or withholds them.
  ///
  /// `setStoreLocation` is deliberately not called with the (0,0) the schema
  /// defaults to: that would price a delivery against the Gulf of Guinea. When
  /// the store has no location the fee stays unknown and the address step says
  /// so.
  void _syncStoreLocation(List<double>? latLng) {
    if (latLng == null) return;
    // Post-frame for the same reason as [_seedContact]: `setStoreLocation`
    // notifies a `ChangeNotifierProvider` this widget is watching, and this is
    // called from inside `build`.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(deliveryFeeProvider.notifier);
      if (notifier.storeLat == latLng[0] && notifier.storeLng == latLng[1]) {
        return;
      }
      notifier.setStoreLocation(latLng[0], latLng[1]);
    });
  }

  /// The language the geocoder is asked to answer in.
  String get _languageCode => Localizations.localeOf(context).languageCode;

  /// An edit to either address field. Everything below works on the COMBINED
  /// text, so typing the area after a located street compares whole address
  /// to whole address and re-locates it, instead of treating each half as an
  /// address of its own.
  void _onAddressChanged() {
    final delivery = ref.read(deliveryFeeProvider);
    final text = _combinedAddress;

    // Rebuild on every edit, not only when an error clears. The address step
    // reads the field's text for its completion tick and for the "type your
    // street" prompt, and after "Use my location" nothing else would rebuild
    // it — the prompt stayed up while the shopper typed the street it asked
    // for.
    setState(() => _addressError = null);
    _debounce?.cancel();

    // Emptying the field is starting over, whatever the location came from.
    if (text.isEmpty) {
      delivery.clearLocation();
      return;
    }

    // TYPED STREET RE-LOCATES (CTO decision, 2026-09-17). An edit to the
    // address the shopper types drops the point it was priced from and looks
    // the new text up, whether that point came from an earlier lookup or from
    // "Use my location". Until 2026-09-17 a device fix survived every edit,
    // so a shopper who located themselves and then typed a different street
    // was priced (and, on a 20260916 server, charged) for the old spot.
    //
    // `onChanged` fires only for the shopper's own keystrokes: the street
    // `_useMyLocation` writes in programmatically does not come through here,
    // so the fix it came from stays. When the lookup fails (on the web build
    // every time, until the Geocoding API is enabled) the point stays
    // cleared, the fee row says why (`_unpricedReason`), and Place order asks
    // for a location (`checkoutDeliveryLocationRequired`). Tapping "Use my
    // location" after typing sets the point again without touching the text.
    // `clearLocation` drops the customer end only — the store's stays.
    if (delivery.locationSource == CustomerLocationSource.device ||
        text != delivery.customerAddressInput) {
      delivery.clearLocation();
    }

    if (text.length <= 3) return;
    _debounce = Timer(_addressDebounce, () {
      if (!mounted) return;
      delivery.setCustomerAddressBySearch(text, languageCode: _languageCode);
    });
  }

  Future<void> _useMyLocation() async {
    if (_isLocating) return;
    _debounce?.cancel();
    setState(() => _isLocating = true);

    final l10n = AppLocalizations.of(context)!;
    final delivery = ref.read(deliveryFeeProvider);
    final located =
        await delivery.getCurrentLocation(languageCode: _languageCode);
    if (!mounted) return;

    setState(() {
      _isLocating = false;
      if (located) {
        // A readable address for the spot, when one came back — a starting
        // point the shopper can correct. Written only when both fields are
        // empty: what the shopper already typed is theirs. When nothing came
        // back the fields stay empty and the step asks for the street; before,
        // the failure text "العنوان غير متوفر" was written in as the address.
        //
        // The geocoder gives one line, so all of it goes into the street and
        // the area is left for the shopper: no rule splits a formatted
        // address into "street" and "area" reliably, and a server given a
        // street alone records it alone. A line longer than the street field
        // accepts is not written, since the server would refuse it.
        final resolved = delivery.customerAddressAr;
        if (resolved != null &&
            resolved.isNotEmpty &&
            resolved.length <= checkoutStreetMaxLength &&
            _streetController.text.trim().isEmpty &&
            _areaController.text.trim().isEmpty) {
          _streetController.text = resolved;
        }
        _addressError = null;
      } else {
        _addressError = switch (delivery.issue) {
          DeliveryLocationIssue.locationDenied => l10n.checkoutLocationDenied,
          DeliveryLocationIssue.locationServicesOff =>
            l10n.checkoutLocationServicesOff,
          _ => l10n.failedToGetLocation,
        };
      }
    });
  }

  // ── Placing the order ─────────────────────────────────────────────────────

  Future<void> _placeOrder() async {
    if (_isPlacingOrder || _isQueued) return;

    final l10n = AppLocalizations.of(context)!;
    final lines =
        ref.read(checkoutLinesProvider).valueOrNull ?? const <CheckoutLine>[];
    if (lines.isEmpty) return;

    final money = ref.read(checkoutMoneyProvider);
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final street = _streetController.text.trim();
    final area = _areaController.text.trim();
    final address = _combinedAddress;

    if (name.isEmpty || phone.isEmpty) {
      setState(() {
        _isEditingContact = true;
        _contactError = name.isEmpty
            ? l10n.pleaseEnterYourName
            : l10n.pleaseEnterYourPhoneNumber;
      });
      SnackBarHelper.error(context, _contactError!);
      return;
    }

    // Both halves, as the spec draws two fields. The message names the one
    // that is missing, street first. Their upper limits are the fields' own
    // `maxLength`, so they need no check here.
    if (money.needsDelivery && (street.isEmpty || area.isEmpty)) {
      setState(
        () => _addressError = street.isEmpty
            ? l10n.pleaseEnterYourDeliveryAddress
            : l10n.checkoutAreaRequired,
      );
      SnackBarHelper.error(context, _addressError!);
      return;
    }

    // A delivery to a store with a location needs the shopper's point: the
    // server refuses it otherwise (`delivery_location_required`,
    // 20260918_checkout_rounding_location.sql), so it is asked for here,
    // before any call. Same test as the server: the store's coordinates
    // (store row first, product per field, non-zero) against a missing
    // shopper point. A store still being read, or one with no location, is
    // not blocked: the server places the latter unpriced, as it always has.
    // The sentence goes under the address fields, where "Use my location" is.
    if (money.needsDelivery &&
        ref.read(checkoutStoreLatLngProvider) != null &&
        (money.customerLat == null || money.customerLng == null)) {
      setState(() => _addressError = l10n.checkoutDeliveryLocationRequired);
      SnackBarHelper.error(context, _addressError!);
      return;
    }

    final userId = ref.read(currentUserIdProvider);
    if (userId == null || userId.isEmpty) {
      SnackBarHelper.error(context, l10n.userNotAuthenticated);
      return;
    }

    setState(() {
      _isPlacingOrder = true;
      _contactError = null;
      _addressError = null;
    });

    try {
      // The contact belongs to the account, so it is saved there. A failure to
      // save it must not block the order — the order is the thing the shopper
      // asked for.
      try {
        await ref
            .read(userRepositoryProvider)
            .updateUser(userId: userId, name: name, phone: phone);
      } catch (error) {
        AppLogger.warning('Checkout could not save the contact: $error');
      }

      // Delivery wins over pickup on a mixed cart. `order_type` is one value
      // for the whole order, and an order holding something that must be
      // carried is a delivery — the previous rule ("any in-store item makes
      // the whole order in-store") silently converted a delivery product to a
      // pickup and dropped the address the shopper had just been made to type.
      final orderType = money.needsDelivery ? 'delivery' : 'in_store';
      final deliveryAddress = money.needsDelivery ? address : null;

      final isDirect = ref.read(cartCheckoutProvider).isEmpty &&
          ref.read(directCheckoutProvider) != null;
      final orderRepository = ref.read(orderRepositoryProvider);

      // The fee, the distance and the shopper's location are passed straight
      // through, nulls included. `CheckoutMoney` only fills them when the
      // ends they need are real (see the (0,0) note in checkout_data.dart),
      // and the repository omits a null parameter from the RPC entirely — so
      // passing them through IS "send nothing when it was never priced". A
      // `?? 0` here would record a free delivery for an order whose fee we
      // simply could not compute. The halves of the address go only with a
      // delivery, like the combined text.
      final deliveryStreet = money.needsDelivery ? street : null;
      final deliveryArea = money.needsDelivery ? area : null;
      final result = isDirect
          ? await orderRepository.checkoutSingleProduct(
              userId: userId,
              productId: lines.first.productId,
              orderType: orderType,
              quantity: lines.first.quantity,
              deliveryAddress: deliveryAddress,
              paymentMethod: 'cash',
              deliveryFee: money.deliveryFee,
              deliveryDistanceKm: money.distanceKm,
              deliveryLat: money.customerLat,
              deliveryLng: money.customerLng,
              deliveryStreet: deliveryStreet,
              deliveryArea: deliveryArea,
            )
          : await orderRepository.checkoutCart(
              userId: userId,
              orderType: orderType,
              deliveryAddress: deliveryAddress,
              paymentMethod: 'cash',
              deliveryFee: money.deliveryFee,
              deliveryDistanceKm: money.distanceKm,
              deliveryLat: money.customerLat,
              deliveryLng: money.customerLng,
              deliveryStreet: deliveryStreet,
              deliveryArea: deliveryArea,
            );

      // Everything below touches `ref` or `context`, both of which throw once
      // this State is gone. The order itself has already been committed
      // server-side, so there is nothing to unwind here.
      if (!mounted) return;

      if (!result.success || result.data == null) {
        // The English `message` is for the log; the shopper reads the code,
        // worded in their language. Server codes this app has no sentence for
        // fall to the generic failure rather than to raw English.
        AppLogger.warning(
          'Checkout refused (${result.error?.code}): ${result.error?.message}',
        );
        final code = result.error?.code;
        final message = checkoutFailureLabel(l10n, code);
        // A queued checkout is not a failure: the repository saved it for
        // retry and the sentence tells the shopper not to place it again. A
        // red error snackbar under that sentence read as "try again".
        if (code == 'checkout_queued') {
          // Held for the rest of this visit; see [_isQueued]. Set before the
          // `finally` clears `_isPlacingOrder`, so the button never flashes
          // back to a live Place order in between.
          _isQueued = true;
          SnackBarHelper.warning(
            context,
            message,
            duration: const Duration(seconds: 6),
          );
        } else {
          // The server's own "no shopper location" refusal, from a delivery
          // that got past the check above (a store row the screen could not
          // read, or a point dropped in flight). Shown under the address
          // fields as well, beside "Use my location"; nothing is cleared and
          // the shopper stays on checkout. It is an envelope with
          // `success: false`, never a thrown signature error, so the
          // repository does not walk down to an older signature on it.
          if (code == 'delivery_location_required') {
            setState(() => _addressError = message);
          }
          SnackBarHelper.error(context, message);
        }
        return;
      }

      final order = result.data!;

      // `marketplace_checkout` deletes the cart rows itself, so this clears
      // the in-memory staging copy and re-reads the ones other surfaces
      // cache. `getCart` is the one that matters most: the shell's cart badge
      // and the You tab's cart tile derive from it (`youCartItemCountProvider`),
      // and its realtime `.eq('user_id')` stream never receives the server's
      // DELETEs — a filtered subscription cannot match a deleted row — so
      // without this the badge kept counting the items just ordered.
      // `observeCart` now also listens for those DELETEs on an unfiltered
      // channel, but that is not verified live, so this re-read stays.
      // `getUserOrders` is re-read so the order is there when the shopper
      // opens their orders from the confirmation, without waiting on realtime.
      ref.read(cartCheckoutProvider.notifier).clearLocalState();
      ref.read(directCheckoutProvider.notifier).clear();
      ref.invalidate(getCart);
      ref.invalidate(getUserOrders);
      ref.invalidate(cartItemsProvider(userId));
      ref.invalidate(cartTotalProvider(userId));
      ref.invalidate(cartItemCountProvider(userId));
      ref.invalidate(userOrdersProvider(userId));

      await _notifyStore(order: order, customerName: name, lines: lines);
      if (!mounted) return;
      // `money` was read before the order was placed; the providers behind it
      // have just been cleared, so it is the screen's figures for THIS order.
      _showPlacedDialog(order, _PlacedFigures.from(order, money));
    } catch (error) {
      AppLogger.error('Checkout failed: $error');
      if (!mounted) return;
      SnackBarHelper.error(context, l10n.errorPlacingOrder);
    } finally {
      if (mounted) setState(() => _isPlacingOrder = false);
    }
  }

  /// Tells the store an order arrived. A failed notification does not undo a
  /// placed order, so it is logged and swallowed.
  Future<void> _notifyStore({
    required Map<String, dynamic> order,
    required String customerName,
    required List<CheckoutLine> lines,
  }) async {
    try {
      await ref.read(notificationRepositoryProvider).sendNewOrderNotification(
            storeId: order['store_id']?.toString() ?? lines.first.storeId,
            customerName: customerName,
            orderNumber: order['order_number']?.toString() ?? '',
            // The figure the `orders` row actually holds, read back from the
            // server's own response rather than recomputed here.
            totalAmount: (order['total_price'] as num?)?.toDouble() ?? 0.0,
            orderId: order['id']?.toString(),
            itemCount: lines.fold<int>(0, (sum, line) => sum + line.quantity),
          );
    } catch (error) {
      AppLogger.warning('Order placed but the store was not notified: $error');
    }
  }

  void _showPlacedDialog(Map<String, dynamic> order, _PlacedFigures figures) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final orderNumber = order['order_number']?.toString() ?? '';

    // Captured now: once the routes under the dialog are popped this State's
    // context is on its way out, and the router is what opens the orders.
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);

    // Leaves checkout, and the cart under it, for where the shopper started —
    // or for their orders, where the one just placed is listed with its
    // status. Reached cold (`/CheckOut` typed, or Buy now as the first route)
    // there is nothing under this page to return to, and `popUntil(isFirst)`
    // used to leave the shopper on a checkout that had just emptied itself.
    void leave(BuildContext dialogContext, {required bool toOrders}) {
      Navigator.of(dialogContext).pop();
      if (navigator.canPop()) {
        navigator.popUntil((route) => route.isFirst);
        if (toOrders) router.push('/UserOrders');
      } else {
        router.go(toOrders ? '/UserOrders' : '/');
      }
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        // The system back button used to dismiss the dialog alone, dropping
        // the shopper onto the emptied checkout behind it. Back now means
        // what OK means.
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) leave(dialogContext, toOrders: false);
        },
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r16),
          ),
          title: Text(
            l10n.orderPlacedSuccessfully,
            style: ref.localizedStyle(AgoraTokens.title17),
          ),
          // The order number, then what was recorded: goods, delivery and the
          // amount due, from the server's answer (see [_PlacedFigures]). On a
          // 20260916 server the fee can differ from the one on the totals bar
          // the shopper just read, and this is where they see the one the
          // store has. Not a `CheckoutMoneyRow`: that measures itself with a
          // `LayoutBuilder`, which an `AlertDialog`'s intrinsic sizing cannot
          // lay out.
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                orderNumber.isEmpty
                    ? l10n.checkoutOrderPlacedBodyNoNumber
                    : l10n.checkoutOrderPlacedBody(orderNumber),
                style: ref.localizedStyle(AgoraTokens.body135),
              ),
              const SizedBox(height: AgoraTokens.s14),
              _PlacedMoneyRow(
                label: l10n.checkoutSubtotal,
                amount: figures.subtotal,
              ),
              if (figures.needsDelivery) ...<Widget>[
                const SizedBox(height: 6),
                _PlacedMoneyRow(
                  label: l10n.deliveryFee,
                  amount: figures.deliveryFee,
                  pendingText: l10n.checkoutFeePending,
                ),
              ],
              const SizedBox(height: 6),
              _PlacedMoneyRow(
                label: l10n.total,
                amount: figures.amountDue,
                isTotal: true,
              ),
              if (!figures.isComplete) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  l10n.checkoutTotalNotFinal,
                  style: ref
                      .localizedStyle(AgoraTokens.footnote115)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => leave(dialogContext, toOrders: false),
              child: Text(l10n.ok),
            ),
            // Where the order just placed can be found. Its status is on that
            // page (2f / 4f); there is no tracking, and nothing here says so.
            FilledButton(
              onPressed: () => leave(dialogContext, toOrders: true),
              child: Text(l10n.myOrders),
            ),
          ],
        ),
      ),
    );
  }

  // ── Composition ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // Watched, not listened to. `WidgetRef.listen` has no `fireImmediately` —
    // that parameter belongs to `Ref.listen`, which is a provider's own — and
    // both of these have to act on the value that is already there, not only
    // on the next one to arrive: the profile has usually resolved before this
    // screen is reached, and a listener alone would then never fire at all.
    // Both handlers are written to be called on every build: `_seedContact`
    // stops on `_contactSeeded`, `_syncStoreLocation` stops when the notifier
    // already holds the coordinates, and both defer their state change to
    // after the frame, since assigning to a controller or calling `setState`
    // during build is a markNeedsBuild during build.
    final userDoc = ref.watch(appUserStreamProvider).valueOrNull;
    // `DocumentSnapshot.data()` casts its payload unconditionally, so it is
    // only safe to call once `exists` says there is one — the same guard
    // screen 2g states over the same provider.
    _seedContact(userDoc != null && userDoc.exists ? userDoc.data() : null);

    _syncStoreLocation(ref.watch(checkoutStoreLatLngProvider));

    final theme = Theme.of(context);
    final linesAsync = ref.watch(checkoutLinesProvider);
    // Null exactly when every line is orderable, as before; only the words
    // moved out of the provider, which has no locale to write them in.
    final blockedLine = ref.watch(checkoutBlockedLineProvider);
    final blockedReason = blockedLine == null
        ? null
        : cartBlockedLabel(AppLocalizations.of(context)!, blockedLine);
    final money = ref.watch(checkoutMoneyProvider);
    final lines = linesAsync.valueOrNull ?? const <CheckoutLine>[];

    // Disabled outright when the repository says these items cannot be
    // ordered — `marketplace_checkout` would reject it anyway, and a button
    // that only fails at the server is a button that lied. One expression,
    // read by both compositions. A checkout already saved for retry is held
    // too, and the button says why (see [_isQueued]).
    final VoidCallback? onPlaceOrder =
        blockedReason == null && !_isQueued ? _placeOrder : null;

    // Chosen from the width this page was actually given. `/CheckOut` is a
    // full-width route outside the tab shell, so this is the window; 900 moves
    // tablet landscape to the desktop composition too, which is the project's
    // breakpoint and is followed rather than second-guessed here.
    //
    // No leaving while Place order is in flight. The order is committed
    // server-side whatever this page does, but everything after the RPC —
    // clearing the staged cart, re-reading the cart and orders, the
    // confirmation — needs this State alive; a shopper who backed out
    // mid-flight got no confirmation and a cart that still listed what they
    // had just ordered. The spinner on the button says why back is held.
    return PopScope(
      canPop: !_isPlacingOrder,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
            return _desktopScaffold(
              theme: theme,
              linesAsync: linesAsync,
              lines: lines,
              money: money,
              blockedReason: blockedReason,
              onPlaceOrder: onPlaceOrder,
            );
          }
          return _mobileScaffold(
            theme: theme,
            linesAsync: linesAsync,
            lines: lines,
            money: money,
            blockedReason: blockedReason,
            onPlaceOrder: onPlaceOrder,
          );
        },
      ),
    );
  }

  /// The back control on either composition. Held while an order is being
  /// placed, for the reason given where `build` installs its `PopScope`.
  void _onBack() {
    if (_isPlacingOrder) return;
    _leaveCheckout(context);
  }

  /// Spec 2e, unchanged.
  Widget _mobileScaffold({
    required ThemeData theme,
    required AsyncValue<List<CheckoutLine>> linesAsync,
    required List<CheckoutLine> lines,
    required CheckoutMoney money,
    required String? blockedReason,
    required VoidCallback? onPlaceOrder,
  }) {
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          // The frame the spec was drawn at. `SizedBox` still honours the
          // incoming constraints, so this is min(424, viewport) — a clamp on
          // desktop, a no-op on a 320 phone.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: Column(
              children: <Widget>[
                _CheckoutHeader(itemCount: money.itemCount, onBack: _onBack),
                Expanded(child: _body(linesAsync, money)),
              ],
            ),
          ),
        ),
      ),
      // Handed to the slot bare. NOT wrapped in `Center` + `SizedBox(424)` —
      // see the trap at the top of this file. `ShowOrderSummary` does its own
      // 424 clamp inside its rule, which is what the rule is meant to span.
      bottomNavigationBar: lines.isEmpty
          ? null
          : ShowOrderSummary(
              isPlacing: _isPlacingOrder,
              isQueued: _isQueued,
              blockedReason: blockedReason,
              onPlaceOrder: onPlaceOrder,
            ),
    );
  }

  /// Spec 4c. The same steps, the same callbacks, the same totals — laid out
  /// as a form column beside a pinned summary.
  Widget _desktopScaffold({
    required ThemeData theme,
    required AsyncValue<List<CheckoutLine>> linesAsync,
    required List<CheckoutLine> lines,
    required CheckoutMoney money,
    required String? blockedReason,
    required VoidCallback? onPlaceOrder,
  }) {
    final unavailable = _unavailable(linesAsync);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        // Loading, failed and empty are the same states, in the same words,
        // as on mobile — and like mobile's bar, the summary and its Place
        // order button are simply not built for them. Only a cart with lines
        // in it gets a button.
        //
        // They keep a way back, though. 4c's back control lives inside
        // `CheckoutDesktop`'s heading, so an empty or failed checkout at 900
        // and up used to be a routed page with nothing to leave by — the
        // state 2e's header already covers on a phone.
        child: unavailable != null
            ? Column(
                children: <Widget>[
                  _CheckoutHeader(itemCount: money.itemCount, onBack: _onBack),
                  Expanded(child: unavailable),
                ],
              )
            : CheckoutDesktop(
                lines: lines,
                steps: _steps(money, gap: _stepGapDesktop),
                isPlacing: _isPlacingOrder,
                isQueued: _isQueued,
                blockedReason: blockedReason,
                onPlaceOrder: onPlaceOrder,
                onBack: _onBack,
              ),
      ),
    );
  }

  /// The numbered steps, in order, for either composition.
  ///
  /// Steps are numbered by what is actually on screen: an order with nothing
  /// to deliver has no address step, and payment is then 2.
  List<Widget> _steps(CheckoutMoney money, {required double gap}) {
    final paymentNumber = money.needsDelivery ? 3 : 2;

    return <Widget>[
      CheckoutContactStep(
        number: 1,
        nameController: _nameController,
        phoneController: _phoneController,
        isEditing: _isEditingContact,
        onToggleEdit: () => setState(() => _isEditingContact = true),
        errorText: _contactError,
      ),
      if (money.needsDelivery) ...<Widget>[
        SizedBox(height: gap),
        CheckoutAddressStep(
          number: 2,
          streetController: _streetController,
          areaController: _areaController,
          onChanged: _onAddressChanged,
          onUseMyLocation: _useMyLocation,
          isLocating: _isLocating,
          errorText: _addressError,
        ),
      ],
      SizedBox(height: gap),
      CheckoutPayment(number: paymentNumber),
    ];
  }

  /// What to show instead of a checkout: loading, a failed load, or an empty
  /// cart. Null when there are lines to check out.
  Widget? _unavailable(AsyncValue<List<CheckoutLine>> linesAsync) {
    final l10n = AppLocalizations.of(context)!;

    return linesAsync.when<Widget?>(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => EmptyStateWidget(
        icon: Icons.error_outline_rounded,
        title: l10n.somethingWentWrong,
        message: l10n.checkoutLoadFailedBody,
        actionLabel: l10n.retry,
        onAction: () {
          final userId = ref.read(currentUserIdProvider);
          if (userId != null && userId.isNotEmpty) {
            ref.invalidate(cartItemsProvider(userId));
          }
        },
      ),
      data: (lines) {
        if (lines.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.shopping_bag_outlined,
            title: l10n.checkoutEmptyTitle,
            message: ref.read(currentUserIdProvider)?.isNotEmpty == true
                ? l10n.checkoutEmptyBody
                : l10n.userNotAuthenticated,
          );
        }
        return null;
      },
    );
  }

  /// Spec 2e's body: the item card, then the steps, in one scroll.
  Widget _body(AsyncValue<List<CheckoutLine>> linesAsync, CheckoutMoney money) {
    final unavailable = _unavailable(linesAsync);
    if (unavailable != null) return unavailable;

    final lines = linesAsync.valueOrNull ?? const <CheckoutLine>[];

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
      ),
      children: <Widget>[
        CartProductWidget(lines: lines),
        const SizedBox(height: _listToSteps),
        ..._steps(money, gap: _stepGap),
      ],
    );
  }
}

/// What the confirmation says the order cost.
///
/// Read from the checkout RPC's `data` when it carries the server's figures
/// (`total_price`, `delivery_fee`, `delivery_distance_km`, `amount_due`; both
/// 20260912 and 20260916 return them), and from the screen's [CheckoutMoney]
/// only when it does not.
class _PlacedFigures {
  const _PlacedFigures({
    required this.subtotal,
    required this.deliveryFee,
    required this.amountDue,
    required this.needsDelivery,
  });

  /// Goods only, as `orders.total_price` holds it.
  final double subtotal;

  /// The recorded fee, or null when none was recorded — never 0 for that.
  final double? deliveryFee;

  /// What the shopper hands over: goods plus the recorded fee.
  final double amountDue;

  /// Whether the order is a delivery, so a fee row belongs on it at all.
  final bool needsDelivery;

  bool get isComplete => !needsDelivery || deliveryFee != null;

  factory _PlacedFigures.from(
    Map<String, dynamic> order,
    CheckoutMoney money,
  ) {
    // Each figure the response carries wins over the screen's, one by one.
    // A 20260918 server rounds the fee to whole pounds and can differ from
    // the screen's by up to half a pound; its `delivery_fee` and `amount_due`
    // are what the store has, so they are what is printed. An answer without
    // the server's money (a server older than 20260912) falls back to the
    // figures the shopper read before placing, as a whole.
    final serverSubtotal = _number(order['total_price']);
    final serverAmountDue = _number(order['amount_due']);
    final hasServerFee = order['delivery_fee'] != null;

    final double? deliveryFee;
    if (hasServerFee) {
      // `orders.delivery_fee` is NOT NULL DEFAULT 0, so an unpriced order
      // comes back as fee 0 with no distance. The distance is what says a fee
      // was priced (every server writes it only then); a positive fee counts
      // too. A 0 with no distance is "not priced", never "free". A priced 0
      // (a few metres, rounded down) keeps its distance and reads as 0.
      final fee = _number(order['delivery_fee']);
      final distance = _number(order['delivery_distance_km']);
      final recorded = distance != null || (fee != null && fee > 0);
      deliveryFee = recorded ? (fee ?? 0) : null;
    } else {
      // An answer that carries money but no fee key recorded no fee (a server
      // older than 20260912): the screen's fee is never grafted onto the
      // server's goods. Only an answer with no money at all falls back.
      deliveryFee = serverSubtotal == null ? money.deliveryFee : null;
    }

    final subtotal = serverSubtotal ?? money.subtotal;
    return _PlacedFigures(
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      amountDue: serverAmountDue ?? (subtotal + (deliveryFee ?? 0)),
      needsDelivery: money.needsDelivery,
    );
  }

  static double? _number(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }
}

/// One line of the confirmation's money: a label, then a figure or the reason
/// there is none. Laid out without a `LayoutBuilder`, so an `AlertDialog` can
/// size it.
class _PlacedMoneyRow extends ConsumerWidget {
  const _PlacedMoneyRow({
    required this.label,
    required this.amount,
    this.pendingText,
    this.isTotal = false,
  });

  final String label;

  /// Null shows [pendingText] instead of a figure.
  final double? amount;

  final String? pendingText;
  final bool isTotal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final tone = isTotal ? colorScheme.onSurface : colorScheme.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(
                  isTotal ? AgoraTokens.title15 : AgoraTokens.label125,
                )
                .copyWith(color: tone),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        if (amount == null)
          Flexible(
            child: Text(
              pendingText ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          )
        else
          MoneyText(
            amount: amount!,
            numeralStyle: AgoraTokens.title15,
            currencyStyle: AgoraTokens.label115.copyWith(fontSize: 10),
            color: tone,
          ),
      ],
    );
  }
}

/// Back out of checkout, from either composition.
///
/// Reached by `context.push('/CheckOut')` from both the cart and 1d's Buy now,
/// a page on the same Navigator, so the Navigator is the thing to ask. Nothing
/// to pop means someone typed the URL.
void _leaveCheckout(BuildContext context) {
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
  } else {
    context.go('/');
  }
}

/// "← Checkout ⋯ 2 items".
class _CheckoutHeader extends ConsumerWidget {
  const _CheckoutHeader({required this.itemCount, required this.onBack});

  final int itemCount;

  /// The State's `_onBack`, which holds while an order is being placed.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        children: <Widget>[
          Tooltip(
            message: l10n.back,
            child: Material(
              color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                side: BorderSide(color: AgoraTokens.hairlineOn(context)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onBack,
                child: SizedBox(
                  width: AgoraTokens.iconButton34,
                  height: AgoraTokens.iconButton34,
                  child: Icon(
                    // A back arrow carries reading direction and mirrors in
                    // Arabic — unlike the vertical rank arrows, which do not.
                    // `Icons.arrow_back` declares that itself
                    // (`matchTextDirection`); the rounded variant does not.
                    Icons.arrow_back,
                    size: AgoraTokens.icon19,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.checkOutTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.displayMobile22)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          if (itemCount > 0) ...<Widget>[
            const SizedBox(width: AgoraTokens.s10),
            Text(
              // Prose, so the locale's own digits — unlike the prices below,
              // which stay Western.
              l10n.checkoutItemCount(
                itemCount,
                localeCount(context, itemCount),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}
