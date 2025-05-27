
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/change_notifiiers.dart';

class CheckoutPayment extends ConsumerWidget {
  const CheckoutPayment({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkout = ref.watch(checkoutProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.payment, size: 40, color: Colors.blue),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.payment, size: 40, color: Colors.red),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.payment, size: 40, color: Colors.teal),
            ),
          ],
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: checkout.nameController,
          decoration: const InputDecoration(labelText: 'Card Holder Name'),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter the card holder\'s name';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: checkout.cardNumberController,
          decoration: const InputDecoration(labelText: 'Card Number'),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter your card number';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: checkout.expiryDateController,
                decoration:
                    const InputDecoration(labelText: 'Valid Until (MM/YY)'),
                keyboardType: TextInputType.datetime,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the expiry date';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: checkout.cvcController,
                decoration: const InputDecoration(labelText: 'CVC'),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter the CVC';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Save card data for future payments'),
            Switch(
              value: checkout.saveCardData,
              onChanged: (bool value) => checkout.setSaveCardData(value),
            ),
          ],
        ),
      ],
    );
  }
}
