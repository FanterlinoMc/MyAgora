import 'dart:async';

import 'package:clowdstores/Widgets/text_styles.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Data/fire_store_streams.dart';
import '../../Data/firestore_service.dart';
import '../../Data/local_notification_service.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/button.dart';
import '../../Widgets/card.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/responsive.dart';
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
    // Setup initial store location when checkout page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ref = ProviderScope.containerOf(context);
      ref.read(getCheckOut.future).then((value) {
        if (value.docs.isNotEmpty) {
          ref.read(deliveryFeeProvider.notifier).setStoreLocation(
                value.docs[0]['lattitude'] ?? 0.0,
                value.docs[0]['longitude'] ?? 0.0,
              );
        }
      });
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
    if (nameController.text.isEmpty) {
      return ref.l((localizations) => localizations.pleaseEnterYourName);
    }
    if (phoneController.text.isEmpty) {
      return ref.l((localizations) => localizations.pleaseEnterYourPhoneNumber);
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
    final userId = uid ?? '';
    if (userId.isEmpty) {
      return ref.l((localizations) => localizations.userNotAuthenticated);
    }
    return null;
  }

  void _showErrorSnackBar(String message, {WidgetRef? ref}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: ref?.l((localizations) => localizations.ok) ?? 'OK',
          onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
          textColor: Colors.white,
        ),
      ),
    );
  }

  void _showSuccessDialog(
      String orderNumber, int itemCount, double totalAmount, WidgetRef ref) {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(
            ref.l((localizations) => localizations.orderPlacedSuccessfully)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.check_circle_outline,
                size: 48, color: Colors.green),
            const SizedBox(height: 16),
            Text('Order #$orderNumber placed successfully!'),
            const SizedBox(height: 8),
            Text(
                '$itemCount ${itemCount == 1 ? ref.l((localizations) => localizations.item) : ref.l((localizations) => localizations.items)}'),
            const SizedBox(height: 8),
            Text('Total Amount: ${totalAmount.toStringAsFixed(2)} EGP'),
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

    setState(() => _isPlacingOrder = true);

    try {
      final cartItems = ref.watch(cartCheckoutProvider);

      if (cartItems.isNotEmpty) {
        await _processMultiProductOrder(ref, cartItems);
      } else {
        await _handleSingleProductOrder(ref);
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

  Future<void> _handleSingleProductOrder(WidgetRef ref) async {
    final checkoutData = await ref.watch(getCheckOut.future);
    if (checkoutData.docs.isEmpty) {
      throw Exception(
          ref.l((localizations) => localizations.noCheckoutDataFound));
    }

    final productData = checkoutData.docs[0];
    final authError = await _validateUserAuthentication(ref);
    if (authError != null) {
      _showErrorSnackBar(
        authError,
      );
      return;
    }

    // Check for duplicate order
    final firestoreService = FirestoreService();
    final exists = await firestoreService.orderExists(
      userId: uid!,
      storeId: productData['storeId'] ?? '',
      productId: productData['productId'] ?? '',
    );

    if (exists) {
      _showErrorSnackBar('You have already placed an order for this product.');
      return;
    }

    await _processSingleProductOrder(ref, productData.data());
  }

  Future<void> _processSingleProductOrder(
      WidgetRef ref, Map<String, dynamic> productData) async {
    final delivery = ref.read(getDelivery);
    final checkout = ref.read(checkoutProvider);
    final deliveryFee = ref.read(deliveryFeeProvider);

    // Update delivery information
    _updateDeliveryInfo(delivery, checkout, deliveryFee);
    _updateProductInfo(delivery, productData);

    final success = await delivery.placeOrder(storeId: productData['storeId']);

    if (success) {
      await _sendOrderNotification(productData, delivery);
      final totalAmount = double.tryParse(delivery.price) ?? 0.0;
      _showSuccessDialog(delivery.orderNumber, 1, totalAmount, ref);
    } else {
      _showErrorSnackBar('Failed to place order. Please try again.');
    }
  }

  void _updateDeliveryInfo(
      dynamic delivery, dynamic checkout, dynamic deliveryFee) {
    delivery.changeUserName(checkout.nameController.text);
    delivery.changeUserPhone(checkout.phoneController.text);
    delivery.changeUseraddress(
        deliveryFee.customerAddressAr ?? checkout.addressController.text);
    delivery.changeUserLat(deliveryFee.customerLat);
    delivery.changeUserLgn(deliveryFee.customerLng);
    delivery.changeOrderStatus('Pending');
    delivery.changeUserName(nameController.text);
    delivery.changeUserPhone(phoneController.text);
  }

  void _updateProductInfo(dynamic delivery, dynamic productData) {
    delivery.changeName(productData['name'] ?? '');
    delivery.changePrice((productData['price'] ?? 0.0));
    delivery.changPhotoUrl(productData['photoUrl'] ?? '');
    delivery.changeProductId(productData['productId'] ?? '');
    delivery.changeStoreId(productData['storeId'] ?? '');
    delivery.changeDescription(productData['description'] ?? '');
    delivery.changeProductType(productData['productType'] ?? '');
    delivery.changeLatitude(productData['lattitude'] ?? 0.0);
    delivery.changeLongitude(productData['longitude'] ?? 0.0);
    delivery.changeCity('Cairo');
    delivery.changeStore(productData['storeName'] ?? 'Unknown Store');
    delivery.changeStorephotoUrl(productData['storephotoUrl'] ?? '');
  }

  Future<void> _sendOrderNotification(
      Map<String, dynamic> productData, dynamic delivery) async {
    try {
      final notificationService = LocalNotificationService();
      await notificationService.triggerNewOrderNotification(
        storeId: productData['storeId'],
        customerName: nameController.text,
        orderNumber: delivery.orderNumber,
        totalAmount: double.tryParse(delivery.price) ?? 0.0,
      );
    } catch (e) {
      AppLogger.debug('Error sending order notification: $e');
    }
  }

  // Future<void> _handleMultiProductOrder(
  // WidgetRef ref, List<Map<String, dynamic>> cartItems) async {
  // final authError = await _validateUserAuthentication();
  // if (authError != null) {
  // _showErrorSnackBar(authError);
  // return;
  // }

  // final validProducts = await _getValidProducts(cartItems);
  // if (validProducts.isEmpty) {
  // _showErrorSnackBar(
  // 'All products in your cart have already been ordered.');
  // return;
  // }

  // await _processMultiProductOrder(ref, validProducts);
  // }

  // Future<List<Map<String, dynamic>>> _getValidProducts(
  // List<Map<String, dynamic>> cartItems) async {
  // final firestoreService = FirestoreService();
  // final productIds =
  // cartItems.map((item) => item['productId']?.toString() ?? '').toList();
  // final existingProducts =
  // await firestoreService.getExistingProductOrders(uid!, productIds);
//
  // return cartItems.where((item) {
  // final productId = item['productId']?.toString() ?? '';
  // return !existingProducts.contains(productId);
  // }).toList();
  // }

  Future<void> _processMultiProductOrder(
      WidgetRef ref, List<Map<String, dynamic>> validProducts) async {
    final delivery = ref.read(getDelivery);
    final checkout = ref.read(checkoutProvider);
    final deliveryFee = ref.read(deliveryFeeProvider);
    final sharedOrderNumber = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

    // Update delivery information
    _updateDeliveryInfo(delivery, checkout, deliveryFee);
    //   _updateProductInfo(delivery, validProducts);

    final totalAmount = _calculateTotalAmount(validProducts);

    try {
      final success = await delivery.placeMultipleOrders(
        userId: uid!,
        sharedOrderNumber: sharedOrderNumber,
        products: validProducts,
      );

      if (success) {
        ref.read(cartCheckoutProvider.notifier).clearCartItems();
        _showSuccessDialog(
            sharedOrderNumber, validProducts.length, totalAmount, ref);
      } else {
        _showErrorSnackBar('Failed to place order. Please try again.');
      }
    } catch (e) {
      AppLogger.debug('Error placing multi-order: $e');
      _showErrorSnackBar('Error placing order. Please try again.');
    }
  }

  double _calculateTotalAmount(List<Map<String, dynamic>> products) {
    return products.fold(0.0, (sum, item) {
      final price = double.tryParse(item['productPrice']?.toString() ??
              item['price']?.toString() ??
              '0') ??
          0.0;
      return sum + price;
    });
  }

  Widget _buildLocationIcon(DeliveryFeeNotifier deliveryNotifier) {
    if (deliveryNotifier.error != null) {
      return const Icon(Icons.error, color: Colors.red);
    } else if (deliveryNotifier.customerAddressAr != null) {
      return const Icon(Icons.check_circle, color: Colors.green);
    } else {
      return const Icon(Icons.my_location);
    }
  }

  Future<void> _handleLocationRequest(
      DeliveryFeeNotifier deliveryNotifier) async {
    try {
      _showLocationLoadingSnackBar();

      final success = await deliveryNotifier.getCurrentLocation();

      if (success && deliveryNotifier.customerAddressAr != null) {
        addressController.text = deliveryNotifier.customerAddressAr!;
        _showLocationSuccessSnackBar(deliveryNotifier.customerAddressAr!);
      } else {
        _showLocationErrorSnackBar(deliveryNotifier.error);
      }
    } catch (e) {
      _showLocationErrorSnackBar('Error getting location: ${e.toString()}');
    }
  }

  void _showLocationLoadingSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Text('Getting your current location...'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showLocationSuccessSnackBar(String address) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text('Location found: $address')),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showLocationErrorSnackBar(String? error) {
    if (!mounted) return;

    final errorMessage =
        error ?? 'Failed to get location. Please enter address manually.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(errorMessage)),
          ],
        ),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'OK',
          onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
          textColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildDeliveryInfoCard(DeliveryFeeNotifier deliveryNotifier) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping, size: 16, color: Colors.blue),
              const SizedBox(width: 4),
              Text(
                'Delivery Information',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _buildDeliveryInfoRow('Distance:',
              '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km'),
          _buildDeliveryInfoRow(
            'Delivery Fee:',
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
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.w500,
            color: isHighlighted ? Colors.blue[700] : null,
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
      appBar: const AdaptiveAppBar(
        title: Text('CheckOut'),
        elevation: 0,
      ),
      resizeToAvoidBottomInset: true,
      body: Consumer(
        builder: (context, ref, child) {
          final deliveryNotifier = ref.watch(deliveryFeeProvider);
          final screenWidth = MediaQuery.of(context).size.width;
          final isMobile = screenWidth < 600;
          final contentWidth = isMobile ? double.infinity : 500.0;

          return Center(
            child: CloudCard(
              // height: double.infinity,
              // width: isMobile ? double.infinity : 600,
              child: SingleChildScrollView(
                padding: ResponsiveHelper.responsivePadding(context,
                    small: 6, large: 16),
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
                      padding: const EdgeInsets.only(left: 50, right: 50),
                      child: CloudButton(
                        width: 150,
                        isPrimary: true,
                        name: ref
                            .l((localizations) => localizations.confirmOrder),
                        onPressed: () => _handleOrderConfirmation(ref),
                      ),
                    ),
                  ],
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
    final checkoutData = ref.watch(getCheckOut);
    final cartItems = ref.watch(cartCheckoutProvider);

    double totalAmount = 0.0;
    if (cartItems.isNotEmpty) {
      // Calculate total from cart items
      for (var item in cartItems) {
        final price = double.tryParse(item['productPrice']?.toString() ??
                item['price']?.toString() ??
                '0') ??
            0.0;
        totalAmount += price;
      }
    } else {
      // Use single product checkout
      totalAmount = checkoutData.when(
        data: (value) => value.docs.isNotEmpty ? value.docs[0]['price'] : 0.0,
        loading: () => 0.0,
        error: (_, __) => 0.0,
      );
    }

    totalAmount += deliveryNotifier.deliveryFee;

    // Order summary
    String orderSummary;
    if (cartItems.isNotEmpty) {
      orderSummary = '1 order with ${cartItems.length} items';
    } else {
      orderSummary = '1 order with 1 item';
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
                            _handleLocationRequest(deliveryNotifier),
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
              _buildDeliveryInfoCard(deliveryNotifier),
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
              const Icon(Icons.shopping_bag, color: Colors.green),
              const SizedBox(width: 8),
              Text(orderSummary,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
      _ChecklistItem(
        label: 'Total Amount: ${totalAmount.toStringAsFixed(2)} EGP',
        isComplete: true,
        input: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.payment, color: Colors.green),
              const SizedBox(width: 8),
              Text('Total Amount: ${totalAmount.toStringAsFixed(2)} EGP',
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
            style: headingMedium),
        const SizedBox(height: 8),
        ...checklist.map((item) => _ChecklistTile(item: item)),
        const SizedBox(height: 16),
        Text(ref.l((localizations) => localizations.orderSummary),
            style: headingMedium),
        const Divider(),
        checkoutData.when(
          data: (value) => _buildSummaryRow(
              ref.l((localizations) => localizations.productPrice),
              '${value.docs[0]['price'].toStringAsFixed(2)} EGP'),
          loading: () => const CircularProgressIndicator(),
          error: (_, __) => const Text('Error loading product price'),
        ),
        _buildSummaryRow(ref.l((localizations) => localizations.deliveryFee),
            deliveryNotifier.formattedDeliveryFee),
        _buildSummaryRow(ref.l((localizations) => localizations.distance),
            '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km'),
        const Divider(),
        _buildSummaryRow(
          ref.l((localizations) => localizations.totalAmount),
          '${totalAmount.toStringAsFixed(2)} EGP',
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
              color: item.isComplete ? Colors.green : Colors.grey,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(item.label,
                style: TextStyle(
                  color: item.isComplete ? Colors.green : Colors.black,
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
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: isTotal ? headingMedium : bodyMedium),
        Text(
          value,
          style:
              isTotal ? headingMedium.copyWith(color: primaryColor) : bodyLarge,
        ),
      ],
    ),
  );
}
