import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Base class for all application events
abstract class AppEvent {
  final DateTime timestamp;
  AppEvent() : timestamp = DateTime.now();
}

// ============================================================================
// Product Events
// ============================================================================

class ProductUpdatedEvent extends AppEvent {
  final String productId;
  ProductUpdatedEvent(this.productId);
}

class ProductCreatedEvent extends AppEvent {
  final String productId;
  ProductCreatedEvent(this.productId);
}

class ProductDeletedEvent extends AppEvent {
  final String productId;
  ProductDeletedEvent(this.productId);
}

// ============================================================================
// Store Events
// ============================================================================

class StoreUpdatedEvent extends AppEvent {
  final String storeId;
  StoreUpdatedEvent(this.storeId);
}

class StoreCreatedEvent extends AppEvent {
  final String storeId;
  StoreCreatedEvent(this.storeId);
}

// ============================================================================
// Order Events
// ============================================================================

class OrderCreatedEvent extends AppEvent {
  final String orderId;
  final String? userId;
  OrderCreatedEvent(this.orderId, {this.userId});
}

class OrderUpdatedEvent extends AppEvent {
  final String orderId;
  final String status;
  OrderUpdatedEvent(this.orderId, this.status);
}

// ============================================================================
// Message & Chat Events
// ============================================================================

class MessageReceivedEvent extends AppEvent {
  final String conversationId;
  final String messageId;
  MessageReceivedEvent(this.conversationId, this.messageId);
}

// ============================================================================
// Notification Events
// ============================================================================

class NotificationReceivedEvent extends AppEvent {
  final String notificationId;
  NotificationReceivedEvent(this.notificationId);
}

// ============================================================================
// Post & Feed Events
// ============================================================================

class PostCreatedEvent extends AppEvent {
  final String postId;
  final String? storeId;
  PostCreatedEvent(this.postId, {this.storeId});
}

class PostUpdatedEvent extends AppEvent {
  final String postId;
  PostUpdatedEvent(this.postId);
}

// ============================================================================
// Generic Events
// ============================================================================

class GenericTableChangeEvent extends AppEvent {
  final String tableName;
  final String eventType;
  final Map<String, dynamic> record;
  GenericTableChangeEvent(this.tableName, this.eventType, this.record);
}

// ============================================================================
// Review Events
// ============================================================================

class ReviewCreatedEvent extends AppEvent {
  final String storeId;
  final String reviewId;
  ReviewCreatedEvent({required this.storeId, required this.reviewId});
}

// ============================================================================
// UI / Notification Events
// ============================================================================

enum NotificationType { success, info, warning, error }

class AppNotificationEvent extends AppEvent {
  final String message;
  final NotificationType type;
  AppNotificationEvent(this.message, {this.type = NotificationType.info});
}

// ============================================================================
// Event Bus
// ============================================================================

class EventBus {
  final _controller = StreamController<AppEvent>.broadcast();

  Stream<AppEvent> get stream => _controller.stream;

  /// Emit a new event to all listeners
  void emit(AppEvent event) {
    _controller.add(event);
  }

  /// Helper to filter events by type
  Stream<T> on<T extends AppEvent>() {
    return stream.where((event) => event is T).cast<T>();
  }

  /// Emit a success notification
  void success(String message) => emit(AppNotificationEvent(message, type: NotificationType.success));

  /// Emit an error notification
  void error(String message) => emit(AppNotificationEvent(message, type: NotificationType.error));

  void dispose() {
    _controller.close();
  }
}

/// Global provider for the EventBus
final eventBusProvider = Provider<EventBus>((ref) {
  final bus = EventBus();
  ref.onDispose(() => bus.dispose());
  return bus;
});
