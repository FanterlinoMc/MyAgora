import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/marketplace/operation_result.dart';

enum CheckoutStep {
  personalInfo,
  deliveryAddress,
  payment,
}

@immutable
class CheckoutState {
  final CheckoutStep currentStep;
  final MarketplaceOperationStatus orderStatus;
  final String? errorMessage;
  final bool isLoading;

  const CheckoutState({
    this.currentStep = CheckoutStep.personalInfo,
    this.orderStatus = MarketplaceOperationStatus.idle,
    this.errorMessage,
    this.isLoading = false,
  });

  CheckoutState copyWith({
    CheckoutStep? currentStep,
    MarketplaceOperationStatus? orderStatus,
    String? errorMessage,
    bool? isLoading,
  }) {
    return CheckoutState(
      currentStep: currentStep ?? this.currentStep,
      orderStatus: orderStatus ?? this.orderStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class CheckoutStateNotifier extends StateNotifier<CheckoutState> {
  CheckoutStateNotifier() : super(const CheckoutState());

  void setStep(CheckoutStep step) {
    state = state.copyWith(currentStep: step);
  }

  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }

  void setOrderStatus(
    MarketplaceOperationStatus status, [
    String? errorMessage,
  ]) {
    state = state.copyWith(
      orderStatus: status,
      errorMessage: errorMessage,
    );
  }

  Future<void> processOrder() async {
    state = state.copyWith(
      isLoading: true,
      orderStatus: MarketplaceOperationStatus.loading,
    );

    try {
    //  1. Validate payment information
      // if (!await _validatePaymentInfo()) {
        // throw Exception('Invalid payment information');
      // }

      //2. Process payment
      // final paymentResult = await _processPayment();
      // if (!paymentResult) {
        // throw Exception('Payment processing failed');
      // }

  //    3. Create order record
      // final orderId = await _createOrderRecord();
      // if (orderId == null) {
        // throw Exception('Failed to create order');
      // }

      //4. Clear cart
      // await _clearCart();

    //  5. Send confirmation email
      // await _sendOrderConfirmation(orderId);
      // 1. Validate payment information
      // 2. Process payment
      // 3. Create order record
      // 4. Clear cart
      // 5. Send confirmation

      await Future.delayed(const Duration(seconds: 2)); // Simulated processing

      state = state.copyWith(
        isLoading: false,
        orderStatus: MarketplaceOperationStatus.success,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        orderStatus: MarketplaceOperationStatus.error,
        errorMessage: e.toString(),
      );
    }
  }
}

final checkoutStateProvider =
    StateNotifierProvider<CheckoutStateNotifier, CheckoutState>((ref) {
  return CheckoutStateNotifier();
});







