import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/Widgets/text_styles.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:myagoraz/providers/delivery_fee.dart';
import 'package:myagoraz/providers/direct_checkout_provider.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/button.dart';
import '../../Widgets/card.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/repository_providers.dart';
import '../../services/supabase/supabase_client.dart';
import 'widgets/cart_product_widget.dart';
import 'widgets/product_widget.dart';

class CheckOut extends ConsumerStatefulWidget {
  const CheckOut({super.key});

  @override
  ConsumerState<CheckOut> createState() => _CheckOutState();
}

class _CheckOutState extends ConsumerState<CheckOut> {
  final _formKey = GlobalKey<FormState>();

  // Add expansion states
  final List<bool> _isExpanded = [true, false, false, false];

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  // final TextEditingController cardNumberController = TextEditingController();
  // final TextEditingController expiryDateController = TextEditingController();
  // final TextEditingController cvcController = TextEditingController();
  final bool _saveCardData = false;
  bool _isPlacingOrder = false;
  final bool _isAddingToCart = false;
  bool _showNameError = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeStoreLocation();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    // cardNumberController.dispose();
    // expiryDateController.dispose();
    // cvcController.dispose();
    super.dispose();
  }

  void _handlePanelSnap(int index) {
    setState(() {
      if (_isExpanded[index]) {
        // If current panel is expanded, collapse it
        _isExpanded[index] = false;
      } else {
        // Collapse all panels first
        for (int i = 0; i < _isExpanded.length; i++) {
          _isExpanded[i] = false;
        }
        // Then expand the selected one
        _isExpanded[index] = true;
      }
    });
  }

  String? _validateFields(WidgetRef ref) {
    final checkoutItems = _currentCheckoutItems(ref);
    final isInStoreOnly = checkoutItems.isNotEmpty &&
        checkoutItems.every((item) => _orderTypeFromItem(item) == 'in_store');

    if (nameController.text.isEmpty) {
      return ref.l((localizations) => localizations.pleaseEnterYourName);
    }
    if (phoneController.text.isEmpty) {
      return ref.l((localizations) => localizations.pleaseEnterYourPhoneNumber);
    }

    if (isInStoreOnly) {
      return null;
    }

    final deliveryAddress = ref.read(deliveryFeeProvider).customerAddressAr ??
        addressController.text;
    if (deliveryAddress.isEmpty) {
      return ref
          .l((localizations) => localizations.pleaseEnterYourDeliveryAddress);
    }

    return null;
  }

  Future<String?> _validateUserAuthentication(WidgetRef ref) async {
    final clientManager = SupabaseClientManager();
    final userId = clientManager.userId ?? '';
    if (userId.isEmpty) {
      return ref.l((localizations) => localizations.userNotAuthenticated);
    }
    return null;
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    SnackBarHelper.error(context, message);
  }

  void _showSuccessDialog(
      String orderNumber, int itemCount, double totalAmount, WidgetRef ref) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(context).viewInsets,
        child: AlertDialog(
          title: Text(
              ref.l((localizations) => localizations.orderPlacedSuccessfully)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_outline,
                  size: 48, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(height: 16),
              Text(ref
                  .l((localizations) =>
                      localizations.orderPlacedSuccessfullyWithNumber)
                  .replaceAll('{orderNumber}', orderNumber)),
              const SizedBox(height: 8),
              Text(
                  '$itemCount ${itemCount == 1 ? ref.l((localizations) => localizations.item) : ref.l((localizations) => localizations.items)}'),
              const SizedBox(height: 8),
              Text(ref
                  .l((localizations) => localizations.totalAmountEGP)
                  .replaceAll('{amount}', totalAmount.toStringAsFixed(2))),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: Text(ref.l((localizations) => localizations.ok)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleOrderConfirmation(WidgetRef ref) async {
    if (_isPlacingOrder) return;

    // Validate fields
    final validationError = _validateFields(ref);
    if (validationError != null) {
      _showErrorSnackBar(
        validationError,
      );
      return;
    }

    final authError = await _validateUserAuthentication(ref);
    if (authError != null) {
      _showErrorSnackBar(
        authError,
      );
      return;
    }

    setState(() => _isPlacingOrder = true);

    try {
      final cartItems = ref.read(cartCheckoutProvider);
      final directCheckoutItem = ref.read(directCheckoutProvider);

      if (cartItems.isNotEmpty) {
        await _processMultiProductOrder(ref, cartItems);
      } else if (directCheckoutItem != null) {
        await _processSingleProductOrder(ref, directCheckoutItem);
      } else {
        throw Exception(
          ref.l((localizations) => localizations.noCheckoutDataFound),
        );
      }
    } catch (e) {
      AppLogger.debug('Order confirmation error: $e');
      final errorMessage = e.toString().replaceAll('Exception: ', '');
      _showErrorSnackBar(
        errorMessage,
      );
    } finally {
      if (context.mounted) {
        setState(() => _isPlacingOrder = false);
      }
    }
  }

  Future<void> _processSingleProductOrder(
      WidgetRef ref, Map<String, dynamic> productData) async {
    final authError = await _validateUserAuthentication(ref);
    if (authError != null) {
      _showErrorSnackBar(
        authError,
      );
      return;
    }

    final orderRepo = ref.read(orderRepositoryProvider);
    final deliveryFee = ref.read(deliveryFeeProvider);
    final priceValue = productData['productPrice'] ?? productData['price'];
    final productPrice = priceValue is num
        ? priceValue.toDouble()
        : double.tryParse(priceValue?.toString() ?? '0') ?? 0.0;
    final totalAmount = productPrice + deliveryFee.deliveryFee;
    final userId = SupabaseClientManager().userId ?? '';
    final orderType = _orderTypeFromItem(productData);

    final result = await orderRepo.checkoutSingleProduct(
      userId: userId,
      productId:
          (productData['productId'] ?? productData['id'] ?? '').toString(),
      orderType: orderType,
      quantity: 1,
      deliveryAddress: orderType == 'delivery'
          ? (deliveryFee.customerAddressAr ?? addressController.text)
          : null,
      paymentMethod: 'cash',
    );

    if (!result.success || result.data == null) {
      _showErrorSnackBar(
        result.error?.message ??
            ref.l((localizations) => localizations.failedToPlaceOrder),
      );
      return;
    }

    ref.read(directCheckoutProvider.notifier).clear();
    await _sendOrderNotification(
      ref,
      orderData: result.data!,
      customerName: nameController.text,
      totalAmount: totalAmount,
      itemCount: 1,
    );
    _showSuccessDialog(
      result.data!['order_number']?.toString() ?? '',
      1,
      totalAmount,
      ref,
    );
  }

  Future<void> _processMultiProductOrder(
      WidgetRef ref, List<Map<String, dynamic>> validProducts) async {
    final deliveryFee = ref.read(deliveryFeeProvider);
    final productSubtotal = _calculateTotalAmount(validProducts);
    final deliveryFeeAmount = deliveryFee.deliveryFee;
    final totalAmount = productSubtotal + deliveryFeeAmount;

    try {
      final userId = SupabaseClientManager().userId ?? '';
      final orderRepo = ref.read(orderRepositoryProvider);
      final containsInStore = validProducts.any(
        (product) => _orderTypeFromItem(product) == 'in_store',
      );
      final result = await orderRepo.checkoutCart(
        userId: userId,
        orderType: containsInStore ? 'in_store' : 'delivery',
        deliveryAddress: containsInStore
            ? null
            : (deliveryFee.customerAddressAr ?? addressController.text),
        paymentMethod: 'cash',
      );

      if (result.success && result.data != null) {
        final totalItemCount = validProducts.fold<int>(
          0,
          (sum, item) =>
              sum + (int.tryParse(item['quantity']?.toString() ?? '1') ?? 1),
        );
        await ref.read(cartCheckoutProvider.notifier).clearCartItems();
        ref.read(directCheckoutProvider.notifier).clear();
        await _sendOrderNotification(
          ref,
          orderData: result.data!,
          customerName: nameController.text,
          totalAmount: totalAmount,
          itemCount: totalItemCount,
        );
        _showSuccessDialog(
          result.data!['order_number']?.toString() ?? '',
          totalItemCount,
          totalAmount,
          ref,
        );
      } else {
        _showErrorSnackBar(
          result.error?.message ??
              ref.l((localizations) => localizations.failedToPlaceOrder),
        );
      }
    } catch (e) {
      AppLogger.debug('Error placing multi-order: $e');
      _showErrorSnackBar(
        ref.l((localizations) => localizations.errorPlacingOrder),
      );
    }
  }

  double _calculateTotalAmount(List<Map<String, dynamic>> products) {
    // Calculate only product prices, not including delivery fee
    return products.fold(0.0, (sum, item) {
      final priceValue = item['productPrice'] ?? item['price'];
      final price = double.tryParse(priceValue?.toString() ?? '0') ?? 0.0;
      final quantity = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
      return sum + (price * quantity);
    });
  }

  List<Map<String, dynamic>> _currentCheckoutItems(WidgetRef ref) {
    final cartItems = ref.read(cartCheckoutProvider);
    if (cartItems.isNotEmpty) {
      return cartItems;
    }

    final directItem = ref.read(directCheckoutProvider);
    return directItem == null ? const [] : [directItem];
  }

  String _orderTypeFromItem(Map<String, dynamic> item) {
    final raw = (item['productType'] ?? item['product_type'] ?? '')
        .toString()
        .toUpperCase();
    return raw == 'IN_STORE' ? 'in_store' : 'delivery';
  }

  void _initializeStoreLocation() {
    if (!mounted) {
      return;
    }

    final container = ProviderScope.containerOf(context);
    final cartItems = container.read(cartCheckoutProvider);
    final directItem = container.read(directCheckoutProvider);
    final firstItem =
        cartItems.isNotEmpty ? cartItems.first : (directItem ?? const {});
    if (firstItem.isEmpty) {
      return;
    }

    final lat = (firstItem['latitude'] as num?)?.toDouble() ?? 0.0;
    final lng = (firstItem['longitude'] as num?)?.toDouble() ?? 0.0;
    container.read(deliveryFeeProvider.notifier).setStoreLocation(lat, lng);
  }

  Future<void> _sendOrderNotification(
    WidgetRef ref, {
    required Map<String, dynamic> orderData,
    required String customerName,
    required double totalAmount,
    required int itemCount,
  }) async {
    try {
      await ref.read(notificationRepositoryProvider).sendNewOrderNotification(
            storeId: orderData['store_id']?.toString() ??
                orderData['storeId']?.toString() ??
                '',
            customerName: customerName,
            orderNumber: orderData['order_number']?.toString() ??
                orderData['orderNumber']?.toString() ??
                '',
            totalAmount: totalAmount,
            orderId: orderData['id']?.toString(),
            itemCount: itemCount,
          );
    } catch (e) {
      AppLogger.warning('Checkout succeeded but notification failed: $e');
    }
  }

  Widget _buildLocationIcon(DeliveryFeeNotifier deliveryNotifier) {
    if (deliveryNotifier.error != null) {
      return Icon(Icons.error, color: Theme.of(context).colorScheme.error);
    } else if (deliveryNotifier.customerAddressAr != null) {
      return Icon(Icons.check_circle,
          color: Theme.of(context).colorScheme.secondary);
    } else {
      return Icon(Icons.my_location,
          color: Theme.of(context).colorScheme.primary);
    }
  }

  Future<void> _handleLocationRequest(
      DeliveryFeeNotifier deliveryNotifier, WidgetRef ref) async {
    try {
      _showLocationLoadingSnackBar(ref);

      final success = await deliveryNotifier.getCurrentLocation();

      if (success && deliveryNotifier.customerAddressAr != null) {
        addressController.text = deliveryNotifier.customerAddressAr!;
        _showLocationSuccessSnackBar(deliveryNotifier.customerAddressAr!, ref);
      } else {
        _showLocationErrorSnackBar(deliveryNotifier.error, ref);
      }
    } catch (e) {
      _showLocationErrorSnackBar(
          'Error getting location: ${e.toString()}', ref);
    }
  }

  void _showLocationLoadingSnackBar(WidgetRef ref) {
    SnackBarHelper.info(
      context,
      ref.l((localizations) => localizations.gettingCurrentLocation),
      duration: const Duration(seconds: 2),
    );
  }

  void _showLocationSuccessSnackBar(String address, WidgetRef ref) {
    if (!mounted) return;

    SnackBarHelper.success(
      context,
      ref
          .l((localizations) => localizations.locationFound)
          .replaceAll('{address}', address),
    );
  }

  void _showLocationErrorSnackBar(String? error, WidgetRef ref) {
    if (!mounted) return;

    final errorMessage =
        error ?? ref.l((localizations) => localizations.failedToGetLocation);

    SnackBarHelper.error(context, errorMessage);
  }

  Widget _buildDeliveryInfoCard(
      DeliveryFeeNotifier deliveryNotifier, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_shipping,
                  size: 16, color: Theme.of(context).colorScheme.onSurface),
              const SizedBox(width: 4),
              Text(
                ref.l((localizations) => localizations.deliveryInformation),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildDeliveryInfoRow(
              ref.l((localizations) => localizations.distanceLabel),
              '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km'),
          _buildDeliveryInfoRow(
            ref.l((localizations) => localizations.deliveryFeeLabel),
            deliveryNotifier.formattedDeliveryFee,
            isHighlighted: true,
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInfoRow(String label, String value,
      {bool isHighlighted = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.w500,
            color: isHighlighted
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  _ChecklistItem _buildNameChecklistItem(WidgetRef ref) {
    return _ChecklistItem(
      label: ref.l((localizations) => localizations.enterYourName),
      isComplete: nameController.text.isNotEmpty,
      errorText: _showNameError
          ? ref.l((localizations) => localizations.nameIsRequired)
          : null,
      input: TextFormField(
        controller: nameController,
        decoration: InputDecoration(
          labelText: ref.l((localizations) => localizations.name),
          errorText: _showNameError
              ? ref.l((localizations) => localizations.pleaseEnterYourName)
              : null,
        ),
        onChanged: (val) {
          setState(() => _showNameError = val.isEmpty);
        },
      ),
    );
  }

  _ChecklistItem _buildPhoneChecklistItem(WidgetRef ref) {
    return _ChecklistItem(
      label: ref.l((localizations) => localizations.enterYourPhoneNumber),
      isComplete: phoneController.text.isNotEmpty,
      input: TextFormField(
        controller: phoneController,
        decoration: InputDecoration(
            labelText: ref.l((localizations) => localizations.phoneNumber)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        automaticallyImplyLeading: false,
        title: Text(ref.l((localizations) => localizations.checkOutTitle)),
        elevation: 0,
      ),
      resizeToAvoidBottomInset: true,
      body: Consumer(
        builder: (context, ref, child) {
          final deliveryNotifier = ref.watch(deliveryFeeProvider);
          final screenWidth = MediaQuery.of(context).size.width;
          final isMobile = screenWidth < 600;
          final outerPadding = EdgeInsets.symmetric(
            horizontal: isMobile ? 8 : 20,
            vertical: isMobile ? 8 : 16,
          );
          final cardPadding = EdgeInsets.symmetric(
            horizontal: isMobile ? 10 : 20,
            vertical: isMobile ? 12 : 20,
          );
          final buttonPadding = EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 50,
          );

          return Center(
            child: Padding(
              padding: outerPadding,
              child: SizedBox(
                width: isMobile ? double.infinity : 700,
                child: CloudCard(
                  child: SingleChildScrollView(
                    padding: cardPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Product Step
                        Text(ref.l((localizations) => localizations.products),
                            style: headingMedium),
                        const SizedBox(height: 8),
                        Consumer(
                          builder: (context, ref, child) {
                            final cartItems = ref.watch(cartCheckoutProvider);
                            if (cartItems.isNotEmpty) {
                              return const CartProductWidget();
                            } else {
                              return const ProductWidget();
                            }
                          },
                        ),

                        Text(ref.l((localizations) => localizations.confirm),
                            style: headingMedium),
                        const SizedBox(height: 8),
                        _buildConfirmStep(deliveryNotifier, ref),
                        const SizedBox(height: 16),
                        Padding(
                          padding: buttonPadding,
                          child: CloudButton(
                            width: 150,
                            isPrimary: true,
                            name: ref.l(
                                (localizations) => localizations.confirmOrder),
                            onPressed: () => _handleOrderConfirmation(ref),
                          ),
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
    );
  }

  Widget _buildConfirmStep(
      DeliveryFeeNotifier deliveryNotifier, WidgetRef ref) {
    final cartItems = ref.watch(cartCheckoutProvider);
    final directCheckoutItem = ref.watch(directCheckoutProvider);

    // Calculate product subtotal
    double subtotal = 0.0;
    if (cartItems.isNotEmpty) {
      // Calculate total from cart items
      for (var item in cartItems) {
        final priceValue = item['productPrice'] ?? item['price'];
        final price = double.tryParse(priceValue?.toString() ?? '0') ?? 0.0;
        final quantity = int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
        subtotal += price * quantity;
      }
    } else {
      final priceValue =
          directCheckoutItem?['productPrice'] ?? directCheckoutItem?['price'];
      if (priceValue is num) {
        subtotal = priceValue.toDouble();
      } else {
        subtotal = double.tryParse(priceValue?.toString() ?? '0') ?? 0.0;
      }
    }

    // Only add delivery fee if address is provided
    double deliveryFee = 0.0;
    if (deliveryNotifier.customerAddressAr != null ||
        deliveryNotifier.customerAddressInput != null) {
      deliveryFee = deliveryNotifier.deliveryFee;
    }

    final totalAmount = subtotal + deliveryFee;

    // Order summary
    String orderSummary;
    if (cartItems.isNotEmpty) {
      final itemCount = cartItems.fold<int>(
        0,
        (sum, item) =>
            sum + (int.tryParse(item['quantity']?.toString() ?? '1') ?? 1),
      );
      orderSummary = ref
          .l((localizations) => localizations.itemsOrder)
          .replaceAll('{count}', '1')
          .replaceAll('{itemCount}', '$itemCount');
    } else {
      orderSummary = ref.l((localizations) => localizations.singleItemOrder);
    }

    // Checklist items
    final List<_ChecklistItem> checklist = [
      _buildNameChecklistItem(ref),
      _buildPhoneChecklistItem(ref),
      _ChecklistItem(
        label: ref.l((localizations) => localizations.enterYourDeliveryAddress),
        isComplete:
            (deliveryNotifier.customerAddressAr ?? addressController.text)
                .isNotEmpty,
        input: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: addressController,
              decoration: InputDecoration(
                hintText: ref.l(
                    (localizations) => localizations.enterYourCompleteAddress),
                prefixIcon: const Icon(Icons.location_on),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (deliveryNotifier.isLoading)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: Padding(
                          padding: EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    else ...[
                      // Clear button
                      if (deliveryNotifier.customerAddressAr != null ||
                          addressController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            addressController.clear();
                            deliveryNotifier.clearLocation();
                          },
                          tooltip: ref
                              .l((localizations) => localizations.clearAddress),
                        ),
                      // Location button
                      IconButton(
                        icon: _buildLocationIcon(deliveryNotifier),
                        onPressed: () =>
                            _handleLocationRequest(deliveryNotifier, ref),
                        tooltip: ref.l((localizations) =>
                            localizations.useCurrentLocation),
                      ),
                    ],
                  ],
                ),
                errorText: deliveryNotifier.error,
              ),
              maxLines: 2,
              validator: (value) {
                if (value?.isEmpty ?? true)
                  return ref.l(
                      (localizations) => localizations.pleaseEnterYourAddress);
                if (deliveryNotifier.error != null)
                  return deliveryNotifier.error;
                return null;
              },
              onChanged: (address) {
                // Clear any previous errors when user starts typing
                if (deliveryNotifier.error != null) {
                  deliveryNotifier.clearLocation();
                }

                // If user manually types an address, clear the auto-detected location
                if (address.isNotEmpty &&
                    address != deliveryNotifier.customerAddressAr) {
                  deliveryNotifier.clearLocation();
                }

                // Debounce address search
                if (_debounce?.isActive ?? false) _debounce!.cancel();
                _debounce = Timer(const Duration(milliseconds: 800), () async {
                  if (address.isNotEmpty && address.length > 3) {
                    await deliveryNotifier.setCustomerAddressBySearch(address);
                  }
                });
              },
            ),
            // Show delivery fee information
            if (deliveryNotifier.customerAddressAr != null ||
                deliveryNotifier.distanceKm > 0)
              _buildDeliveryInfoCard(deliveryNotifier, ref),
          ],
        ),
      ),
      _ChecklistItem(
        label: orderSummary,
        isComplete: true,
        input: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(Icons.shopping_bag,
                  color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 8),
              Text(orderSummary,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
      _ChecklistItem(
        label: ref
            .l((localizations) => localizations.totalAmountEGP)
            .replaceAll('{amount}', totalAmount.toStringAsFixed(2)),
        isComplete: true,
        input: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Icon(Icons.payment,
                  color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 8),
              Text(
                  ref
                      .l((localizations) => localizations.totalAmountEGP)
                      .replaceAll('{amount}', totalAmount.toStringAsFixed(2)),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            ref.l(
                (localizations) => localizations.pleaseCompleteFollowingSteps),
            style: headingMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 8),
        ...checklist.map((item) => _ChecklistTile(item: item)),
        const SizedBox(height: 16),
        Text(ref.l((localizations) => localizations.orderSummary),
            style: headingMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface)),
        const Divider(),

        // Product subtotal
        _buildSummaryRow(
          context,
          cartItems.isNotEmpty
              ? 'Subtotal (${cartItems.length} items)'
              : ref.l((localizations) => localizations.productPrice),
          '${subtotal.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp)}',
        ),

        // Delivery fee (only show if address is provided)
        if (deliveryNotifier.customerAddressAr != null ||
            deliveryNotifier.customerAddressInput != null) ...[
          _buildSummaryRow(
            context,
            ref.l((localizations) => localizations.deliveryFee),
            deliveryNotifier.formattedDeliveryFee
                .replaceAll('EGP', ref.l((localizations) => localizations.egp)),
          ),
          _buildSummaryRow(
            context,
            ref.l((localizations) => localizations.distance),
            '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km',
          ),
        ] else ...[
          _buildSummaryRow(
            context,
            ref.l((localizations) => localizations.deliveryFee),
            'Add address to calculate',
          ),
        ],

        const Divider(),
        _buildSummaryRow(
          context,
          ref.l((localizations) => localizations.totalAmount),
          '${totalAmount.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp)}',
          isTotal: true,
        ),
      ],
    );
  }
}

class _ChecklistItem {
  final String label;
  final bool isComplete;
  final String? errorText;
  final Widget input;
  _ChecklistItem({
    required this.label,
    required this.isComplete,
    this.errorText,
    required this.input,
  });
}

class _ChecklistTile extends StatelessWidget {
  final _ChecklistItem item;
  const _ChecklistTile({required this.item});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              item.isComplete
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
              color: item.isComplete
                  ? Theme.of(context).colorScheme.secondary
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(item.label,
                style: TextStyle(
                  color: item.isComplete
                      ? Theme.of(context).colorScheme.secondary
                      : Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w500,
                )),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 28.0, top: 4, bottom: 8),
          child: item.input,
        ),
        if (item.errorText != null)
          Padding(
            padding: const EdgeInsets.only(left: 28.0, bottom: 8),
            child: Text(
              item.errorText!,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.error, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

Widget _buildSummaryRow(BuildContext context, String label, String value,
    {bool isTotal = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: isTotal
                ? headingMedium.copyWith(
                    color: Theme.of(context).colorScheme.onSurface)
                : bodyMedium.copyWith(
                    color: Theme.of(context).colorScheme.onSurface)),
        Text(
          value,
          style: isTotal
              ? headingMedium.copyWith(
                  color: Theme.of(context).colorScheme.primary)
              : bodyLarge.copyWith(
                  color: Theme.of(context).colorScheme.onSurface),
        ),
      ],
    ),
  );
}
