import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import '../../../providers/delivery_fee.dart';

class MapDialog extends ConsumerStatefulWidget {
  final DeliveryFeeNotifier deliveryNotifier;
  final GlobalKey mapKey;
  final Function(double, double, String) onAddressUpdated;

  const MapDialog({
    super.key,
    required this.deliveryNotifier,
    required this.mapKey,
    required this.onAddressUpdated,
  });

  @override
  ConsumerState<MapDialog> createState() => _MapDialogState();
}

class _MapDialogState extends ConsumerState<MapDialog> {
  LatLng? _selectedLocation;
  String _selectedAddress = '';
  bool _isViewReady = false;

  @override
  void initState() {
    super.initState();
    _selectedLocation = LatLng(
      widget.deliveryNotifier.customerLat,
      widget.deliveryNotifier.customerLng,
    );
    // Ensure the platform view is attached before creating the GoogleMap on web
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isViewReady = true;              
        });
      }
    });
  }

  Future<void> _getAddressFromLatLng(LatLng latLng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
        //  localeIdentifier: 'ar_EG',
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        if (mounted) {
          setState(() {
            _selectedAddress =
                '${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}';
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _selectedAddress = ref.l((localizations) =>
                localizations.addressNotFound ?? 'Address not found');
          });
        }
      }
    } catch (e) {
      AppLogger.debug('Error getting address: $e');
      if (mounted) {
        setState(() {
          _selectedAddress = ref.l((localizations) =>
              localizations.addressNotFound ?? 'Address not found');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(ref.l((localizations) =>
          localizations.selectDeliveryLocation ?? 'Select Delivery Location')),
      content: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: !_isViewReady
                  ? const Center(child: CircularProgressIndicator())
                  : GoogleMap(
                      key: widget.mapKey,
                      initialCameraPosition: CameraPosition(
                        target: _selectedLocation ??
                            LatLng(
                              widget.deliveryNotifier.customerLat,
                              widget.deliveryNotifier.customerLng,
                            ),
                        zoom: 17,
                      ),
                      onMapCreated: (GoogleMapController controller) {
                        // Delay address fetching until the map view is created to avoid
                        // web plugin assertions about buildView/controller null.
                        if (_selectedLocation != null) {
                          _getAddressFromLatLng(_selectedLocation!);
                        }
                      },
                      markers: {
                        Marker(
                          markerId: const MarkerId('selectedLocation'),
                          position: _selectedLocation ??
                              LatLng(
                                widget.deliveryNotifier.customerLat,
                                widget.deliveryNotifier.customerLng,
                              ),
                          infoWindow: InfoWindow(
                              title: ref.l((localizations) =>
                                  localizations.selectedLocation ??
                                  'Selected Location')),
                        ),
                        Marker(
                          markerId: const MarkerId('store'),
                          position: LatLng(
                            widget.deliveryNotifier.storeLat,
                            widget.deliveryNotifier.storeLng,
                          ),
                          infoWindow: InfoWindow(
                              title: ref.l((localizations) =>
                                  localizations.storeLocation ??
                                  'Store Location')),
                          icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueGreen,
                          ),
                        ),
                      },
                      onTap: (LatLng latLng) {
                        setState(() {
                          _selectedLocation = latLng;
                        });
                        _getAddressFromLatLng(latLng);
                      },
                    ),
            ),
            const SizedBox(height: 16),
            Text(
              'Selected Address: $_selectedAddress',
              style: bodyMedium.copyWith(
                  color: Theme.of(context).colorScheme.onSurface),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child:
              Text(ref.l((localizations) => localizations.dismiss) ?? 'Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_selectedLocation != null) {
              widget.onAddressUpdated(
                _selectedLocation!.latitude,
                _selectedLocation!.longitude,
                _selectedAddress,
              );
            }
            Navigator.of(context).pop();
          },
          child: Text('Update Address'),
        ),
      ],
    );
  }
}
