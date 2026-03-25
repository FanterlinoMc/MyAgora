import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../helpers/app_logger.dart';
import '../services/event_bus/app_event_bus.dart';
import '../services/supabase/database/repositories/product_repository.dart';
import '../Models/product.dart';
import 'repository_providers.dart';

class ProductManager extends ChangeNotifier {
  final Ref _ref;
  ProductManager(this._ref);

  String _name = '';
  String _description = '';
  double _price = 0.0;
  int _quantity = 0;
  String _category = '';
  String _photoUrl = '';
  bool _hasOffer = false;
  String _offerText = '';

  String get productType => _category;
  void changeName(String v) { _name = v; notifyListeners(); }
  void changeDescription(String v) { _description = v; notifyListeners(); }
  void changePrice(String v) { _price = double.tryParse(v) ?? 0.0; notifyListeners(); }
  void changeQuantity(String v) { _quantity = int.tryParse(v) ?? 0; notifyListeners(); }
  void changeCategory(String v) { _category = v; notifyListeners(); }
  void changeProductType(String v) { _category = v; notifyListeners(); }
  void uploadPhoto(String v) { _photoUrl = v; notifyListeners(); }
  void setOffer(bool v) { _hasOffer = v; notifyListeners(); }
  void setOfferText(String v) { _offerText = v; notifyListeners(); }
  
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  Future<bool> saveProduct({
    required String storeId,
    required String productType,
    String? storeName,
    String? storePhotoUrl,
    double? lat,
    double? lon,
  }) async {
    if (_isLoading) return false;
    _setLoading(true);
    try {
      final productRepo = _ref.read(productRepositoryProvider);
      final productId = const Uuid().v4();

      final now = DateTime.now();
      final product = ProductModel(
        id: productId,
        storeId: storeId,
        name: _name,
        description: _description,
        price: _price,
        quantity: _quantity,
        category: _category,
        productType: productType,
        photoUrl: _photoUrl,
        storeName: storeName,
        storePhotoUrl: storePhotoUrl,
        latitude: lat,
        longitude: lon,
        hasOffer: _hasOffer,
        offerText: _offerText,
        createdAt: now,
        updatedAt: now,
      );
      
      await productRepo.createProduct(product);
      
      _ref.read(eventBusProvider).emit(ProductCreatedEvent(productId));
      _ref.read(eventBusProvider).success('Product created successfully');
      
      clear();
      return true;
    } catch (e) {
      AppLogger.error('Error saving product: $e');
      _ref.read(eventBusProvider).error('Failed to create product. Check your connection.');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  void clear() {
    _name = '';
    _description = '';
    _price = 0.0;
    _quantity = 0;
    _category = '';
    _photoUrl = '';
    _hasOffer = false;
    _offerText = '';
    notifyListeners();
  }
}

final productPro = ChangeNotifierProvider((ref) => ProductManager(ref));

class ProductTypeManager extends ChangeNotifier {
  final Ref _ref;
  ProductTypeManager(this._ref);

  String _type0 = '';
  String _type1 = '';
  String _type2 = '';
  String _type3 = '';

  void changeProductType0(String v) { _type0 = v; notifyListeners(); }
  void changeProductType1(String v) { _type1 = v; notifyListeners(); }
  void changeProductType2(String v) { _type2 = v; notifyListeners(); }
  void changeProductType3(String v) { _type3 = v; notifyListeners(); }

  bool _isLoading = false;
  bool get isLoading => _isLoading;
  void _setLoading(bool v) { _isLoading = v; notifyListeners(); }

  Future<void> createProductType() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      _ref.read(eventBusProvider).error('Please sign in to update categories');
      return;
    }

    if (_isLoading) return;
    _setLoading(true);

    try {
      final storeRepo = _ref.read(storeRepositoryProvider);
      final stores = await storeRepo.getOwnerStores(userId);
      
      if (stores.isEmpty) {
        _ref.read(eventBusProvider).error('No store found for your account');
        return;
      }

      final store = stores.first;
      final storeId = store.id;
      AppLogger.debug('Saving categories to store $storeId: $_type0, $_type1, $_type2, $_type3');

      final updatedStore = store.copyWith(
        productType0: _type0,
        productType1: _type1,
        productType2: _type2,
        productType3: _type3,
      );

      await storeRepo.updateStore(updatedStore);
      
      _ref.read(eventBusProvider).emit(StoreUpdatedEvent(storeId));
      _ref.read(eventBusProvider).success('Store categories updated');
    } catch (e) {
      AppLogger.error('Error saving categories: $e');
      _ref.read(eventBusProvider).error('Failed to update categories');
    } finally {
      _setLoading(false);
    }
  }
}

final productTypePro = ChangeNotifierProvider((ref) => ProductTypeManager(ref));

class ProductProducttypProvider {
  ProductProducttypProvider._();
  static final instance = ProductProducttypProvider._();
}
