import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'widgets/checkout_payment.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      // floatingActionButton: FloatingActionButton.extended(
      // onPressed: () => _showOrderSummary(context),
      // label: const Text('View Summary'),
      // icon: const Icon(Icons.receipt_long),
      // ),
      body: Consumer(
        builder: (context, ref, child) {
          final deliveryNotifier = ref.watch(deliveryFeeProvider);

          return SingleChildScrollView(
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
                            onPressed: () => _handleNextPanel(1),
                            child: const Text('NEXT: PAYMENT'),
                          ),
                        ),
                      ],
                    ),
                    isExpanded: _isExpanded[1],
                  ),
                  ExpansionPanel(
                    headerBuilder: (context, isExpanded) {
                      return ListTile(
                        title: const Text('Payment'),
                        onTap: () => _handlePanelSnap(2),
                      );
                    },
                    body: Column(
                      children: [
                        const CheckoutPayment(),
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: ElevatedButton(
                            onPressed: () => _handleNextPanel(2),
                            child: const Text('NEXT: CONFIRM'),
                          ),
                        ),
                      ],
                    ),
                    isExpanded: _isExpanded[2],
                  ),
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
                            onPressed: () {
                              // Implement order confirmation logic here
                              print('Proceeding to Confirm/Place Order');
                            },
                            child: const Text('PROCEED TO CONFIRM'),
                          ),
                        ),
                      ],
                    ),
                    isExpanded: _isExpanded[3],
                  ),
                ],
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
              _buildSummaryRow('Name', nameController.text),
              _buildSummaryRow('Phone', phoneController.text),
              _buildSummaryRow('Address',
                  deliveryNotifier.customerAddressAr ?? addressController.text),
              const SizedBox(height: 16),
              Text('Payment Information', style: headingMedium),
              const Divider(),
              _buildSummaryRow(
                'Card',
                '**** **** **** ${cardNumberController.text.isNotEmpty ? cardNumberController.text.substring(cardNumberController.text.length - 4) : ''}',
              ),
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
