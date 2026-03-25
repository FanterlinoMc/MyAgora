import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/app_logger.dart';
import 'operation_result.dart';

typedef RetryHandler = Future<MarketplaceOperationResult<Map<String, dynamic>?>>
    Function(Map<String, dynamic> payload);

class QueuedMarketplaceWrite {
  final String type;
  final String idempotencyKey;
  final Map<String, dynamic> payload;
  final int attempts;
  final DateTime nextAttemptAt;

  const QueuedMarketplaceWrite({
    required this.type,
    required this.idempotencyKey,
    required this.payload,
    required this.attempts,
    required this.nextAttemptAt,
  });

  factory QueuedMarketplaceWrite.fromMap(Map<String, dynamic> map) {
    return QueuedMarketplaceWrite(
      type: map['type']?.toString() ?? '',
      idempotencyKey: map['idempotency_key']?.toString() ?? '',
      payload: Map<String, dynamic>.from(
        map['payload'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      attempts: (map['attempts'] as num?)?.toInt() ?? 0,
      nextAttemptAt: DateTime.tryParse(map['next_attempt_at']?.toString() ?? '')
              ?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }

  QueuedMarketplaceWrite copyWith({
    int? attempts,
    DateTime? nextAttemptAt,
  }) {
    return QueuedMarketplaceWrite(
      type: type,
      idempotencyKey: idempotencyKey,
      payload: payload,
      attempts: attempts ?? this.attempts,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'idempotency_key': idempotencyKey,
      'payload': payload,
      'attempts': attempts,
      'next_attempt_at': nextAttemptAt.toUtc().toIso8601String(),
    };
  }
}

class MarketplaceRetryQueueService {
  MarketplaceRetryQueueService._();

  static final MarketplaceRetryQueueService instance =
      MarketplaceRetryQueueService._();

  static const _storageKey = 'marketplace_retry_queue_v1';
  final Map<String, RetryHandler> _handlers = <String, RetryHandler>{};
  bool _initialized = false;
  SharedPreferences? _prefs;

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    _prefs = await SharedPreferences.getInstance();
    _initialized = true;
  }

  Future<void> registerHandler(String type, RetryHandler handler) async {
    await initialize();
    _handlers[type] = handler;
  }

  Future<void> enqueue(QueuedMarketplaceWrite operation) async {
    await initialize();
    final queue = await _readQueue();
    final deduped = queue
        .where((item) => item.idempotencyKey != operation.idempotencyKey)
        .toList()
      ..add(operation);
    await _writeQueue(deduped);
    AppLogger.warning(
      'Queued marketplace operation ${operation.type} (${operation.idempotencyKey}) for retry.',
    );
  }

  Future<void> processPending() async {
    await initialize();
    final queue = await _readQueue();
    if (queue.isEmpty) {
      return;
    }

    final now = DateTime.now().toUtc();
    final updatedQueue = <QueuedMarketplaceWrite>[];

    for (final operation in queue) {
      if (operation.nextAttemptAt.isAfter(now)) {
        updatedQueue.add(operation);
        continue;
      }

      final handler = _handlers[operation.type];
      if (handler == null) {
        updatedQueue.add(operation);
        continue;
      }

      try {
        final result = await handler(operation.payload);
        if (result.success) {
          AppLogger.info(
            'Retried marketplace operation ${operation.type} (${operation.idempotencyKey}) successfully.',
          );
          continue;
        }
      } catch (error, stackTrace) {
        AppLogger.warning(
          'Retry for marketplace operation ${operation.idempotencyKey} failed.',
          error,
          stackTrace,
        );
      }

      final nextAttempts = operation.attempts + 1;
      final nextDelaySeconds = 1 << (nextAttempts > 6 ? 6 : nextAttempts);
      updatedQueue.add(
        operation.copyWith(
          attempts: nextAttempts,
          nextAttemptAt: now.add(Duration(seconds: nextDelaySeconds)),
        ),
      );
    }

    await _writeQueue(updatedQueue);
  }

  Future<List<QueuedMarketplaceWrite>> _readQueue() async {
    final rawQueue = _prefs?.getStringList(_storageKey) ?? const <String>[];
    return rawQueue
        .map((item) => QueuedMarketplaceWrite.fromMap(
              jsonDecode(item) as Map<String, dynamic>,
            ))
        .toList();
  }

  Future<void> _writeQueue(List<QueuedMarketplaceWrite> queue) async {
    await _prefs?.setStringList(
      _storageKey,
      queue.map((item) => jsonEncode(item.toMap())).toList(),
    );
  }
}
