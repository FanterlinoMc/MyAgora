import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../Widgets/text-styles.dart';
import '../../../providers/checkout_provider.dart';
import '../../../providers/delivery_fee.dart';





class MapDialog extends StatefulWidget {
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
  _MapDialogState createState() => _MapDialogState();
}

class _MapDialogState extends State<MapDialog> {
  LatLng? _selectedLocation;
  String _selectedAddress = '';

  @override
  void initState() {
    super.initState();
    _selectedLocation = LatLng(
      widget.deliveryNotifier.customerLat,
      widget.deliveryNotifier.customerLng,
    );
    _getAddressFromLatLng(_selectedLocation!);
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
        setState(() {
          _selectedAddress =
              '${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}';
        });
      }
    } catch (e) {
      print('Error getting address: $e');
      setState(() {
        _selectedAddress = 'Address not found';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Delivery Location'),
      content: SizedBox(
        width: MediaQuery.of(context).size.width,
        height: MediaQuery.of(context).size.height,
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: GoogleMap(
                key: widget.mapKey,
                initialCameraPosition: CameraPosition(
                  target: _selectedLocation ??
                      LatLng(
                        widget.deliveryNotifier.customerLat,
                        widget.deliveryNotifier.customerLng,
                      ),
                  zoom: 17,
                ),
                markers: {
                  Marker(
                    markerId: const MarkerId('selectedLocation'),
                    position: _selectedLocation ??
                        LatLng(
                          widget.deliveryNotifier.customerLat,
                          widget.deliveryNotifier.customerLng,
                        ),
                    infoWindow: const InfoWindow(title: 'Selected Location'),
                  ),
                  Marker(
                    markerId: const MarkerId('store'),
                    position: LatLng(
                      widget.deliveryNotifier.storeLat,
                      widget.deliveryNotifier.storeLng,
                    ),
                    infoWindow: const InfoWindow(title: 'Store Location'),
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
              style: bodyMedium,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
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
          child: const Text('Update Address'),
        ),
      ],
    );
  }
}



























































