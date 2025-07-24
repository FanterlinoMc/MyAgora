import 'dart:async';

import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Data/firestore_service.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/button.dart';
import '../../Widgets/card.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/responsive.dart';
import 'widgets/product_widget.dart';

class CheckOut extends StatefulWidget {
  const CheckOut({super.key});

  @override
  _CheckOutState createState() => _CheckOutState();
}

class _CheckOutState extends State<CheckOut> {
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

  void _handlePanelExpansion(int index) {
    setState(() {
      for (int i = 0; i < _isExpanded.length; i++) {
        _isExpanded[i] = i == index;
      }
    });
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

  void _handleNextPanel(int currentIndex) {
    if (currentIndex < _isExpanded.length - 1) {
      _handlePanelSnap(currentIndex + 1);
    }
  }

  String? _validateFields(WidgetRef ref) {
    final checkout = ref.read(checkoutProvider);
    if (nameController.text.isEmpty) {
      return 'Please enter your name';
    }
    if (phoneController.text.isEmpty) {
      return 'Please enter your phone number';
    }
    if ((ref.read(deliveryFeeProvider).customerAddressAr ??
            addressController.text)
        .isEmpty) {
      return 'Please enter your delivery address';
    }
    // if (cardNumberController.text.isEmpty) {
    // return 'Please enter card details';
    // }
    return null;
  }

  Future<void> _handleOrderConfirmation(WidgetRef ref) async {
    if (_isPlacingOrder) return;

    // Validate fields first
    final validationError = _validateFields(ref);
    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(validationError)),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'OK',
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
            textColor: Colors.white,
          ),
        ),
      );
      return;
    }

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final delivery = ref.read(getDelivery);
      final checkoutData = await ref.watch(getCheckOut.future);
      final checkout = ref.read(checkoutProvider);
      final deliveryFee = ref.read(deliveryFeeProvider);

      if (checkoutData.docs.isEmpty) {
        throw Exception('No checkout data found');
      }

      final productId = checkoutData.docs[0]['productId'] ?? "";
      final storeId = checkoutData.docs[0]['storeId'] ?? "";
      final userId = ref.read(cacheState).uid ?? "";

    ///  Validate IDs before querying Firestore
      // if (userId.isEmpty || storeId.isEmpty || productId.isEmpty) {
        // if (mounted) {
          // ScaffoldMessenger.of(context).showSnackBar(
            // SnackBar(
              // content: const Text('Order information is incomplete. Please try again.'),
              // backgroundColor: Colors.red,
            // ),
          // );
        // }
        // setState(() {
          // _isPlacingOrder = false;
        // });
        // return;
      // }

      // Check for duplicate order in all collections
      final firestoreService = FirestoreService();
      final exists = await firestoreService.orderExists(
        userId: userId,
        storeId: storeId,
        productId: productId,
      );
      if (exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.white),
                  SizedBox(width: 8),
                  Expanded(
                      child: Text(
                          'You have already placed an order for this product.')),
                ],
              ),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
              action: SnackBarAction(
                label: 'OK',
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                },
                textColor: Colors.white,
              ),
            ),
          );
        }
        setState(() {
          _isPlacingOrder = false;
        });
        return;
      }

      // Update delivery information
      delivery.changeUserName(checkout.nameController.text);
      delivery.changeUserPhone(checkout.phoneController.text);
      delivery.changeUseraddress(
          deliveryFee.customerAddressAr ?? checkout.addressController.text);
      delivery.changeUserLat(deliveryFee.customerLat);
      delivery.changeUserLgn(deliveryFee.customerLng);

      // Update product information
      delivery.changeName(checkoutData.docs[0]['name'] ?? "");
      delivery.changePrice((checkoutData.docs[0]['price'] ?? 0.0).toString());
      delivery.changPhotoUrl(checkoutData.docs[0]['photoUrl'] ?? "");
      delivery.changeProductId(checkoutData.docs[0]['productId'] ?? "");
      delivery.changeStoreId(checkoutData.docs[0]['storeId'] ?? "");
      delivery.changeDescription(checkoutData.docs[0]['description'] ?? "");
      delivery.changeProductType(checkoutData.docs[0]['productType'] ?? "");

      // Set store location
      delivery.changeLatitude(checkoutData.docs[0]['lattitude'] ?? 0.0);
      delivery.changeLongitude(checkoutData.docs[0]['longitude'] ?? 0.0);
      delivery.changeCity("Cairo");
      delivery
          .changeStore(checkoutData.docs[0]['storeName'] ?? "Unknown Store");
      delivery.changeStorephotoUrl(checkoutData.docs[0]['storephotoUrl'] ?? "");

      //set customer infotmation
      delivery.changeUserName(nameController.text);
      delivery.changeUserPhone(phoneController.text);

      // Set initial order status
      delivery.changeOrderStatus('Pending');

      final success = await delivery.placeOrder(
        storeId: checkoutData.docs[0]['storeId'],
      );

      if (success) {
        if (mounted) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => AlertDialog(
              title: const Text('Order Placed Successfully'),
              content: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline,
                      size: 48, color: Colors.green),
                  SizedBox(height: 16),
                  Text('Your order has been placed successfully!'),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  },
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        print(e);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.toString().replaceAll('Exception: ', ''),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
              textColor: Colors.white,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  Future<void> _handleAddToCart(WidgetRef ref) async {
    final checkoutData = await ref.watch(getCheckOut.future);
    if (checkoutData.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No product to add to cart.')),
      );
      return;
    }
    final productId = checkoutData.docs[0]['productId'] ?? "";
    final userId = ref.read(cacheState).userId ?? "";
    final firestoreService = FirestoreService();
    final alreadyInCart = await firestoreService.cartContainsProduct(
      userId: userId,
      productId: productId,
    );
    if (alreadyInCart) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This product is already in your cart.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    // ... proceed to add to cart as normal ...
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
                    Text('Product', style: headingMedium),
                    const SizedBox(height: 8),
                    const ProductWidget(),

                    Text('Confirm', style: headingMedium),
                    const SizedBox(height: 8),
                    _buildConfirmStep(deliveryNotifier, ref),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(left: 50, right: 50),
                      child: CloudButton(
                        width: 150,
                        isPrimary: true,
                        name: "Confirm Order",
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

    final totalAmount = checkoutData.when(
      data: (value) => value.docs[0]['price'] + deliveryNotifier.deliveryFee,
      loading: () => 0.0,
      error: (_, __) => 0.0,
    );

    // Checklist items
    final List<_ChecklistItem> checklist = [
      _ChecklistItem(
        label: 'Enter your name',
        isComplete: nameController.text.isNotEmpty,
        errorText: _showNameError ? 'Name is required' : null,
        input: TextFormField(
          controller: nameController,
          decoration: InputDecoration(
            labelText: 'Name',
            errorText: _showNameError ? 'Please enter your fanter' : null,
          ),
          onChanged: (val) {
            setState(() => _showNameError = val.isEmpty);
          },
        ),
      ),
      _ChecklistItem(
        label: 'Enter your phone number',
        isComplete: phoneController.text.isNotEmpty,
        input: TextFormField(
          controller: phoneController,
          decoration: const InputDecoration(labelText: 'Phone Number'),
        ),
      ),
      _ChecklistItem(
        label: 'Enter your delivery address',
        isComplete:
            (deliveryNotifier.customerAddressAr ?? addressController.text)
                .isNotEmpty,
        input: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: addressController,
              decoration: InputDecoration(
                hintText: 'Enter your complete address',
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
                          tooltip: 'Clear address',
                        ),
                      // Location button
                      IconButton(
                        icon: Icon(
                          deliveryNotifier.error != null
                              ? Icons.error
                              : deliveryNotifier.customerAddressAr != null
                                  ? Icons.check_circle
                                  : Icons.my_location,
                          color: deliveryNotifier.error != null
                              ? Colors.red
                              : deliveryNotifier.customerAddressAr != null
                                  ? Colors.green
                                  : null,
                        ),
                        onPressed: () async {
                          try {
                            // Show loading indicator
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Row(
                                  children: [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    ),
                                    SizedBox(width: 8),
                                    Text('Getting your current location...'),
                                  ],
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );

                            // Get current location using the delivery fee provider
                            final success =
                                await deliveryNotifier.getCurrentLocation();

                            if (success &&
                                deliveryNotifier.customerAddressAr != null) {
                              // Auto-fill address field with resolved address
                              addressController.text =
                                  deliveryNotifier.customerAddressAr!;

                              // Show success message
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(Icons.check_circle,
                                            color: Colors.white),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Location found: ${deliveryNotifier.customerAddressAr}',
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: Colors.green,
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              }
                            } else {
                              // Show error message
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(Icons.error_outline,
                                            color: Colors.white),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            deliveryNotifier.error ??
                                                'Failed to get location. Please enter address manually.',
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: Colors.red,
                                    duration: const Duration(seconds: 4),
                                    action: SnackBarAction(
                                      label: 'OK',
                                      onPressed: () {
                                        ScaffoldMessenger.of(context)
                                            .hideCurrentSnackBar();
                                      },
                                      textColor: Colors.white,
                                    ),
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(Icons.error_outline,
                                          color: Colors.white),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Error getting location: ${e.toString()}',
                                        ),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: Colors.red,
                                  duration: const Duration(seconds: 4),
                                ),
                              );
                            }
                          }
                        },
                        tooltip: 'Use current location',
                      ),
                    ],
                  ],
                ),
                errorText: deliveryNotifier.error,
              ),
              maxLines: 2,
              validator: (value) {
                if (value?.isEmpty ?? true) return 'Please enter your address';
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
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.local_shipping,
                            size: 16, color: Colors.blue),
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Distance:',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        Text(
                          '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Delivery Fee:',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                        Text(
                          deliveryNotifier.formattedDeliveryFee,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Please complete the following steps:', style: headingMedium),
        const SizedBox(height: 8),
        ...checklist.map((item) => _ChecklistTile(item: item)),
        const SizedBox(height: 16),
        Text('Order Summary', style: headingMedium),
        const Divider(),
        checkoutData.when(
          data: (value) => _buildSummaryRow('Product Price',
              '${value.docs[0]['price'].toStringAsFixed(2)} EGP'),
          loading: () => const CircularProgressIndicator(),
          error: (_, __) => const Text('Error loading product price'),
        ),
        _buildSummaryRow('Delivery Fee', deliveryNotifier.formattedDeliveryFee),
        _buildSummaryRow(
            'Distance', '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km'),
        const Divider(),
        _buildSummaryRow(
          'Total Amount',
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
