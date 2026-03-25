import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../helpers/app_logger.dart';
import '../services/supabase/database/repositories/order_repository.dart';

/// Delivery-related state management using Supabase repositories
class DeliveryProvider extends Notifier<Map<String, dynamic>> {
  final OrderRepository _orderRepository = OrderRepository();

  @override
  Map<String, dynamic> build() {
    AppLogger.debug('DeliveryProvider initialized');
    return {};
  }

  /// Process delivery order
  Future<bool> processDelivery({
    required String orderId,
    required String storeId,
    required String userId,
  }) async {
    try {
      AppLogger.debug('Processing delivery for order: $orderId');
      final existing = await _orderRepository.getDeliveryByOrderId(orderId);
      Map<String, dynamic> delivery;
      if (existing == null) {
        delivery = await _orderRepository.createDelivery(
          deliveryId: const Uuid().v4(),
          orderId: orderId,
          driverId: userId,
          notes: 'Assigned from store $storeId',
        );
      } else {
        await _orderRepository.updateDeliveryStatus(
          deliveryId: existing['id']?.toString() ?? '',
          newStatus: 'assigned',
        );
        delivery = {
          ...existing,
          'status': 'assigned',
          'store_id': storeId,
          'driver_id': userId,
        };
      }

      state = {
        ...delivery,
        'orderId': orderId,
        'storeId': storeId,
        'userId': userId,
        'status': delivery['status']?.toString() ?? 'assigned',
      };
      return true;
    } catch (e) {
      AppLogger.error('Failed to process delivery: $e');
      return false;
    }
  }

  /// Update delivery status
  Future<bool> updateDeliveryStatus(String orderId, String status) async {
    try {
      AppLogger.debug('Updating delivery status: $orderId -> $status');
      final existing = await _orderRepository.getDeliveryByOrderId(orderId);
      final deliveryId = existing?['id']?.toString();
      if (deliveryId == null || deliveryId.isEmpty) {
        AppLogger.warning('No delivery record found for order $orderId');
        return false;
      }

      await _orderRepository.updateDeliveryStatus(
        deliveryId: deliveryId,
        newStatus: status,
      );
      state = {
        ...?existing,
        'orderId': orderId,
        'status': status,
      };
      return true;
    } catch (e) {
      AppLogger.error('Failed to update delivery status: $e');
      return false;
    }
  }

  /// Get delivery details
  Map<String, dynamic> getDeliveryStatus(String orderId) {
    if (state['orderId']?.toString() == orderId) {
      return state;
    }
    return {};
  }
}

final deliveryProvider =
    NotifierProvider<DeliveryProvider, Map<String, dynamic>>(
  () => DeliveryProvider(),
);
