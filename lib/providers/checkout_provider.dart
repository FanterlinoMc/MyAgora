import 'package:flutter/material.dart';

import '../helpers/app_logger.dart';
import '../services/supabase/database/repositories/order_repository.dart';
import '../services/supabase/supabase_client.dart';

/// Checkout-related state management using Supabase
class CheckoutProvider extends ChangeNotifier {
  final OrderRepository _orderRepository = OrderRepository();

  // Form Controllers
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final cardNumberController = TextEditingController();
  final expiryDateController = TextEditingController();
  final cvcController = TextEditingController();

  // State variables
  bool saveCardData = false;
  String selectedAddress = '';
  List<bool> expansionStates = [true, false, false, false];
  String? error;
  bool isLoading = false;

  void setSaveCardData(bool value) {
    saveCardData = value;
    notifyListeners();
  }

  void handlePanelExpansion(int index) {
    for (int i = 0; i < expansionStates.length; i++) {
      expansionStates[i] = i == index;
    }
    notifyListeners();
  }

  void setError(String? errorMessage) {
    error = errorMessage;
    notifyListeners();
  }

  void setLoading(bool value) {
    isLoading = value;
    notifyListeners();
  }

  /// Validate user authentication
  bool validateUserAuthentication() {
    final userId = SupabaseClientManager().userId;
    if (userId == null || userId.isEmpty) {
      setError('User not authenticated');
      return false;
    }
    return true;
  }

  /// Process checkout
  Future<bool> processCheckout({
    required String orderId,
    required double totalAmount,
    required String address,
  }) async {
    try {
      setLoading(true);
      setError(null);

      if (!validateUserAuthentication()) {
        return false;
      }

      if (orderId.trim().isEmpty) {
        setError('Order information is missing');
        return false;
      }

      if (totalAmount <= 0) {
        setError('Order total must be greater than zero');
        return false;
      }

      if (address.trim().isEmpty) {
        setError('Delivery address is required');
        return false;
      }

      AppLogger.debug(
          'Processing checkout for order: $orderId, amount: $totalAmount');

      final existingOrder = await _orderRepository.getOrderById(orderId);
      if (existingOrder == null) {
        setError('Order not found');
        return false;
      }

      await _orderRepository.updateOrderDelivery(
        orderId: orderId,
        deliveryAddress: address.trim(),
      );

      final currentStatus = existingOrder['status']?.toString().toLowerCase();
      if (currentStatus == null ||
          currentStatus.isEmpty ||
          currentStatus == 'draft') {
        await _orderRepository.updateOrderStatus(
          orderId: orderId,
          newStatus: 'pending',
        );
      }

      setLoading(false);
      return true;
    } catch (e) {
      AppLogger.error('Checkout failed: $e');
      setError('Checkout failed: ${e.toString()}');
      setLoading(false);
      return false;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    cardNumberController.dispose();
    expiryDateController.dispose();
    cvcController.dispose();
    super.dispose();
  }
}
