# Supabase Services Quick Reference Guide

This guide provides quick copy-paste examples for using the Supabase services.

## Table of Contents

1. [Initialization](#initialization)
2. [Authentication](#authentication)
3. [User Operations](#user-operations)
4. [Store Operations](#store-operations)
5. [Product Operations](#product-operations)
6. [Order Operations](#order-operations)
7. [Cart Operations](#cart-operations)
8. [Review Operations](#review-operations)
9. [Notifications](#notifications)
10. [File Upload](#file-upload)

---

## Initialization

### In main.dart

```dart
import 'services/supabase/supabase_client.dart';
import 'config/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize ONCE at app startup
  await SupabaseClientManager.initialize(
    supabaseUrl: SupabaseConfig.projectUrl,
    supabaseAnonKey: SupabaseConfig.anonKey,
  );

  // Test connection (optional)
  final isConnected = await SupabaseClientManager().testConnection();
  AppLogger.info('Connected to Supabase: $isConnected');

  runApp(const MyApp());
}
```

### Access the client anywhere

```dart
final clientManager = SupabaseClientManager();
final userId = clientManager.userId;
final user = clientManager.user;
final isAuthenticated = clientManager.isAuthenticated;
```

---

## Authentication

### Sign Up

```dart
final authService = SupabaseAuthService();

try {
  final response = await authService.signUpWithEmail(
    email: 'user@example.com',
    password: 'secure_password_123',
  );

  AppLogger.info('User registered: ${response.user?.id}');
  // Note: Verify email if email confirmation is required
} on AuthException catch (e) {
  AppLogger.error('Sign up error: ${e.message}');
}
```

### Sign In

```dart
final authService = SupabaseAuthService();

try {
  final response = await authService.signInWithEmail(
    email: 'user@example.com',
    password: 'secure_password_123',
  );

  AppLogger.info('Signed in successfully');
  AppLogger.info('Access token: ${response.session?.accessToken}');
} on AuthException catch (e) {
  AppLogger.error('Sign in error: ${e.message}');
}
```

### Sign Out

```dart
final authService = SupabaseAuthService();

await authService.signOut();
AppLogger.info('User signed out');
```

### Reset Password

```dart
final authService = SupabaseAuthService();

await authService.resetPassword(email: 'user@example.com');
AppLogger.info('Password reset email sent');
```

### Listen to Auth Changes

```dart
final authService = SupabaseAuthService();

authService.onAuthStateChange().listen((state) {
  final event = state.event;

  if (event == AuthChangeEvent.signedIn) {
    AppLogger.info('User signed in');
  } else if (event == AuthChangeEvent.signedOut) {
    AppLogger.info('User signed out');
  }
});
```

---

## User Operations

### Create User

```dart
final userRepo = UserRepository();
final authService = SupabaseAuthService();

final user = await userRepo.createUser(
  userId: authService.userId!,
  email: 'user@example.com',
  phone: '+1234567890',
  name: 'John Doe',
  photoUrl: null,
  role: 'customer', // 'customer', 'store_owner', 'admin'
  metadata: {
    'registration_source': 'mobile_app',
    'language_preference': 'en',
  },
);

AppLogger.info('User created: ${user['id']}');
```

### Get Current User

```dart
final userRepo = UserRepository();
final clientManager = SupabaseClientManager();

final userId = clientManager.userId;
if (userId == null) {
  AppLogger.error('User not authenticated');
  return;
}

final user = await userRepo.getUserById(userId);
AppLogger.info('User: ${user?['name']}');
```

### Update User Profile

```dart
final userRepo = UserRepository();

await userRepo.updateUser(
  userId: userId,
  name: 'Jane Doe',
  phone: '+9876543210',
  photoUrl: 'https://example.com/avatar.jpg',
);

AppLogger.info('User updated');
```

### Search Users

```dart
final userRepo = UserRepository();

final results = await userRepo.searchUsers('john');
AppLogger.info('Found ${results.length} users');

for (var user in results) {
  print('${user['name']} - ${user['email']}');
}
```

---

## Store Operations

### Create Store

```dart
final storeRepo = StoreRepository();
final clientManager = SupabaseClientManager();

final store = await storeRepo.createStore(
  storeId: 'store_123',
  ownerId: clientManager.userId!,
  businessName: 'Pizza Palace',
  category: 'Food & Beverages',
  description: 'Best pizza in town',
  photoUrl: 'https://example.com/pizza.jpg',
  phone: '+1234567890',
  email: 'contact@pizzapalace.com',
  latitude: 40.7128,
  longitude: -74.0060,
  city: 'New York',
  address: '123 Broadway',
  productType: 'DELIVERY',
);

AppLogger.info('Store created: ${store['id']}');
```

### Get Store Details

```dart
final storeRepo = StoreRepository();

final store = await storeRepo.getStoreById('store_123');
print('Store: ${store?['business_name']}');
print('Rating: ${store?['rating']}/5.0');
```

### Find Nearby Stores

```dart
final storeRepo = StoreRepository();

final nearbyStores = await storeRepo.getStoresNearby(
  latitude: 40.7128,
  longitude: -74.0060,
  radiusKm: 5.0,
);

AppLogger.info('Found ${nearbyStores.length} nearby stores');
```

### Search Stores

```dart
final storeRepo = StoreRepository();

final results = await storeRepo.searchStores('pizza');
for (var store in results) {
  print('${store['business_name']} - ${store['city']}');
}
```

---

## Product Operations

### Create Product

```dart
final productRepo = ProductRepository();

final product = await productRepo.createProduct(
  productId: 'prod_123',
  storeId: 'store_123',
  name: 'Margherita Pizza',
  description: 'Fresh tomato, mozzarella, basil',
  price: 12.99,
  quantity: 50,
  category: 'Pizzas',
  productType: 'DELIVERY',
  photoUrl: 'https://example.com/pizza.jpg',
  storeName: 'Pizza Palace',
  hasOffer: true,
  offerText: '20% OFF',
);

AppLogger.info('Product created');
```

### Get Store Products

```dart
final productRepo = ProductRepository();

final products = await productRepo.getStoreProducts(
  storeId: 'store_123',
  productType: 'DELIVERY', // optional filter
);

AppLogger.info('Found ${products.length} products');
```

### Search Products

```dart
final productRepo = ProductRepository();

final results = await productRepo.searchProducts('pizza');
for (var product in results) {
  print('${product['name']} - PKR ${product['price']}');
}
```

### Update Product

```dart
final productRepo = ProductRepository();

await productRepo.updateProduct(
  productId: 'prod_123',
  name: 'Margherita Pizza (Updated)',
  price: 13.99,
  quantity: 45,
  hasOffer: false,
);

AppLogger.info('Product updated');
```

### Deactivate Product

```dart
final productRepo = ProductRepository();

await productRepo.deactivateProduct('prod_123');
AppLogger.info('Product deactivated (soft delete)');
```

---

## Order Operations

### Create Order

```dart
final orderRepo = OrderRepository();
final clientManager = SupabaseClientManager();

final order = await orderRepo.createOrder(
  orderId: 'order_123',
  userId: clientManager.userId!,
  storeId: 'store_123',
  totalPrice: 45.99,
  status: 'pending',
  orderType: 'delivery',
  orderNumber: 'ORD-2024-001',
  deliveryAddress: '456 Main Street, Apt 5B',
  latitude: 40.7150,
  longitude: -74.0070,
  paymentMethod: 'credit_card',
  notes: 'No onions, extra cheese',
);

AppLogger.info('Order created: ${order['order_number']}');
```

### Get User Orders

```dart
final orderRepo = OrderRepository();
final clientManager = SupabaseClientManager();

final orders = await orderRepo.getUserOrders(
  userId: clientManager.userId!,
  status: 'pending', // optional: filter by status
);

AppLogger.info('Found ${orders.length} orders');
for (var order in orders) {
  print('Order #${order['order_number']} - ${order['status']}');
}
```

### Get Store Orders

```dart
final orderRepo = OrderRepository();

final orders = await orderRepo.getStoreOrders(
  storeId: 'store_123',
  status: 'pending', // show pending orders
);

AppLogger.info('${orders.length} pending orders');
```

### Update Order Status

```dart
final orderRepo = OrderRepository();

await orderRepo.updateOrderStatus(
  orderId: 'order_123',
  newStatus: 'confirmed',
);

// Status flow: pending → confirmed → preparing → ready → out_for_delivery → delivered
```

### Get Order Statistics

```dart
final orderRepo = OrderRepository();

final stats = await orderRepo.getStoreOrderStats('store_123');
print('Total Orders: ${stats['total_orders']}');
print('Delivered: ${stats['delivered_orders']}');
print('Revenue: PKR ${stats['total_revenue']}');
```

### Create Delivery

```dart
final orderRepo = OrderRepository();

await orderRepo.createDelivery(
  deliveryId: 'delivery_123',
  orderId: 'order_123',
  driverId: 'driver_456',
  notes: 'Handle with care',
);

AppLogger.info('Delivery assigned to driver');
```

---

## Cart Operations

### Add to Cart

```dart
final cartRepo = CartRepository();
final clientManager = SupabaseClientManager();

await cartRepo.addToCart(
  cartId: 'cart_item_123',
  userId: clientManager.userId!,
  productId: 'prod_123',
  quantity: 2,
  price: 12.99,
);

AppLogger.info('Item added to cart');
```

### Get Cart Items

```dart
final cartRepo = CartRepository();
final clientManager = SupabaseClientManager();

final items = await cartRepo.getCartItems(clientManager.userId!);

double total = 0;
for (var item in items) {
  final itemTotal = (item['price'] as num) * (item['quantity'] as num);
  total += itemTotal.toDouble();
  print('${item['product_id']} x${item['quantity']} = PKR $itemTotal');
}

print('Cart Total: PKR $total');
```

### Update Cart Item

```dart
final cartRepo = CartRepository();

await cartRepo.updateCartItemQuantity(
  cartId: 'cart_item_123',
  newQuantity: 3,
);

AppLogger.info('Cart item updated');
```

### Remove from Cart

```dart
final cartRepo = CartRepository();

await cartRepo.removeFromCart('cart_item_123');
AppLogger.info('Item removed from cart');
```

### Clear Cart

```dart
final cartRepo = CartRepository();
final clientManager = SupabaseClientManager();

await cartRepo.clearCart(clientManager.userId!);
AppLogger.info('Cart cleared');
```

---

## Review Operations

### Create Review

```dart
final reviewRepo = ReviewRepository();
final clientManager = SupabaseClientManager();

await reviewRepo.createReview(
  reviewId: 'review_123',
  userId: clientManager.userId!,
  storeId: 'store_123',
  productId: null, // leave null for store review
  rating: 5,
  comment: 'Excellent food and fast delivery!',
  photoUrl: null,
);

AppLogger.info('Review submitted');
```

### Get Store Reviews

```dart
final reviewRepo = ReviewRepository();

final reviews = await reviewRepo.getStoreReviews('store_123');

AppLogger.info('${reviews.length} reviews');
for (var review in reviews) {
  print('${review['rating']}⭐ - ${review['comment']}');
}
```

### Get Average Rating

```dart
final reviewRepo = ReviewRepository();

final avgRating = await reviewRepo.getStoreAverageRating('store_123');
print('Average Rating: $avgRating/5.0');
```

---

## Notifications

### Create Notification

```dart
final notificationRepo = NotificationRepository();

await notificationRepo.createNotification(
  notificationId: 'notif_123',
  userId: 'user_123',
  title: 'Order Confirmed',
  body: 'Your order #ORD-001 has been confirmed',
  type: 'order_status',
  data: {
    'order_id': 'order_123',
    'order_number': 'ORD-001',
  },
);

AppLogger.info('Notification sent');
```

### Get Unread Notifications

```dart
final notificationRepo = NotificationRepository();
final clientManager = SupabaseClientManager();

final unread = await notificationRepo.getUnreadNotifications(
  clientManager.userId!
);

AppLogger.info('${unread.length} unread notifications');
```

### Mark as Read

```dart
final notificationRepo = NotificationRepository();

await notificationRepo.markAsRead('notif_123');
AppLogger.info('Notification marked as read');
```

### Mark All as Read

```dart
final notificationRepo = NotificationRepository();
final clientManager = SupabaseClientManager();

await notificationRepo.markAllAsRead(clientManager.userId!);
AppLogger.info('All notifications marked as read');
```

### Listen to New Notifications

```dart
final notificationRepo = NotificationRepository();
final clientManager = SupabaseClientManager();

notificationRepo.onNotificationChanges(clientManager.userId!).listen((change) {
  AppLogger.debug('New notification: ${change.eventType}');
  print('Data: ${change.newRecord}');
});
```

---

## File Upload

### Upload Profile Image

```dart
final storageService = SupabaseStorageService();
final userRepo = UserRepository();
final clientManager = SupabaseClientManager();

final imageFile = File('/path/to/image.jpg');

try {
  final publicUrl = await storageService.uploadProfileImage(
    userId: clientManager.userId!,
    imageFile: imageFile,
  );

  // Update user profile with image URL
  await userRepo.updateUser(
    userId: clientManager.userId!,
    photoUrl: publicUrl,
  );

  AppLogger.info('Profile image updated: $publicUrl');
} catch (e) {
  AppLogger.error('Upload failed: $e');
}
```

### Upload Product Image

```dart
final storageService = SupabaseStorageService();
final productRepo = ProductRepository();

final imageFile = File('/path/to/product.jpg');

final publicUrl = await storageService.uploadProductImage(
  storeId: 'store_123',
  productId: 'prod_123',
  imageFile: imageFile,
);

// Create product with image
await productRepo.createProduct(
  productId: 'prod_123',
  storeId: 'store_123',
  name: 'Pizza',
  // ... other fields
  photoUrl: publicUrl,
);
```

### Create Signed URL (Temporary Access)

```dart
final storageService = SupabaseStorageService();

final signedUrl = await storageService.createSignedUrl(
  bucket: 'product-images',
  path: 'store_123/product_123/image.jpg',
  expiresIn: 3600, // 1 hour
);

// Share this URL - it will expire in 1 hour
AppLogger.info('Signed URL: $signedUrl');
```

### Get Public URL

```dart
final storageService = SupabaseStorageService();

final publicUrl = storageService.getPublicUrl(
  bucket: 'product-images',
  path: 'store_123/product_123/image.jpg',
);

AppLogger.info('Public URL: $publicUrl');
```

---

## Error Handling

### Handle Auth Errors

```dart
try {
  await authService.signInWithEmail(
    email: email,
    password: password,
  );
} on AuthException catch (e) {
  if (e.statusCode == '400') {
    AppLogger.error('Invalid credentials');
  } else if (e.statusCode == '422') {
    AppLogger.error('User already exists');
  } else {
    AppLogger.error('Error: ${e.message}');
  }
} catch (e) {
  AppLogger.error('Unexpected error: $e');
}
```

### Handle Database Errors

```dart
try {
  await userRepo.createUser(
    userId: userId,
    email: email,
    // ... other fields
  );
} on PostgrestException catch (e) {
  if (e.code == '23505') {
    // Unique constraint violation
    AppLogger.error('Email already exists');
  } else {
    AppLogger.error('Database error: ${e.message}');
  }
} catch (e) {
  AppLogger.error('Unexpected error: $e');
}
```

---

## Best Practices

✅ Always initialize `SupabaseClientManager` once in `main.dart`
✅ Use repositories instead of direct database calls
✅ Handle errors with proper try-catch blocks
✅ Use logging via `AppLogger` for debugging
✅ Check `isAuthenticated` before accessing user data
✅ Dispose of streams and subscriptions
✅ Use Riverpod providers to manage state
✅ Validate data before sending to server
✅ Use transactions for multi-step operations
✅ Test with realistic data volumes

---

## Common Patterns

### Load User Data with Riverpod

```dart
final userProvider = FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
  final repo = UserRepository();
  final clientManager = SupabaseClientManager();

  final userId = clientManager.userId;
  if (userId == null) return null;

  return repo.getUserById(userId);
});
```

### Watch Real-time Changes

```dart
final productsStream = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) async* {
  final repo = ProductRepository();

  yield* repo
      .getStoreProducts(storeId: 'store_123')
      .then((products) => Stream.value(products))
      .asStream()
      .expand((x) => x);
});
```

---

For more examples, see the repository source code in `lib/services/supabase/database/repositories/`
