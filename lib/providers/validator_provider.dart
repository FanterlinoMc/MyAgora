import 'package:flutter/foundation.dart';

class ValidatorProvider with ChangeNotifier {
  // Validation state
  final Map<String, bool> _validationState = {
    'name': true,
    'address': true,
    'city': true,
    'email': true,
    'web': true,
    'phone': true,
    'hours': true,
    'productType0': true,
    'productType1': true,
    'productType2': true,
    'productName': true,
    'description': true,
    'price': true,
    'quantity': true,
  };

  // Validation rules
  static const _minLength = 4;
  static const _maxPrice = 999999.99;
  static const _maxQuantity = 9999;
  static final _emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  static final _phoneRegex = RegExp(r'^\+?[\d\s-]{10,}$');
  static final _urlRegex = RegExp(
    r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
  );

  // Getters
  bool get isValid => !_validationState.containsValue(true);
  bool get isNameValid => !_validationState['name']!;
  bool get isAddressValid => !_validationState['address']!;
  bool get isCityValid => !_validationState['city']!;
  bool get isEmailValid => !_validationState['email']!;
  bool get isWebValid => !_validationState['web']!;
  bool get isPhoneValid => !_validationState['phone']!;
  bool get isHoursValid => !_validationState['hours']!;
  bool get isProductType0Valid => !_validationState['productType0']!;
  bool get isProductType1Valid => !_validationState['productType1']!;
  bool get isProductType2Valid => !_validationState['productType2']!;
  bool get isProductNameValid => !_validationState['productName']!;
  bool get isDescriptionValid => !_validationState['description']!;
  bool get isPriceValid => !_validationState['price']!;
  bool get isQuantityValid => !_validationState['quantity']!;

  // Validation methods
  String validateBusinessName(String value) {
    _validationState['name'] = value.length < _minLength;
    return _getMessage(
        'name', 'Business name must be at least $_minLength characters');
  }

  String validateBusinessAddress(String value) {
    _validationState['address'] = value.length < _minLength;
    return _getMessage(
        'address', 'Address must be at least $_minLength characters');
  }

  String validateBusinessCity(String value) {
    _validationState['city'] = value.length < _minLength;
    return _getMessage('city', 'City must be at least $_minLength characters');
  }

  String validateBusinessWeb(String value) {
    _validationState['web'] = !_urlRegex.hasMatch(value);
    return _getMessage('web', 'Please enter a valid website URL');
  }

  String validateBusinessEmail(String value) {
    _validationState['email'] = !_emailRegex.hasMatch(value);
    return _getMessage('email', 'Please enter a valid email address');
  }

  String validateBusinessPhone(String value) {
    _validationState['phone'] = !_phoneRegex.hasMatch(value);
    return _getMessage('phone', 'Please enter a valid phone number');
  }

  String validateWorkingHours(String value) {
    _validationState['hours'] = value.length < _minLength;
    return _getMessage('hours', 'Please enter valid working hours');
  }

  String validateProductType(String value, int index) {
    final key = 'productType$index';
    _validationState[key] = value.length < _minLength;
    return _getMessage(
        key, 'Product type must be at least $_minLength characters');
  }

  String validateProductName(String value) {
    _validationState['productName'] = value.length < _minLength;
    return _getMessage(
        'productName', 'Product name must be at least $_minLength characters');
  }

  String validatePrice(String value) {
    try {
      final price = double.parse(value);
      _validationState['price'] = price <= 0 || price > _maxPrice;
      return _getMessage('price', 'Price must be between 0 and $_maxPrice');
    } catch (e) {
      _validationState['price'] = true;
      return 'Invalid price format';
    }
  }

  String validateDescription(String value) {
    _validationState['description'] = value.length < _minLength;
    return _getMessage(
        'description', 'Description must be at least $_minLength characters');
  }

  String validateQuantity(String value) {
    try {
      final quantity = int.parse(value);
      _validationState['quantity'] = quantity <= 0 || quantity > _maxQuantity;
      return _getMessage(
          'quantity', 'Quantity must be between 0 and $_maxQuantity');
    } catch (e) {
      _validationState['quantity'] = true;
      return 'Invalid quantity format';
    }
  }

  // Helper method
  String _getMessage(String key, String errorMessage) {
    return _validationState[key]! ? errorMessage : '✔';
  }

  // Reset validation state
  void reset() {
    _validationState.updateAll((key, value) => true);
    notifyListeners();
  }
}







