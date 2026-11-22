import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:location/location.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../Models/opening_hours.dart';
import '../Models/store.dart';
import '../core/utils/store_type_resolver.dart' as resolver;
import '../helpers/app_logger.dart';
import '../services/event_bus/app_event_bus.dart';
import '../services/supabase/supabase_client.dart';
import '../services/supabase/database/repositories/store_repository.dart';
import '../services/supabase/database/repositories/user_repository.dart';

enum StoreLocationResolutionStatus {
  success,
  servicesDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
  error,
}

class StoreLocationResolution {
  final StoreLocationResolutionStatus status;
  final String message;
  final double? latitude;
  final double? longitude;

  const StoreLocationResolution({
    required this.status,
    required this.message,
    this.latitude,
    this.longitude,
  });

  bool get isSuccess => status == StoreLocationResolutionStatus.success;
}

/// What [StoreManager.saveOpeningHours] did with a store's weekly hours.
enum OpeningHoursSaveOutcome {
  /// Written (a value, or null to clear).
  saved,

  /// The database has no `stores.opening_hours` column yet (migration
  /// `20260916_store_opening_hours.sql` not applied). Nothing was saved.
  notMigrated,

  /// Any other failure. Nothing is known to have been saved.
  failed,
}

class StoreSaveResult {
  final StoreModel store;
  final bool created;

  const StoreSaveResult({
    required this.store,
    required this.created,
  });
}

class StoreManager extends ChangeNotifier {
  final Ref _ref;
  final _supabase = SupabaseClientManager();
  final Location _locationService = Location();

  StoreManager(this._ref);

  String _businessName = '';
  String _city = '';
  String _category = '';
  String _businessPhone = '';
  String _businessEmail = '';
  String _businessAddress = '';
  String _workingHours = '';
  String? _photoUrl;
  double _longitude = 0.0;
  double _latitude = 0.0;

  String get businessName => _businessName;
  String get city => _city;
  String get category => _category;
  String get categories => _category; // Alias for backward compatibility
  String get businessPhone => _businessPhone;
  String get businessEmail => _businessEmail;
  String get businessAddress => _businessAddress;
  String get workingHours => _workingHours;
  String? get photoUrl => _photoUrl;
  double get longitude => _longitude;
  double get latitude => _latitude;
  bool get hasValidCoordinates =>
      _latitude.abs() > 0.000001 || _longitude.abs() > 0.000001;

  void changeBusinessName(String value) {
    _businessName = value;
    notifyListeners();
  }

  void changeCity(String value) {
    _city = value;
    notifyListeners();
  }

  void changeBusinessAddress(String value) {
    _businessAddress = value;
    notifyListeners();
  }

  void cahangeBusinessAdress(String v) => changeBusinessAddress(v);

  void changeCategory(String value) {
    _category = value;
    notifyListeners();
  }

  void changeCategories(String value) => changeCategory(value);
  void changeCategorise(String value) => changeCategory(value);

  void changeBusinessPhone(String value) {
    _businessPhone = value;
    notifyListeners();
  }

  void changeBusinessEmail(String value) {
    _businessEmail = value;
    notifyListeners();
  }

  void changeWorkingHours(String value) {
    _workingHours = value;
    notifyListeners();
  }

  void uploadPhoto(String value) {
    _photoUrl = value;
    notifyListeners();
  }

  void upoadPhoto(String value) => uploadPhoto(value);

  void updateLocation(double latitude, double longitude) {
    _latitude = latitude;
    _longitude = longitude;
    notifyListeners();
  }

  Future<bool> getLocationPro() async {
    final result = await resolveCurrentLocation();
    return result.isSuccess;
  }

  Future<bool> getLocation() async {
    final result = await resolveCurrentLocation();
    return result.isSuccess;
  }

  Future<StoreLocationResolution> resolveCurrentLocation({
    bool forceRefresh = false,
    bool allowPermissionRequest = true,
    bool allowServiceActivation = true,
  }) async {
    try {
      if (!forceRefresh && hasValidCoordinates) {
        return StoreLocationResolution(
          status: StoreLocationResolutionStatus.success,
          message: 'Location already captured for this store.',
          latitude: _latitude,
          longitude: _longitude,
        );
      }

      if (kIsWeb) {
        return _resolveCurrentLocationForWeb();
      }

      bool serviceEnabled = await _locationService.serviceEnabled();
      if (!serviceEnabled) {
        if (!allowServiceActivation) {
          return const StoreLocationResolution(
            status: StoreLocationResolutionStatus.servicesDisabled,
            message:
                'Location services are turned off. Turn them on and try again.',
          );
        }

        serviceEnabled = await _locationService.requestService();
        if (!serviceEnabled) {
          return const StoreLocationResolution(
            status: StoreLocationResolutionStatus.servicesDisabled,
            message:
                'Location services are still disabled. Turn them on and retry.',
          );
        }
      }

      PermissionStatus permission = await _locationService.hasPermission();
      if (_isPermissionDenied(permission)) {
        if (!allowPermissionRequest) {
          return const StoreLocationResolution(
            status: StoreLocationResolutionStatus.permissionDenied,
            message:
                'Location permission is required to finish setting up your store.',
          );
        }

        permission = await _locationService.requestPermission();
      }

      if (_isPermissionDeniedForever(permission)) {
        return const StoreLocationResolution(
          status: StoreLocationResolutionStatus.permissionDeniedForever,
          message:
              'Location permission is permanently denied. Open app settings to allow access.',
        );
      }

      if (!_isPermissionGranted(permission)) {
        return const StoreLocationResolution(
          status: StoreLocationResolutionStatus.permissionDenied,
          message:
              'Location permission is required to finish setting up your store.',
        );
      }

      final locationData = await _locationService.getLocation();
      if (locationData.latitude != null && locationData.longitude != null) {
        _latitude = locationData.latitude!;
        _longitude = locationData.longitude!;
        AppLogger.debug('Location updated: $_latitude, $_longitude');
        notifyListeners();
        return StoreLocationResolution(
          status: StoreLocationResolutionStatus.success,
          message: 'Location captured successfully.',
          latitude: _latitude,
          longitude: _longitude,
        );
      }

      return const StoreLocationResolution(
        status: StoreLocationResolutionStatus.unavailable,
        message:
            'We could not determine your location. Please try again in a moment.',
      );
    } catch (e) {
      AppLogger.error('Location error: $e');
      return StoreLocationResolution(
        status: StoreLocationResolutionStatus.error,
        message:
            'We could not determine your location right now. Please try again.',
      );
    }
  }

  Future<StoreLocationResolution> _resolveCurrentLocationForWeb() async {
    try {
      final locationData = await _locationService.getLocation();
      if (locationData.latitude != null && locationData.longitude != null) {
        _latitude = locationData.latitude!;
        _longitude = locationData.longitude!;
        AppLogger.debug('Web location updated: $_latitude, $_longitude');
        notifyListeners();
        return StoreLocationResolution(
          status: StoreLocationResolutionStatus.success,
          message: 'Location captured successfully.',
          latitude: _latitude,
          longitude: _longitude,
        );
      }

      return const StoreLocationResolution(
        status: StoreLocationResolutionStatus.unavailable,
        message:
            'We could not determine your location. Please try again in a moment.',
      );
    } catch (e) {
      final errorMessage = e.toString().toLowerCase();
      AppLogger.error('Web location error: $e');

      if (errorMessage.contains('permission') ||
          errorMessage.contains('denied')) {
        return const StoreLocationResolution(
          status: StoreLocationResolutionStatus.permissionDenied,
          message:
              'Location permission is required to finish setting up your store. Please allow it in your browser and try again.',
        );
      }

      if (errorMessage.contains('secure') ||
          errorMessage.contains('https') ||
          errorMessage.contains('origin')) {
        return const StoreLocationResolution(
          status: StoreLocationResolutionStatus.unavailable,
          message:
              'Location access requires a secure browser context. Open the app over HTTPS or localhost and try again.',
        );
      }

      if (errorMessage.contains('unavailable') ||
          errorMessage.contains('position')) {
        return const StoreLocationResolution(
          status: StoreLocationResolutionStatus.unavailable,
          message:
              'We could not determine your location right now. Please check your device location settings and retry.',
        );
      }

      return const StoreLocationResolution(
        status: StoreLocationResolutionStatus.error,
        message:
            'We could not determine your location right now. Please try again.',
      );
    }
  }

  bool _isPermissionGranted(PermissionStatus permission) {
    final status = permission.toString().split('.').last.toLowerCase();
    return status.startsWith('granted');
  }

  bool _isPermissionDenied(PermissionStatus permission) {
    final status = permission.toString().split('.').last.toLowerCase();
    return status == 'denied';
  }

  bool _isPermissionDeniedForever(PermissionStatus permission) {
    final status = permission.toString().split('.').last.toLowerCase();
    return status.contains('forever');
  }

  Future<bool> saveUserBusiness() async {
    return saveStore();
  }

  Future<bool> saveStore() async {
    try {
      await saveStoreDraft(photoUrl: _photoUrl);
      AppLogger.info('Store saved successfully to Supabase');
      _ref.read(eventBusProvider).success('Store saved successfully');
      return true;
    } catch (e) {
      AppLogger.error('Failed to save store: $e');
      _ref.read(eventBusProvider).error('Failed to save store');
      return false;
    }
  }

  /// Creates the owner's store, or updates the one they have.
  ///
  /// [description] is the form's trimmed description. Null means the form did
  /// not hold the store's description (it was never loaded or typed), so an
  /// update keeps the stored one and a create writes the column's default `''`.
  /// An empty string is a deliberate clear. `stores.description` is
  /// `NOT NULL DEFAULT ''` (20260314_init_schema.sql), so blank is `''`, never
  /// null.
  Future<StoreSaveResult> saveStoreDraft({
    String? photoUrl,
    String? description,
  }) async {
    final userId = _supabase.userId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    if (_businessName.trim().isEmpty) {
      throw Exception('Business name is required');
    }

    if (_city.trim().isEmpty) {
      throw Exception('City is required');
    }

    AppLogger.debug('Saving store draft: $_businessName');

    final userRepository = UserRepository();
    final storeRepository = StoreRepository();

    final currentUser = Supabase.instance.client.auth.currentUser;
    await userRepository.ensureUserExists(userId, email: currentUser?.email);

    final existingStores = await storeRepository.getOwnerStores(userId);

    final resolvedType = resolver.resolveProductType(_category);
    final typeStr =
        resolvedType == resolver.ProductType.delivery ? 'DELIVERY' : 'IN_STORE';

    if (existingStores.isNotEmpty) {
      final existing = existingStores.first;
      AppLogger.info('Updating existing store: ${existing.id}');

      final effectiveLatitude =
          hasValidCoordinates ? _latitude : existing.latitude;
      final effectiveLongitude =
          hasValidCoordinates ? _longitude : existing.longitude;

      // Built on the fetched row, not a fresh `StoreModel`. A fresh model
      // carried the constructor defaults (rating 0, review count 0) and an
      // invented "Store located in <city>" description, and the full-row
      // update wrote all three over the real values. The description is the
      // form's when the form held it (see [description]) and the row's
      // otherwise; rating and review count are the trigger's and `updateStore`
      // does not send them. Groups, id and owner come from the row as before.
      final updatedStore = existing.copyWith(
        ownerId: userId,
        businessName: _businessName,
        description: description ?? existing.description,
        photoUrl: photoUrl ?? _photoUrl ?? existing.photoUrl,
        phone: _businessPhone,
        email: _businessEmail,
        address: _businessAddress,
        city: _city,
        latitude: effectiveLatitude,
        longitude: effectiveLongitude,
        workingHours: _workingHours,
        categories: _category.isNotEmpty ? _category : existing.categories,
        productType: typeStr,
      );

      await storeRepository.updateStore(updatedStore);
      _photoUrl = updatedStore.photoUrl;
      _ref.read(eventBusProvider).emit(StoreUpdatedEvent(existing.id));
      return StoreSaveResult(store: updatedStore, created: false);
    }

    final storeId = const Uuid().v4();
    AppLogger.info('Creating new store: $storeId');

    final newStore = StoreModel(
      id: storeId,
      ownerId: userId,
      businessName: _businessName,
      // No invented category: the form requires one, and a blank store is
      // simply unranked (M-49 removed 'General').
      categories: _category,
      // The owner's own words or nothing: no description is invented, and a
      // blank one is the column's default ''.
      description: description ?? '',
      photoUrl: photoUrl ?? _photoUrl ?? '',
      phone: _businessPhone,
      email: _businessEmail,
      address: _businessAddress,
      city: _city,
      latitude: _latitude,
      longitude: _longitude,
      workingHours: _workingHours,
      productType: typeStr,
    );

    await storeRepository.createStore(newStore);
    _photoUrl = newStore.photoUrl;
    _ref.read(eventBusProvider).emit(StoreCreatedEvent(storeId));
    return StoreSaveResult(store: newStore, created: true);
  }

  /// Writes only `stores.opening_hours` for [storeId]; [hours] null clears
  /// them (the store shows its `working_hours` text again).
  ///
  /// Never throws. The store form calls this after the row is saved or
  /// created, inside a save whose failure handler deletes a store created in
  /// the same attempt, so an hours error must not reach that handler: a
  /// missing column, a refused value or a network error costs the owner the
  /// hours, never the store.
  Future<OpeningHoursSaveOutcome> saveOpeningHours({
    required String storeId,
    required OpeningHours? hours,
  }) async {
    try {
      final written =
          await StoreRepository().updateOpeningHours(storeId, hours);
      if (!written) return OpeningHoursSaveOutcome.notMigrated;
      _ref.read(eventBusProvider).emit(StoreUpdatedEvent(storeId));
      return OpeningHoursSaveOutcome.saved;
    } catch (e) {
      AppLogger.error('Failed to save opening hours: $e');
      return OpeningHoursSaveOutcome.failed;
    }
  }

  /// Writes only `stores.sub_type` for [storeId]; [subTypeId] null clears it
  /// (the only way to clear it: `StoreModel.toMap` omits a null sub-type).
  ///
  /// Never throws, for the reason [saveOpeningHours] gives: the store form
  /// calls this after the row is saved, inside a save whose failure handler
  /// deletes a store created in the same attempt. `false` from the repository
  /// means `stores.sub_type` does not exist yet
  /// (`20261122_store_sub_type.sql` not applied).
  Future<OpeningHoursSaveOutcome> saveSubType({
    required String storeId,
    required String? subTypeId,
  }) async {
    try {
      final written =
          await StoreRepository().updateSubType(storeId, subTypeId);
      if (!written) return OpeningHoursSaveOutcome.notMigrated;
      _ref.read(eventBusProvider).emit(StoreUpdatedEvent(storeId));
      return OpeningHoursSaveOutcome.saved;
    } catch (e) {
      AppLogger.error('Failed to save store sub-type: $e');
      return OpeningHoursSaveOutcome.failed;
    }
  }

  Future<StoreModel> updateStorePhoto({
    required String storeId,
    required String photoUrl,
  }) async {
    final storeRepository = StoreRepository();
    final existing = await storeRepository.getStoreById(storeId);
    if (existing == null) {
      throw Exception('Store not found');
    }

    final updated = existing.copyWith(photoUrl: photoUrl);
    await storeRepository.updateStore(updated);
    _photoUrl = photoUrl;
    _ref.read(eventBusProvider).emit(StoreUpdatedEvent(storeId));
    notifyListeners();
    return updated;
  }

  Future<void> deleteStoreById(String storeId) async {
    if (storeId.isEmpty) return;
    final storeRepository = StoreRepository();
    await storeRepository.deleteStore(storeId);
  }

  Future<List<StoreModel>> getUserStores() async {
    final userId = _supabase.userId;
    if (userId == null) return [];

    try {
      AppLogger.debug('Fetching stores for user: $userId');
      final storeRepository = StoreRepository();
      return await storeRepository.getOwnerStores(userId);
    } catch (e) {
      AppLogger.error('Failed to fetch stores: $e');
      return [];
    }
  }
}

final storeManagerProvider = ChangeNotifierProvider((ref) => StoreManager(ref));
