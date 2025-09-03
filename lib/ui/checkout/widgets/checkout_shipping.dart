import 'package:clowdstores/Widgets/text_styles.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../store/products/map_dialog.dart';

class CheckoutShipping extends ConsumerWidget {
  const CheckoutShipping({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkout = ref.watch(checkoutProvider);
    final deliveryNotifier = ref.watch(deliveryFeeProvider);
    final mapKey = GlobalKey();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Personal Information Section
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  ref.l((localizations) =>
                      localizations.personalInformation ??
                      'Personal Information'),
                  style: headingMedium),
              const SizedBox(height: 16),
              TextFormField(
                controller: checkout.nameController,
                decoration: InputDecoration(
                  labelText: ref.l(
                      (localizations) => localizations.fullName ?? 'Full Name'),
                  prefixIcon: const Icon(Icons.person),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true)
                    return ref.l((localizations) =>
                        localizations.pleaseEnterYourName ??
                        'Please enter your name');
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: checkout.phoneController,
                decoration: InputDecoration(
                  labelText: ref.l((localizations) =>
                      localizations.phoneNumber ?? 'Phone Number'),
                  prefixIcon: const Icon(Icons.phone),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value?.isEmpty ?? true)
                    return ref.l((localizations) =>
                        localizations.pleaseEnterYourPhoneNumber ??
                        'Please enter your phone number');
                  return null;
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Address Section with Map
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  ref.l((localizations) =>
                      localizations.deliveryAddress ?? 'Delivery Address'),
                  style: headingMedium),
              const SizedBox(height: 16),
              TextFormField(
                controller: checkout.addressController,
                decoration: InputDecoration(
                  hintText: ref.l((localizations) =>
                      localizations.enterYourCompleteAddress ??
                      'Enter your complete address'),
                  prefixIcon: const Icon(Icons.location_on),
                  suffixIcon: deliveryNotifier.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: Padding(
                            padding: EdgeInsets.all(8.0),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.my_location),
                          onPressed: () async {
                            //addressController.clear();
                            // Get current location
                            final position =
                                await Geolocator.getCurrentPosition();
                            deliveryNotifier.setCustomerLocation(
                              position.latitude,
                              position.longitude,
                            );

                            deliveryNotifier.setCustomerLocation(
                              position.latitude,
                              position.longitude,
                            );

                            checkout.addressController.text !=
                                deliveryNotifier.customerAddressAr;
                          },
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                maxLines: 2,
                onChanged: (address) {
                  // You might want to add a debounce here to prevent excessive calls
                  Future.delayed(const Duration(milliseconds: 900), () async {
                    if (address == checkout.addressController.text) {
                      if (address.isNotEmpty) {
                        await deliveryNotifier
                            .setCustomerAddressBySearch(address);
                      }
                    }
                  });
                },
                // if (address.isNotEmpty ) {
                // await deliveryNotifier
                // .setCustomerAddressBySearch(address);
                // }
                // },
                validator: (value) {
                  if (value?.isEmpty ?? true)
                    return ref.l((localizations) =>
                        localizations.pleaseEnterYourAddress ??
                        'Please enter your address');
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Map View Button
              ElevatedButton(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (BuildContext context) {
                      return MapDialog(
                        deliveryNotifier: deliveryNotifier,
                        mapKey: mapKey,
                        onAddressUpdated: (newLat, newLng, newAddress) {
                          checkout.addressController.text = newAddress;
                          deliveryNotifier.setCustomerLocation(newLat, newLng);
                          deliveryNotifier
                              .setCustomerAddressBySearch(newAddress);
                        },
                      );
                    },
                  );
                },
                child: Text(ref.l((localizations) =>
                    localizations.viewOnMap ?? 'View on Map')),
              ),

              // Address Confirmation
              if (deliveryNotifier.customerAddressAr != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Card(
                    color: Theme.of(context)
                        .colorScheme
                        .secondary
                        .withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle,
                                  color:
                                      Theme.of(context).colorScheme.secondary),
                              const SizedBox(width: 8),
                              Text(
                                ref.l((localizations) =>
                                    localizations.confirmedAddress ??
                                    'Confirmed Address'),
                                style: headingMedium.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .secondary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            deliveryNotifier.customerAddressAr!,
                            style: bodyLarge,
                          ),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                  ref.l((localizations) =>
                                      localizations.estimatedDistance ??
                                      'Estimated Distance'),
                                  style: bodyMedium),
                              Text(
                                '${deliveryNotifier.distanceKm.toStringAsFixed(1)} km',
                                style: bodyLarge.copyWith(
                                    fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                  ref.l((localizations) =>
                                      localizations.deliveryFee ??
                                      'Delivery Fee'),
                                  style: bodyMedium),
                              Text(
                                deliveryNotifier.formattedDeliveryFee,
                                style: bodyLarge.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (deliveryNotifier.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Card(
                    color: Theme.of(context)
                        .colorScheme
                        .error
                        .withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline,
                              color: Theme.of(context).colorScheme.error),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              deliveryNotifier.error!,
                              style: bodyMedium.copyWith(
                                  color: Theme.of(context).colorScheme.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// Move MapDialog to a separate file if not already done
// ...existing MapDialog code...
