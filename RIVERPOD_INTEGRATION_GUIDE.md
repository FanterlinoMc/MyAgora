# Riverpod State Management Integration Guide

## Overview

This guide explains how to use the Supabase backend with Riverpod state management in your Flutter frontend. All repositories are now wrapped with Riverpod providers for clean, reactive state management.

## Architecture Layers

### 1. Services Layer

- `SupabaseClientManager` - Singleton managing Supabase connection
- `SupabaseAuthService` - Authentication operations
- `SupabaseDBService` - Low-level CRUD + real-time subscriptions
- `SupabaseStorageService` - File upload/download

### 2. Repository Layer

- **User Management**: `UserRepository`
- **Products**: `ProductRepository`
- **Orders**: `OrderRepository`
- **Shopping Cart**: `CartRepository`
- **Stores**: `StoreRepository`
- **Reviews**: `ReviewRepository`
- **Favorites**: `FavoriteRepository`
- **Notifications**: `NotificationRepository`
- **Messaging**: `MessageRepository`
- **Menu Items**: `MenuRepository`
- **Tables**: `TableRepository`
- **Likes**: `LikeRepository`
- **Rankings**: `RankingRepository`

### 3. Provider Layer (Riverpod)

All repositories are provided via `repository_providers.dart` as singletons:

```dart
// Import
import 'package:myagoraz/providers/repository_providers.dart';

// Usage in a provider
final myProvider = FutureProvider((ref) async {
  final userRepository = ref.watch(userRepositoryProvider);
  return userRepository.getUserById('user123');
});
```

## Authentication Flow

### Sign In

```dart
import 'package:myagoraz/providers/auth_provider.dart';

// In your widget
ref.read(signInProvider(
  SignInParams(
    email: 'user@example.com',
    password: 'password123',
  ),
).future);

// Watch auth state
final authState = ref.watch(authStateProvider);
final currentUserId = ref.watch(currentUserIdProvider);
```

### Sign Up

```dart
ref.read(signUpProvider(
  SignUpParams(
    email: 'user@example.com',
    password: 'password123',
  ),
).future);
```

### Sign Out

```dart
ref.read(signOutProvider.future);
```

## User Management

### Fetch User Data

```dart
import 'package:myagoraz/providers/user_provider.dart';

final user = ref.watch(userProvider('user_id'));

// Handle states
user.when(
  data: (userData) => Text(userData?['display_name'] ?? 'No name'),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### Update User Profile

```dart
ref.read(updateUserProvider(
  UpdateUserParams(
    userId: 'user123',
    displayName: 'John Doe',
    photoUrl: 'https://example.com/photo.jpg',
    bio: 'Coffee enthusiast',
    location: 'San Francisco',
    phoneNumber: '+1234567890',
  ),
).future);
```

### Search Users

```dart
final searchResults = ref.watch(searchUsersProvider('query'));

searchResults.when(
  data: (users) => ListView.builder(
    itemCount: users.length,
    itemBuilder: (context, index) {
      final user = users[index];
      return ListTile(title: Text(user['display_name']));
    },
  ),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

## Product Management

### Get Store Products

```dart
import 'package:myagoraz/providers/product_provider.dart';

final storeProducts = ref.watch(storeProductsProvider('store_id'));

storeProducts.whenData((products) {
  // Build UI with products
});
```

### Search Products with Filters

```dart
// Set filter
ref.read(productFilterProvider.notifier).state = ProductFilter(
  minPrice: 10.0,
  maxPrice: 100.0,
  inStoreOnly: true,
);

// Search
final results = ref.watch(searchProductsProvider('pizza'));
```

### Create Product

```dart
ref.read(createProductProvider(
  CreateProductParams(
    productId: 'prod_123',
    storeId: 'store_456',
    name: 'Margherita Pizza',
    description: 'Classic Italian pizza',
    price: 12.99,
    type: 'delivery',
    category: 'Pizza',
    photoUrl: 'https://example.com/pizza.jpg',
    quantity: 50,
  ),
).future);
```

## Order Management

### Create Order

```dart
import 'package:myagoraz/providers/order_provider.dart';

ref.read(createOrderProvider(
  CreateOrderParams(
    orderId: 'order_123',
    userId: 'user_456',
    storeId: 'store_789',
    items: [
      {'product_id': 'prod_1', 'quantity': 2, 'price': 12.99},
      {'product_id': 'prod_2', 'quantity': 1, 'price': 8.99},
    ],
    deliveryAddress: '123 Main St',
    totalPrice: 34.97,
  ),
).future);
```

### Get User Orders

```dart
final userOrders = ref.watch(userOrdersProvider('user_id'));

userOrders.when(
  data: (orders) => ListView.builder(
    itemCount: orders.length,
    itemBuilder: (context, index) {
      final order = orders[index];
      return OrderCard(order: order);
    },
  ),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### Real-time Order Updates

```dart
final orderUpdates = ref.watch(orderStreamProvider('user_id'));

orderUpdates.when(
  data: (orders) {
    // UI updates automatically when orders change
  },
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

## Shopping Cart

### Add to Cart

```dart
import 'package:myagoraz/providers/cart_provider.dart';

ref.read(addToCartProvider(
  AddToCartParams(
    cartItemId: 'cart_item_123',
    userId: 'user_456',
    productId: 'prod_789',
    quantity: 2,
    price: 12.99,
  ),
).future);
```

### Get Cart Items

```dart
final cartItems = ref.watch(cartItemsProvider('user_id'));
```

### Update Quantity

```dart
ref.read(updateCartQuantityProvider(
  UpdateQuantityParams(
    userId: 'user_id',
    productId: 'prod_id',
    newQuantity: 5,
  ),
).future);
```

### Get Cart Total

```dart
final cartTotal = ref.watch(cartTotalProvider('user_id'));
```

## Store Management

### Get Nearby Stores

```dart
import 'package:myagoraz/providers/store_provider.dart';

final nearbyStores = ref.watch(nearbyStoresProvider(
  NearbyStoresParams(
    latitude: 37.7749,
    longitude: -122.4194,
    radiusKm: 5.0,
  ),
));

nearbyStores.when(
  data: (stores) => ListView.builder(
    itemCount: stores.length,
    itemBuilder: (context, index) {
      final store = stores[index];
      return StoreCard(store: store);
    },
  ),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### Search Stores

```dart
final storeSearchResults = ref.watch(searchStoresProvider('coffee'));
```

### Get Store Details

```dart
final store = ref.watch(storeDetailProvider('store_id'));
```

## Reviews and Ratings

### Get Store Reviews

```dart
import 'package:myagoraz/providers/review_provider.dart';

final storeReviews = ref.watch(storeReviewsProvider('store_id'));

storeReviews.when(
  data: (reviews) => ListView.builder(
    itemCount: reviews.length,
    itemBuilder: (context, index) {
      final review = reviews[index];
      return ReviewCard(review: review);
    },
  ),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### Create Review

```dart
ref.read(createReviewProvider(
  CreateReviewParams(
    reviewId: 'review_123',
    userId: 'user_456',
    storeId: 'store_789',
    rating: 4.5,
    title: 'Great place!',
    content: 'Loved the pizza',
    photoUrl: 'https://example.com/review.jpg',
  ),
).future);
```

## Notifications

### Get Notifications

```dart
import 'package:myagoraz/providers/notification_provider.dart';

final notifications = ref.watch(userNotificationsProvider('user_id'));
```

### Real-time Notifications

```dart
final notificationStream = ref.watch(notificationStreamProvider('user_id'));

notificationStream.when(
  data: (notifications) {
    // Show badge or alert with notification count
  },
  loading: () {},
  error: (err, stack) {},
);
```

## Messaging

### Send Message

```dart
import 'package:myagoraz/providers/message_provider.dart';

ref.read(sendMessageProvider(
  SendMessageParams(
    messageId: 'msg_123',
    conversationId: 'conv_456',
    senderId: 'user_789',
    content: 'Hello!',
    mediaUrl: null,
    mediaType: null,
  ),
).future);
```

### Get Conversation

```dart
final messages = ref.watch(conversationMessagesProvider('conversation_id'));
```

### Real-time Messages

```dart
final messageStream = ref.watch(messageStreamProvider('conversation_id'));

messageStream.when(
  data: (messages) => ListView.builder(
    itemCount: messages.length,
    itemBuilder: (context, index) {
      final message = messages[index];
      return MessageBubble(message: message);
    },
  ),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

## Favorites

### Add Favorite

```dart
import 'package:myagoraz/providers/favorite_provider.dart';

ref.read(addFavoriteProvider(
  AddFavoriteParams(
    favoriteId: 'fav_123',
    userId: 'user_456',
    storeId: 'store_789',
  ),
).future);
```

### Get User Favorites

```dart
final favorites = ref.watch(userFavoritesProvider('user_id'));
```

### Check if Favorite

```dart
final isFavorite = ref.watch(isFavoriteProvider(
  IsFavoriteParams(userId: 'user_id', storeId: 'store_id'),
));
```

## Complete Consumer Widget Example

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/providers/auth_provider.dart';
import 'package:myagoraz/providers/user_provider.dart';
import 'package:myagoraz/providers/store_provider.dart';

class HomeScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final currentUserId = ref.watch(currentUserIdProvider);

    if (authState == AuthState.unauthenticated) {
      return const LoginScreen();
    }

    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final userAsync = ref.watch(userProvider(currentUserId));
    final storesAsync = ref.watch(nearbyStoresProvider(
      NearbyStoresParams(latitude: 37.7749, longitude: -122.4194, radiusKm: 5.0),
    ));

    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: userAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('User not found'));
          }

          return Column(
            children: [
              UserCard(user: user),
              Expanded(
                child: storesAsync.when(
                  data: (stores) => StoreList(stores: stores),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, stack) => Center(child: Text('Error: $err')),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
```

## Error Handling

All FutureProviders support error states:

```dart
ref.watch(userProvider('user_id')).when(
  data: (user) {
    // Success
  },
  loading: () {
    // Loading
  },
  error: (error, stackTrace) {
    // Handle errors
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: ${error.toString()}')),
    );
  },
);
```

## Real-time Updates

Stream providers automatically update UI when data changes:

```dart
// Automatically rebuilds when notifications arrive
final notificationStream = ref.watch(notificationStreamProvider('user_id'));

notificationStream.when(
  data: (notifications) => Text('${notifications.length} notifications'),
  loading: () => const Text('Loading...'),
  error: (err, stack) => Text('Error'),
);
```

## Provider Invalidation and Cache Clearing

Invalidate cache after mutations:

```dart
// After creating a product
ref.invalidate(storeProductsProvider(storeId));

// After updating user
ref.invalidate(userProvider(userId));

// Clear all cache
ref.invalidateAll();
```

## Best Practices

1. **Use `.autoDispose`** for providers that depend on parameters to free memory
2. **Combine filters with `StateProvider`** for form inputs
3. **Use `StreamProvider`** for real-time data
4. **Use `FutureProvider`** for async operations
5. **Use `.family`** for parameterized providers
6. **Invalidate relevant caches** after mutations
7. **Handle all three async states** (loading, error, data)
8. **Use `ConsumerWidget` or `ConsumerStatefulWidget`** to watch providers

## Testing

```dart
test('fetch user', (WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderContainer(
      overrides: [
        userRepositoryProvider.overrideWithValue(MockUserRepository()),
      ],
      child: const MyApp(),
    ),
  );
});
```

## Migration from Firebase to Supabase

Key differences:

- **Auth**: Firebase Auth → Supabase Auth (same email/password flow)
- **Database**: Firestore → PostgreSQL (tables instead of collections)
- **Storage**: Firebase Storage → Supabase Storage (same API)
- **Real-time**: Firestore listeners → PostgreSQL subscriptions
- **Permissions**: Firestore security rules → PostgreSQL RLS policies

All business logic remains the same; only the backend adapts.
