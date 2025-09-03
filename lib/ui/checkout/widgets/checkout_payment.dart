import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';

class CheckoutPayment extends ConsumerWidget {
  const CheckoutPayment({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkout = ref.watch(checkoutProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.payment,
                  size: 40, color: Theme.of(context).colorScheme.primary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.payment,
                  size: 40, color: Theme.of(context).colorScheme.secondary),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Icon(Icons.payment,
                  size: 40, color: Theme.of(context).colorScheme.tertiary),
            ),
          ],
        ),
        const SizedBox(height: 24),
        TextFormField(
          controller: checkout.nameController,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          decoration: InputDecoration(
            labelText: ref.l((localizations) =>
                localizations.cardHolderName ?? 'Card Holder Name'),
            labelStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            border: OutlineInputBorder(
              borderSide:
                  BorderSide(color: Theme.of(context).colorScheme.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.primary, width: 2),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return ref.l((localizations) =>
                  localizations.pleaseEnterCardHolderName ??
                  'Please enter card holder name');
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: checkout.cardNumberController,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          decoration: InputDecoration(
            labelText: ref.l(
                (localizations) => localizations.cardNumber ?? 'Card Number'),
            labelStyle: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            border: OutlineInputBorder(
              borderSide:
                  BorderSide(color: Theme.of(context).colorScheme.outline),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.primary, width: 2),
            ),
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return ref.l((localizations) =>
                  localizations.pleaseEnterCardNumber ??
                  'Please enter card number');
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
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText: ref.l((localizations) =>
                      localizations.validUntil ?? 'Valid Until'),
                  labelStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.outline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                ),
                keyboardType: TextInputType.datetime,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return ref.l((localizations) =>
                        localizations.pleaseEnterExpiryDate ??
                        'Please enter expiry date');
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: checkout.cvcController,
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: InputDecoration(
                  labelText:
                      ref.l((localizations) => localizations.cvc ?? 'CVC'),
                  labelStyle: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  border: OutlineInputBorder(
                    borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.outline),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return ref.l((localizations) =>
                        localizations.pleaseEnterCvc ?? 'Please enter CVC');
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
            Expanded(
              child: Text(
                ref.l((localizations) =>
                    localizations.saveCardDataForFuturePayments ??
                    'Save card data for future payments'),
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface),
              ),
            ),
            Switch(
              value: checkout.saveCardData,
              onChanged: (bool value) => checkout.setSaveCardData(value),
              activeColor: Theme.of(context).colorScheme.primary,
              activeTrackColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
              inactiveThumbColor:
                  Theme.of(context).colorScheme.onSurfaceVariant,
              inactiveTrackColor: Theme.of(context).colorScheme.surfaceVariant,
            ),
          ],
        ),
      ],
    );
  }
}
