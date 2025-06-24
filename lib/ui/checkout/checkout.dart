import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../helpers/change_notifiiers.dart';
import 'widgets/checkout_shipping.dart';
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
  final TextEditingController cardNumberController = TextEditingController();
  final TextEditingController expiryDateController = TextEditingController();
  final TextEditingController cvcController = TextEditingController();
  final bool _saveCardData = false;
  bool _isPlacingOrder = false;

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
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    cardNumberController.dispose();
    expiryDateController.dispose();
    cvcController.dispose();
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
    if (checkout.nameController.text.isEmpty) {
      return 'Please enter your name';
    }
    if (checkout.phoneController.text.isEmpty) {
      return 'Please enter your phone number';
    }
    if ((ref.read(deliveryFeeProvider).customerAddressAr ??
            checkout.addressController.text)
        .isEmpty) {
      return 'Please enter your delivery address';
    }
    if (checkout.cardNumberController.text.isEmpty) {
      return 'Please enter card details';
    }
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
      final checkoutData = await ref.read(getCheckOut.future);
      final checkout = ref.read(checkoutProvider);
      final deliveryFee = ref.read(deliveryFeeProvider);

      if (checkoutData.docs.isEmpty) {
        throw Exception('No checkout data found');
      }

      // Update delivery information
      delivery.changeUserName(checkout.nameController.text);
      delivery.changeUserPhone(checkout.phoneController.text);
      delivery.changeUseraddress(
          deliveryFee.customerAddressAr ?? checkout.addressController.text);
      delivery.changeUserLat(deliveryFee.customerLat);
      delivery.changeUserLgn(deliveryFee.customerLng);

      // Update product information
      delivery.changeName(checkoutData.docs[0]['name']);
      delivery.changePrice(checkoutData.docs[0]['price'].toString());
      delivery.changPhotoUrl(checkoutData.docs[0]['photoUrl']);
      delivery.changeProductId(checkoutData.docs[0]['productId']);
      delivery.changeStoreId(checkoutData.docs[0]['storeId']);
      delivery.changeDescription(checkoutData.docs[0]['description']);
      delivery.changeProductType(checkoutData.docs[0]['productType']);

      // Set store location
      delivery.changeLatitude(checkoutData.docs[0]['lattitude'] ?? 0.0);
      delivery.changeLongitude(checkoutData.docs[0]['longitude'] ?? 0.0);
      delivery.changeCity("Cairo");
      delivery
          .changeStore(checkoutData.docs[0]['storeName'] ?? "Unknown Store");
      delivery.changeStorephotoUrl(checkoutData.docs[0]['storephotoUrl']);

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdaptiveAppBar(
        title: Text('Payment'),
        elevation: 0,
      ),
      // floatingActionButton: FloatingActionButton.extended(
      // onPressed: () => _showOrderSummary(context),
      // label: const Text('View Summary'),
      // icon: const Icon(Icons.receipt_long),
      // ),
      body: Consumer(
        builder: (context, ref, child) {
          final deliveryNotifier = ref.watch(deliveryFeeProvider);
          final smallScreen = MediaQuery.of(context).size.width < 600;

          return Center(
            child: SizedBox(
              height: double.infinity,
              width: smallScreen ? 600 : 600,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ExpansionPanelList(
                    expandedHeaderPadding: EdgeInsets.zero,
                    expansionCallback: (int index, bool isExpanded) {
                      _handlePanelExpansion(index);
                    },
                    children: [
                      ExpansionPanel(
                        headerBuilder: (context, isExpanded) {
                          return ListTile(
                            title: const Text('Product'),
                            onTap: () => _handlePanelSnap(0),
                          );
                        },
                        body: Column(
                          children: [
                            const ProductWidget(),
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: ElevatedButton(
                                onPressed: () => _handleNextPanel(0),
                                child: const Text('NEXT: SHIPPING'),
                              ),
                            ),
                          ],
                        ),
                        isExpanded: _isExpanded[0],
                      ),
                      ExpansionPanel(
                        headerBuilder: (context, isExpanded) {
                          return ListTile(
                            title: const Text('Shipping'),
                            onTap: () => _handlePanelSnap(1),
                          );
                        },
                        body: Column(
                          children: [
                            const CheckoutShipping(),
                            // _buildShippingStep(deliveryNotifier).content,
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: ElevatedButton(
                                onPressed: () => _handleNextPanel(2),
                                child: const Text('NEXT: CONFIRM'),
                              ),
                            ),
                          ],
                        ),
                        isExpanded: _isExpanded[1],
                      ),
                      // ExpansionPanel(
                      // headerBuilder: (context, isExpanded) {
                      // return ListTile(
                      // title: const Text('Payment'),
                      // onTap: () => _handlePanelSnap(2),
                      // );
                      // },
                      // body: Column(
                      // children: [
                      // const CheckoutPayment(),
                      // Padding(
                      // padding: const EdgeInsets.all(16.0),
                      // child: ElevatedButton(
                      // onPressed: () => _handleNextPanel(2),
                      // child: const Text('NEXT: CONFIRM'),
                      // ),
                      // ),
                      // ],
                      // ),
                      // isExpanded: _isExpanded[2],
                      // ),
                      ExpansionPanel(
                        headerBuilder: (context, isExpanded) {
                          return ListTile(
                            title: const Text('Confirm'),
                            onTap: () => _handlePanelSnap(3),
                          );
                        },
                        body: Column(
                          children: [
                            _buildConfirmStep(deliveryNotifier, ref).content,
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: ElevatedButton(
                                onPressed: _isPlacingOrder
                                    ? null
                                    : () => _handleOrderConfirmation(ref),
                                child: _isPlacingOrder
                                    ? const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2),
                                          ),
                                          SizedBox(width: 12),
                                          Text('PLACING ORDER...'),
                                        ],
                                      )
                                    : const Text('PLACE ORDER'),
                              ),
                            ),
                          ],
                        ),
                        isExpanded: _isExpanded[3],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Step _buildConfirmStep(DeliveryFeeNotifier deliveryNotifier, WidgetRef ref) {
    final checkoutData = ref.watch(getCheckOut);
    final totalAmount = checkoutData.when(
      data: (value) => value.docs[0]['price'] + deliveryNotifier.deliveryFee,
      loading: () => 0.0,
      error: (_, __) => 0.0,
    );

    return Step(
      title: const Text('Confirm'),
      content: Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order Summary', style: headingMedium),
              const Divider(),
              checkoutData.when(
                data: (value) => _buildSummaryRow('Product Price',
                    '${value.docs[0]['price'].toStringAsFixed(2)} EGP'),
                loading: () => const CircularProgressIndicator(),
                error: (_, __) => const Text('Error loading product price'),
              ),
              _buildSummaryRow(
                  'Delivery Fee', deliveryNotifier.formattedDeliveryFee),
              _buildSummaryRow('Distance',
                  '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km'),
              const Divider(),
              _buildSummaryRow(
                'Total Amount',
                '${totalAmount.toStringAsFixed(2)} EGP',
                isTotal: true,
              ),
              const SizedBox(height: 16),
              Text('Delivery Information', style: headingMedium),
              const Divider(),
              _buildSummaryRow('Name', nameController.text ?? ""),
              _buildSummaryRow('Phone', phoneController.text),
              _buildSummaryRow('Address',
                  deliveryNotifier.customerAddressAr ?? addressController.text),
              const SizedBox(height: 16),
              Text('Payment Information', style: headingMedium),
              const Divider(),
              // _buildSummaryRow(
              // 'Card',
              // // '**** **** **** ${cardNumberController.text.isNotEmpty ? cardNumberController.text.substring(cardNumberController.text.length - 4) : ''}',
              // ),
            ],
          ),
        ),
      ),
      // isActive: _currentStep == 3,
    );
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
            style: isTotal
                ? headingMedium.copyWith(color: Theme.of(context).primaryColor)
                : bodyLarge,
          ),
        ],
      ),
    );
  }
}
