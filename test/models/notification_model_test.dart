import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myagoraz/Models/notification_model.dart';

void main() {
  test('NotificationModel maps Supabase notification fields', () {
    final model = NotificationModel.fromMap({
      'id': 'notif-1',
      'title': 'New order',
      'body': 'A customer placed an order.',
      'type': 'newOrder',
      'user_id': 'user-1',
      'is_read': false,
      'created_at': '2026-03-20T10:00:00.000Z',
      'data': {
        'order_id': 'order-1',
        'customer_name': 'Alice',
      },
    });

    expect(model.recipientId, 'user-1');
    expect(model.isRead, isFalse);
    expect(model.orderId, 'order-1');
    expect(model.customerName, 'Alice');
    expect(model.createdAt, isA<Timestamp>());
  });
}
