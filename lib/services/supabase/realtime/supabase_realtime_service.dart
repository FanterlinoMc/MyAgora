import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../event_bus/app_event_bus.dart';
import '../../../helpers/app_logger.dart';

class SupabaseRealtimeService {
  final SupabaseClient _client;
  final EventBus _eventBus;
  RealtimeChannel? _channel;
  bool _isInitialized = false;
  
  // Status tracking
  final _statusController = StreamController<RealtimeSubscribeStatus>.broadcast();
  Stream<RealtimeSubscribeStatus> get statusStream => _statusController.stream;
  RealtimeSubscribeStatus _currentStatus = RealtimeSubscribeStatus.timedOut;
  RealtimeSubscribeStatus get currentStatus => _currentStatus;

  SupabaseRealtimeService(this._client, this._eventBus);

  /// Start listening to Postgres changes on all enabled tables
  void initialize() {
    if (_isInitialized) {
      AppLogger.debug('Supabase Realtime Bridge already initialized.');
      return;
    }

    AppLogger.info('🚀 Initializing Supabase Realtime Bridge...');
    
    // Unsubscribe from any existing channel first
    _channel?.unsubscribe();

    _channel = _client.channel('public-db-changes');

    // Helper for emitting events
    void handleTableChange(PostgresChangePayload payload) {
      final table = payload.table;
      final record = payload.newRecord.isNotEmpty ? payload.newRecord : payload.oldRecord;
      final id = record['id']?.toString() ?? '';
      
      AppLogger.debug('Realtime change: [$table] ${payload.eventType} for $id');

      // 1. Emit specific semantic events
      switch (table) {
        case 'products':
          if (payload.eventType == PostgresChangeEvent.insert) _eventBus.emit(ProductCreatedEvent(id));
          if (payload.eventType == PostgresChangeEvent.update) _eventBus.emit(ProductUpdatedEvent(id));
          if (payload.eventType == PostgresChangeEvent.delete) _eventBus.emit(ProductDeletedEvent(id));
          break;
        case 'stores':
          if (payload.eventType == PostgresChangeEvent.insert) _eventBus.emit(StoreCreatedEvent(id));
          if (payload.eventType == PostgresChangeEvent.update) _eventBus.emit(StoreUpdatedEvent(id));
          break;
        case 'reviews':
          if (payload.eventType == PostgresChangeEvent.insert) {
            final storeId = record['store_id']?.toString() ?? '';
            if (storeId.isNotEmpty) _eventBus.emit(ReviewCreatedEvent(storeId: storeId, reviewId: id));
          }
          break;
        case 'orders':
          if (payload.eventType == PostgresChangeEvent.insert) {
            _eventBus.emit(OrderCreatedEvent(id, userId: record['user_id']?.toString()));
          } else if (payload.eventType == PostgresChangeEvent.update) {
            _eventBus.emit(OrderUpdatedEvent(id, record['status']?.toString() ?? ''));
          }
          break;
        case 'messages':
          if (payload.eventType == PostgresChangeEvent.insert) {
            final convId = record['conversation_id']?.toString() ?? '';
            if (convId.isNotEmpty) _eventBus.emit(MessageReceivedEvent(convId, id));
          }
          break;
        case 'notifications':
          if (payload.eventType == PostgresChangeEvent.insert) {
            _eventBus.emit(NotificationReceivedEvent(id));
          }
          break;
        case 'posts':
          if (payload.eventType == PostgresChangeEvent.insert) {
            _eventBus.emit(PostCreatedEvent(id, storeId: record['store_id']?.toString()));
          } else if (payload.eventType == PostgresChangeEvent.update) {
            _eventBus.emit(PostUpdatedEvent(id));
          }
          break;
      }

      // 2. ALWAYS emit a generic event for broad invalidation
      _eventBus.emit(GenericTableChangeEvent(table, payload.eventType.name, record));
    }

    // List of core tables to monitor explicitly
    const monitorTables = [
      'products', 'stores', 'reviews', 'orders', 
      'messages', 'notifications', 'posts', 'conversations'
    ];

    for (final table in monitorTables) {
      _channel!.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: handleTableChange,
      );
    }

    // Generic fallback for any other table in public schema
    _channel!.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      callback: (payload) {
        if (!monitorTables.contains(payload.table)) {
          handleTableChange(payload);
        }
      },
    );

    _channel!.subscribe((status, [error]) {
      AppLogger.info('📡 Supabase Realtime Channel Status: $status');
      _currentStatus = status;
      _statusController.add(status);
      
      if (status == RealtimeSubscribeStatus.subscribed) {
        _isInitialized = true;
      } else if (status == RealtimeSubscribeStatus.closed || 
                 status == RealtimeSubscribeStatus.channelError ||
                 status == RealtimeSubscribeStatus.timedOut) {
        _isInitialized = false;
      }
      
      if (error != null) {
        AppLogger.error('❌ Supabase Realtime Error: $error');
      }
    });
  }

  void dispose() {
    AppLogger.info('Stopping Supabase Realtime Bridge...');
    _channel?.unsubscribe();
    _isInitialized = false;
    _statusController.close();
  }
}

/// Provider for the Supabase Realtime Service
final supabaseRealtimeServiceProvider = Provider<SupabaseRealtimeService>((ref) {
  final client = Supabase.instance.client;
  final eventBus = ref.watch(eventBusProvider);
  final service = SupabaseRealtimeService(client, eventBus);
  
  ref.onDispose(() => service.dispose());
  
  return service;
});

/// Provider for the Realtime Subscription Status
final realtimeStatusProvider = StreamProvider<RealtimeSubscribeStatus>((ref) {
  final service = ref.watch(supabaseRealtimeServiceProvider);
  return service.statusStream;
});
