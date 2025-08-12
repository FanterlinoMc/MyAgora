# 🔔 Notification Integration Examples

## 🎯 **How to Integrate Manual Notifications**

Here are examples of how to add notification triggers to your existing app flows:

## 📦 **Order Flow Integration**

### **When a customer places an order:**

```dart
// In your order creation method
Future<void> createOrder(DeliveryModel orderModel, String storeId) async {
  try {
    // Your existing order creation code
    await _db
        .collection("StoreOrder")
        .doc(storeId)
        .collection("StoreOrder")
        .doc(orderModel.orderNumber)
        .set(orderModel.toMap());

    // Add notification trigger
    await NotificationService().triggerNewOrderNotification(
      storeId: storeId,
      customerName: orderModel.customerName ?? 'Customer',
      orderNumber: orderModel.orderNumber,
      totalAmount: orderModel.totalAmount ?? 0.0,
    );

    print('Order created and notification sent!');
  } catch (e) {
    print('Error creating order: $e');
  }
}
```

### **When store updates order status:**

```dart
// In your order status update method
Future<void> updateOrderStatus(String orderId, String newStatus) async {
  try {
    // Your existing status update code
    await _db
        .collection("UserOrder")
        .doc(customerId)
        .collection("UserOrder")
        .doc(orderId)
        .update({'orderStatus': newStatus});

    // Add notification trigger
    await NotificationService().triggerOrderStatusUpdateNotification(
      customerId: customerId,
      orderNumber: orderNumber,
      status: newStatus,
      orderId: orderId,
    );

    print('Order status updated and notification sent!');
  } catch (e) {
    print('Error updating order status: $e');
  }
}
```

## 💬 **Message Flow Integration**

### **When sending a message:**

```dart
// In your message sending method
Future<void> sendMessage(String recipientId, String messageText) async {
  try {
    final sender = FirebaseAuth.instance.currentUser;
    if (sender == null) return;

    // Your existing message sending code
    final messageData = {
      'senderId': sender.uid,
      'message': messageText,
      'timestamp': FieldValue.serverTimestamp(),
    };

    await _db
        .collection("ChatRoom")
        .doc(chatRoomId)
        .collection("Messages")
        .add(messageData);

    // Add notification trigger
    await NotificationService().triggerNewMessageNotification(
      recipientId: recipientId,
      senderId: sender.uid,
      senderName: sender.displayName ?? 'User',
      messageId: messageId,
    );

    print('Message sent and notification triggered!');
  } catch (e) {
    print('Error sending message: $e');
  }
}
```

## 🧪 **Testing Integration**

### **Add test button to any screen:**

```dart
import '../ui/widgets/notification_test_button.dart';

class MyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('My Screen')),
      body: Column(
        children: [
          // Your existing content
          Text('Your content here'),

          // Add test button
          const NotificationTestButton(),

          // Or add custom test buttons
          ElevatedButton(
            onPressed: () async {
              final user = FirebaseAuth.instance.currentUser;
              if (user != null) {
                await NotificationService().triggerTestNotification(user.uid);
              }
            },
            child: Text('Test Notification'),
          ),
        ],
      ),
    );
  }
}
```

## 🔧 **Error Handling**

### **Add proper error handling:**

```dart
Future<void> triggerNotificationWithErrorHandling() async {
  try {
    await NotificationService().triggerTestNotification(userId);
    print('✅ Notification sent successfully');
  } catch (e) {
    print('❌ Error sending notification: $e');
    // Handle error appropriately
    // Maybe show a snackbar or retry
  }
}
```

## 📱 **User Experience**

### **Show loading state:**

```dart
bool _isSendingNotification = false;

Future<void> sendNotificationWithLoading() async {
  setState(() {
    _isSendingNotification = true;
  });

  try {
    await NotificationService().triggerTestNotification(userId);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Notification sent!')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to send notification')),
    );
  } finally {
    setState(() {
      _isSendingNotification = false;
    });
  }
}
```

## 🎯 **Key Points**

1. **Only trigger notifications for real user actions**
2. **Add error handling** for notification failures
3. **Show user feedback** when notifications are sent
4. **Test thoroughly** before deploying to production
5. **Monitor notification delivery** in Firebase Console

## 🚀 **Next Steps**

1. **Add notification triggers** to your existing flows
2. **Test each integration** thoroughly
3. **Monitor notification delivery** in Firebase Console
4. **Add user settings** to enable/disable notifications
5. **Implement notification history** in the app

**The notification system is now ready for integration!** 🎉