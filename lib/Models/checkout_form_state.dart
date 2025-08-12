import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final checkoutFormProvider =
    StateNotifierProvider<CheckoutFormNotifier, CheckoutFormState>((ref) {
  return CheckoutFormNotifier();
});

class CheckoutFormState {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController cardNumberController;
  final TextEditingController expiryDateController;
  final TextEditingController cvcController;
  final bool saveCardData;
  final Map<String, String?> errors;

  CheckoutFormState({
    TextEditingController? nameController,
    TextEditingController? phoneController,
    TextEditingController? addressController,
    TextEditingController? cardNumberController,
    TextEditingController? expiryDateController,
    TextEditingController? cvcController,
    this.saveCardData = false,
    this.errors = const {},
  })  : nameController = nameController ?? TextEditingController(),
        phoneController = phoneController ?? TextEditingController(),
        addressController = addressController ?? TextEditingController(),
        cardNumberController = cardNumberController ?? TextEditingController(),
        expiryDateController = expiryDateController ?? TextEditingController(),
        cvcController = cvcController ?? TextEditingController();

  CheckoutFormState copyWith({
    bool? saveCardData,
    Map<String, String?>? errors,
  }) {
    return CheckoutFormState(
      nameController: nameController,
      phoneController: phoneController,
      addressController: addressController,
      cardNumberController: cardNumberController,
      expiryDateController: expiryDateController,
      cvcController: cvcController,
      saveCardData: saveCardData ?? this.saveCardData,
      errors: errors ?? this.errors,
    );
  }

  String? getError(String field) => errors[field];

  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    cardNumberController.dispose();
    expiryDateController.dispose();
    cvcController.dispose();
  }

  bool get isPersonalInfoComplete =>
      nameController.text.isNotEmpty &&
      phoneController.text.isNotEmpty &&
      errors['name'] == null &&
      errors['phone'] == null;

  bool get isPaymentInfoComplete =>
      cardNumberController.text.isNotEmpty &&
      expiryDateController.text.isNotEmpty &&
      cvcController.text.isNotEmpty &&
      errors['cardNumber'] == null &&
      errors['expiryDate'] == null &&
      errors['cvc'] == null;

  bool get canPlaceOrder =>
      isPersonalInfoComplete &&
      addressController.text.isNotEmpty &&
      errors['address'] == null &&
      isPaymentInfoComplete;
}

class CheckoutFormNotifier extends StateNotifier<CheckoutFormState> {
  CheckoutFormNotifier() : super(CheckoutFormState());

  void setSaveCardData(bool value) {
    state = state.copyWith(saveCardData: value);
  }

  bool validateName() {
    final name = state.nameController.text.trim();
    if (name.isEmpty) {
      _setError('name', 'Name is required');
      return false;
    }
    _setError('name', null);
    return true;
  }

  bool validatePhone() {
    final phone = state.phoneController.text.trim();
    if (phone.isEmpty) {
      _setError('phone', 'Phone number is required');
      return false;
    }
    if (!RegExp(r'^\+?[\d\s-]{10,}$').hasMatch(phone)) {
      _setError('phone', 'Invalid phone number');
      return false;
    }
    _setError('phone', null);
    return true;
  }

  bool validateAddress() {
    final address = state.addressController.text.trim();
    if (address.isEmpty) {
      _setError('address', 'Address is required');
      return false;
    }
    _setError('address', null);
    return true;
  }

  bool validateCard() {
    final card = state.cardNumberController.text.replaceAll(RegExp(r'\s'), '');
    if (card.isEmpty) {
      _setError('cardNumber', 'Card number is required');
      return false;
    }
    if (!RegExp(r'^\d{16}$').hasMatch(card)) {
      _setError('cardNumber', 'Invalid card number');
      return false;
    }
    _setError('cardNumber', null);
    return true;
  }

  bool validateExpiry() {
    final expiry = state.expiryDateController.text;
    if (expiry.isEmpty) {
      _setError('expiryDate', 'Expiry date is required');
      return false;
    }
    if (!RegExp(r'^\d{2}/\d{2}$').hasMatch(expiry)) {
      _setError('expiryDate', 'Invalid expiry date');
      return false;
    }
    // Add validation for date not in past
    _setError('expiryDate', null);
    return true;
  }

  bool validateCVC() {
    final cvc = state.cvcController.text;
    if (cvc.isEmpty) {
      _setError('cvc', 'CVC is required');
      return false;
    }
    if (!RegExp(r'^\d{3,4}$').hasMatch(cvc)) {
      _setError('cvc', 'Invalid CVC');
      return false;
    }
    _setError('cvc', null);
    return true;
  }

  bool validateAll() {
    final nameValid = validateName();
    final phoneValid = validatePhone();
    final addressValid = validateAddress();
    final cardValid = validateCard();
    final expiryValid = validateExpiry();
    final cvcValid = validateCVC();
    return nameValid &&
        phoneValid &&
        addressValid &&
        cardValid &&
        expiryValid &&
        cvcValid;
  }

  void _setError(String field, String? error) {
    final errors = Map<String, String?>.from(state.errors);
    errors[field] = error;
    state = state.copyWith(errors: errors);
  }
}







