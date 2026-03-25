import 'package:flutter/foundation.dart';

class ValidatorProvider with ChangeNotifier {
  // Clearer validation state: true = valid, false = invalid.
  final Map<String, bool> _isValid = {
    'name': false,
    'address': false,
    'city': false,
    'email': false,
    'web': false,
    'phone': false,
    'hours': false,
    'productType0': false,
    'productType1': true,
    'productType2': true,
    'productType3': true,
    'productName': false,
    'description': false,
    'price': false,
    'quantity': false,
  };

  // Track whether the user has interacted with a field. Errors are shown
  // only after the field has been touched or when validateAll() is called
  // (e.g. on form submit) to improve UX.
  final Map<String, bool> _touched = {
    'name': false,
    'address': false,
    'city': false,
    'email': false,
    'web': false,
    'phone': false,
    'hours': false,
    'productType0': false,
    'productType1': false,
    'productType2': false,
    'productType3': false,
    'productName': false,
    'description': false,
    'price': false,
    'quantity': false,
  };

  // Hold the last error messages (null when valid)
  final Map<String, String?> _errors = {
    'name': null,
    'address': null,
    'city': null,
    'email': null,
    'web': null,
    'phone': null,
    'hours': null,
    'productType0': null,
    'productType1': null,
    'productType2': null,
    'productType3': null,
    'productName': null,
    'description': null,
    'price': null,
    'quantity': null,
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
  bool get isValid => _isValid.values.every((v) => v == true);
  bool get isNameValid => _isValid['name']!;
  bool get isAddressValid => _isValid['address']!;
  bool get isCityValid => _isValid['city']!;
  bool get isEmailValid => _isValid['email']!;
  bool get isWebValid => _isValid['web']!;
  bool get isPhoneValid => _isValid['phone']!;
  bool get isHoursValid => _isValid['hours']!;
  bool get isProductType0Valid => _isValid['productType0']!;
  bool get isProductType1Valid => _isValid['productType1']!;
  bool get isProductType2Valid => _isValid['productType2']!;
  bool get isProductType3Valid => _isValid['productType3']!;
  bool get isProductNameValid => _isValid['productName']!;
  bool get isDescriptionValid => _isValid['description']!;
  bool get isPriceValid => _isValid['price']!;
  bool get isQuantityValid => _isValid['quantity']!;

  // UI helpers
  // Returns the error message for a field if it should be shown (touched or showAll true)
  String? fieldError(String key, {bool showAll = false}) {
    if (!_errors.containsKey(key)) return null;
    if (_errors[key] == null) return null;
    if (_touched[key] == true || showAll) return _errors[key];
    return null;
  }

  // Validation methods
  String? validateBusinessName(String value) {
    final isValid = value.trim().length >= _minLength;
    _isValid['name'] = isValid;
    _errors['name'] = isValid
        ? null
        : 'Business name must be at least $_minLength characters';
    _touched['name'] = true;
    _safeNotify();
    return _getMessage('name');
  }

  String? validateBusinessAddress(String value) {
    final isValid = value.trim().length >= _minLength;
    _isValid['address'] = isValid;
    _errors['address'] =
        isValid ? null : 'Address must be at least $_minLength characters';
    _touched['address'] = true;
    _safeNotify();
    return _getMessage('address');
  }

  String? validateBusinessCity(String value) {
    final isValid = value.trim().length >= _minLength;
    _isValid['city'] = isValid;
    _errors['city'] =
        isValid ? null : 'City must be at least $_minLength characters';
    _touched['city'] = true;
    _safeNotify();
    return _getMessage('city');
  }

  String? validateBusinessWeb(String value) {
    final isValid = value.trim().isEmpty || _urlRegex.hasMatch(value.trim());
    _isValid['web'] = isValid;
    _errors['web'] = isValid ? null : 'Please enter a valid website URL';
    _touched['web'] = true;
    _safeNotify();
    return _getMessage('web');
  }

  String? validateBusinessEmail(String value) {
    final isValid = value.trim().isEmpty || _emailRegex.hasMatch(value.trim());
    _isValid['email'] = isValid;
    _errors['email'] = isValid ? null : 'Please enter a valid email address';
    _touched['email'] = true;
    _safeNotify();
    return _getMessage('email');
  }

  String? validateBusinessPhone(String value) {
    final isValid = value.trim().isEmpty || _phoneRegex.hasMatch(value.trim());
    _isValid['phone'] = isValid;
    _errors['phone'] = isValid ? null : 'Please enter a valid phone number';
    _touched['phone'] = true;
    _safeNotify();
    return _getMessage('phone');
  }

  String? validateWorkingHours(String value) {
    final isValid = value.trim().length >= _minLength;
    _isValid['hours'] = isValid;
    _errors['hours'] = isValid ? null : 'Please enter valid working hours';
    _touched['hours'] = true;
    _safeNotify();
    return _getMessage('hours');
  }

  String? validateProductType(String value, int index) {
    final key = 'productType$index';
    // index 0 is required (at least 4 chars), others are optional (valid if empty or >= 4 chars)
    final isValid = (index > 0 && value.trim().isEmpty) ||
        value.trim().length >= _minLength;
    _isValid[key] = isValid;
    _errors[key] =
        isValid ? null : 'Product type must be at least $_minLength characters';
    _touched[key] = true;
    _safeNotify();
    return _getMessage(key);
  }

  String? validateProductName(String value) {
    final isValid = value.trim().length >= _minLength;
    _isValid['productName'] = isValid;
    _errors['productName'] =
        isValid ? null : 'Product name must be at least $_minLength characters';
    _touched['productName'] = true;
    _safeNotify();
    return _getMessage('productName');
  }

  String? validatePrice(String value) {
    try {
      final price = double.parse(value.trim());
      final isValid = price > 0 && price <= _maxPrice;
      _isValid['price'] = isValid;
      _errors['price'] =
          isValid ? null : 'Price must be between 0 and $_maxPrice';
      _touched['price'] = true;
      _safeNotify();
      return _getMessage('price');
    } catch (e) {
      _isValid['price'] = false;
      _errors['price'] = 'Invalid price format';
      _touched['price'] = true;
      _safeNotify();
      return _getMessage('price');
    }
  }

  String? validateDescription(String value) {
    final isValid = value.trim().length >= _minLength;
    _isValid['description'] = isValid;
    _errors['description'] =
        isValid ? null : 'Description must be at least $_minLength characters';
    _touched['description'] = true;
    _safeNotify();
    return _getMessage('description');
  }

  String? validateQuantity(String value) {
    try {
      final quantity = int.parse(value.trim());
      final isValid = quantity > 0 && quantity <= _maxQuantity;
      _isValid['quantity'] = isValid;
      _errors['quantity'] =
          isValid ? null : 'Quantity must be between 0 and $_maxQuantity';
      _touched['quantity'] = true;
      _safeNotify();
      return _getMessage('quantity');
    } catch (e) {
      _isValid['quantity'] = false;
      _errors['quantity'] = 'Invalid quantity format';
      _touched['quantity'] = true;
      _safeNotify();
      return _getMessage('quantity');
    }
  }

  // Helper method: return either the error message (if invalid) or the
  // checkmark. We only show the error message when the field is touched.
  String? _getMessage(String key) {
    final valid = _isValid[key] ?? false;
    final error = _errors[key];
    if (valid) return null;
    // show error only if touched
    if (_touched[key] == true) return error ?? 'Invalid';
    return null;
  }

  // Safe notification to avoid "Tried to modify a provider while the widget tree was building"
  void _safeNotify() {
    Future.microtask(() => notifyListeners());
  }

  // Force-validate all fields (useful on submit). Returns whether the form
  // is valid after validation and notifies listeners so the UI shows errors.
  bool validateAll(Map<String, String> currentValues) {
    // currentValues should contain keys for fields; call relevant validators
    validateBusinessName(currentValues['name'] ?? '');
    validateBusinessAddress(currentValues['address'] ?? '');
    validateBusinessCity(currentValues['city'] ?? '');
    validateBusinessEmail(currentValues['email'] ?? '');
    validateBusinessWeb(currentValues['web'] ?? '');
    validateBusinessPhone(currentValues['phone'] ?? '');
    validateWorkingHours(currentValues['hours'] ?? '');
    validateProductName(currentValues['productName'] ?? '');
    validateDescription(currentValues['description'] ?? '');
    validatePrice(currentValues['price'] ?? '');
    validateQuantity(currentValues['quantity'] ?? '');

    // mark all as touched
    _touched.updateAll((key, value) => true);
    _safeNotify();
    return isValid;
  }

  // Reset validation state
  void reset() {
    _isValid.updateAll((key, value) => false);
    _touched.updateAll((key, value) => false);
    _errors.updateAll((key, value) => null);
    _safeNotify();
  }
}
