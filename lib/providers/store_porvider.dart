import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_dynamic_links/firebase_dynamic_links.dart';
import 'package:flutter/foundation.dart';
import 'package:location/location.dart';

import '../Data/fire_store_streams.dart';
import '../Data/firestore_service.dart';
import '../Models/store.dart';
import '../helpers/app_logger.dart';
import '../helpers/change_notifiiers.dart';

final FirestoreService firestoreService = FirestoreService();

class StoreProvider extends ChangeNotifier {
  // Throttling mechanism for notifications
  Timer? _notificationThrottler;
  StreamSubscription<LocationData>? _locationSubscription;
  bool _isUpdatingLocation = false;
  static const Duration _notificationThrottle = Duration(milliseconds: 100);

  // Cache values
  double progress = 0.0;
  String _businessName = '';
  String _city = '';
  String _categories = '';
  String _businessPhone = '';
  String _businessEmail = '';
  String _businesaddress = '';

  String _workingHours = '';
  String? _photoUrl;
  late Timestamp onCreated;
  double _longitude = 0.0;
  double _latitude = 0.0;
  double _liveLongitude = 31.2740701;
  double _liveLatitude = 29.9712422;

  // Throttled notify listeners
  void _notifyListenersThrottled() {
    _notificationThrottler?.cancel();
    _notificationThrottler = Timer(_notificationThrottle, notifyListeners);
  }

  // Getters with null safety
  String get businessName => _businessName;
  String get city => _city;
  String get categories => _categories;
  String get businessPhone => _businessPhone;
  String get businessEmail => _businessEmail;
  String get businesaddress => _businesaddress;

  String get workingHours => _workingHours;
  String? get photoUrl => _photoUrl;
  double get longitude => _longitude;
  double get latitude => _latitude;
  double get liveLongitude => _liveLongitude;
  double get liveLatitude => _liveLatitude;

  // Optimized setters with value checking
  void changeBusinessName(String value) {
    if (_businessName != value) {
      _businessName = value;
      _notifyListenersThrottled();
    }
  }

  void changeCity(String value) {
    if (_city != value) {
      _city = value;
      _notifyListenersThrottled();
    }
  }

  void cahangeBusinessAdress(String value) {
    if (_businesaddress != value) {
      _businesaddress = value;
      _notifyListenersThrottled();
    }
  }

  void changeCategorise(String value) {
    if (_categories != value) {
      _categories = value;
      _notifyListenersThrottled();
    }
  }

  void changeBusinessPhone(String value) {
    if (_businessPhone != value) {
      _businessPhone = value;
      _notifyListenersThrottled();
    }
  }

  void changeBusinessEmail(String value) {
    if (_businessEmail != value) {
      _businessEmail = value;
      _notifyListenersThrottled();
    }
  }

  void changeWorkingHours(String value) {
    if (_workingHours != value) {
      _workingHours = value;
      _notifyListenersThrottled();
    }
  }

  void upoadPhoto(String value) {
    if (_photoUrl != value) {
      _photoUrl = value;
      _notifyListenersThrottled();
    }
  }

  // Optimized location handling
  Future<bool> getLocationPro() async {
    dynamic liveLocationData;
    if (_isUpdatingLocation) return false;
    _isUpdatingLocation = true;

    try {
      Location location = Location();

      // Special handling for web platform
      if (kIsWeb) {
        try {
          // Get initial location with a timeout
          final locationData = await location.getLocation().timeout(
                const Duration(seconds: 10),
                onTimeout: () =>
                    throw TimeoutException('Location request timed out'),
              );

          if (locationData.latitude != null && locationData.longitude != null) {
            _updateLocation(locationData.latitude!, locationData.longitude!);
            return true;
          }
          return false;
        } catch (e) {
          AppLogger.debug('Web location error: $e');
          return false;
        }
      }

      // Mobile platform handling
      bool serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) {
          AppLogger.debug('Location services are disabled');
          return false;
        }
      }

      PermissionStatus permission = await location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await location.requestPermission();
        if (permission != PermissionStatus.granted) {
          AppLogger.debug('Location permissions are denied');
          return false;
        }
      }

      // Get initial location with timeout
      final locationData = await location.getLocation().timeout(
            const Duration(seconds: 10),
            onTimeout: () =>
                throw TimeoutException('Location request timed out'),
          );
      //locationData = await location.getLocation();
      liveLocationData = location.onLocationChanged.listen((event) {
        _liveLatitude = event.latitude!;
        _liveLongitude = event.longitude!;
      });

      _longitude = locationData.longitude!;
      _latitude = locationData.latitude!;
      notifyListeners();

      if (locationData.latitude != null && locationData.longitude != null) {
        _updateLocation(locationData.latitude!, locationData.longitude!);
      }

      // Setup location change subscription with error handling
      _locationSubscription?.cancel();
      _locationSubscription = location.onLocationChanged
          .handleError((error) {
            AppLogger.debug('Location subscription error: $error');
            _locationSubscription?.cancel();
          })
          .timeout(
            const Duration(seconds: 5),
            onTimeout: (sink) => sink.addError('Location update timed out'),
          )
          .listen(
            (LocationData event) {
              if (event.latitude != null && event.longitude != null) {
                _updateLocation(event.latitude!, event.longitude!);
              }
            },
            onError: (error) {
              AppLogger.debug('Location listen error: $error');
            },
          );

      return true;
    } catch (e) {
      AppLogger.debug('Location error: $e');
      return false;
    } finally {
      _isUpdatingLocation = false;
    }
  }

  void _updateLocation(double lat, double lng) {
    _liveLatitude = lat;
    _liveLongitude = lng;
    _latitude = lat;
    _longitude = lng;
    _notifyListenersThrottled();
  }

  // Optimized dynamic link creation
  Future<Uri?> buildDynamicLinks(
      String title, String image, String docId, String routeName) async {
    try {
      const String url = 'http://clowd.page.link';
      final parameters = DynamicLinkParameters(
        uriPrefix: url,
        link: Uri.parse('$url/?link=https://Myagoraz.com/$routeName/$docId'),
        androidParameters: const AndroidParameters(
          packageName: 'com.dotcoder.dynamic_link_example',
          minimumVersion: 0,
        ),
        socialMetaTagParameters: SocialMetaTagParameters(
          description: '',
          imageUrl: Uri.parse(image),
          title: title,
        ),
      );

      final shortLink = await FirebaseDynamicLinks.instance.buildShortLink(
        parameters,
        shortLinkType: ShortDynamicLinkType.unguessable,
      );

      return shortLink.shortUrl;
    } catch (e) {
      AppLogger.debug('Dynamic link error: $e');
      return null;
    }
  }

  // Enhanced store saving with better error handling and validation
  Future<void> saveUserBusiness() async {
    final currentUid = uid;
    if (currentUid == null) {
      throw Exception('No authenticated user found. Please sign in again.');
    }

    if (_businessName.trim().isEmpty) {
      throw Exception('Business name is required.');
    }

    if (_city.trim().isEmpty) {
      throw Exception('City is required.');
    }

    // Default to 'shopping' if categories is empty, as it's a required field in Firestore
    if (_categories.trim().isEmpty) {
      _categories = 'shopping';
    }

    try {
      final newStore = StoreModel(
        userId: currentUid,
        businessName: _businessName.trim(),
        city: _city.trim(),
        categories: _categories.trim(),
        businessPhone: _businessPhone.trim(),
        businesaddress: _businesaddress.trim(),
        workingHours: _workingHours.trim(),
        photoUrl: _photoUrl ?? '',
        businessEmail: _businessEmail.trim(),
        onCreated: Timestamp.now(),
        longitude: _longitude,
        latitude: _latitude,
      );

      AppLogger.debug('Saving store to Firestore for UID: $currentUid');
      await firestoreService.saveStore(newStore);
    } catch (e) {
      AppLogger.debug('Store save error exception: $e');
      throw Exception('Failed to save to database: ${e.toString()}');
    }
  }

  @override
  void dispose() {
    _notificationThrottler?.cancel();
    _locationSubscription?.cancel();
    super.dispose();
  }
}
