# Supabase Integration - Developer Quick Reference

## Getting Started with Supabase in This Project

### 1. Access the Supabase Client

```dart
import 'services/supabase/supabase_client.dart';

// Get the singleton client manager
final clientManager = SupabaseClientManager();

// Access client properties
final userId = clientManager.userId;
final user = clientManager.user;
final isAuthenticated = clientManager.isAuthenticated;
final session = clientManager.session;
```

### 2. Use Repositories for Data Operations

All data access goes through repositories. They're provided via Riverpod:

```dart
import 'providers/repository_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MyWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Access repositories
    final userRepo = ref.watch(userRepositoryProvider);
    final productRepo = ref.watch(productRepositoryProvider);
    final orderRepo = ref.watch(orderRepositoryProvider);

    // Use them
    final user = await userRepo.getUserById(userId);
    final products = await productRepo.getAllProducts();
    return Text('Data loaded!');
  }
}
```

### 3. Available Repositories

| Repository             | Purpose                  | Location                                                               |
| ---------------------- | ------------------------ | ---------------------------------------------------------------------- |
| UserRepository         | User profile, auth state | `services/supabase/database/repositories/user_repository.dart`         |
| ProductRepository      | Products, inventory      | `services/supabase/database/repositories/product_repository.dart`      |
| OrderRepository        | Orders, deliveries       | `services/supabase/database/repositories/order_repository.dart`        |
| StoreRepository        | Store info, listings     | `services/supabase/database/repositories/store_repository.dart`        |
| ReviewRepository       | Product reviews          | `services/supabase/database/repositories/review_repository.dart`       |
| NotificationRepository | Notifications            | `services/supabase/database/repositories/notification_repository.dart` |
| MessageRepository      | Chat messages            | `services/supabase/database/repositories/message_repository.dart`      |
| CartRepository         | Shopping cart            | `services/supabase/database/repositories/cart_repository.dart`         |
| FavoriteRepository     | Favorites/wishlists      | `services/supabase/database/repositories/favorite_repository.dart`     |
| LikeRepository         | Likes on posts           | `services/supabase/database/repositories/like_repository.dart`         |
| MenuRepository         | Categories/menus         | `services/supabase/database/repositories/menu_repository.dart`         |
| RankingRepository      | Store rankings           | `services/supabase/database/repositories/ranking_repository.dart`      |

### 4. Global User Access

For quick access to current user info without Riverpod:

```dart
import 'helpers/global_utils.dart';

String? userId = uid;              // Current user ID
String? email = fUserE;            // Current user email
String? displayName = fUserN;      // Display name
String? photoUrl = fUserP;         // Photo URL
String? phoneNumber = fUserPhone;  // Phone number
```

### 5. Common Patterns

#### Get Current User's Data

```dart
Future<void> loadUserData(WidgetRef ref) async {
  final clientManager = SupabaseClientManager();
  final userId = clientManager.userId;

  if (userId != null) {
    final userRepo = ref.read(userRepositoryProvider);
    final userData = await userRepo.getUserById(userId);
    print('User: $userData');
  }
}
```

#### Create New Product

```dart
Future<void> addProduct(WidgetRef ref) async {
  final productRepo = ref.read(productRepositoryProvider);

  await productRepo.createProduct(
    name: 'Product Name',
    description: 'Description',
    price: 99.99,
    storeId: 'store_123',
  );
}
```

#### Get User's Orders

```dart
Future<void> loadOrders(WidgetRef ref) async {
  final clientManager = SupabaseClientManager();
  final userId = clientManager.userId!;

  final orderRepo = ref.read(orderRepositoryProvider);
  final orders = await orderRepo.getUserOrders(userId: userId);
  print('Orders: $orders');
}
```

#### Add to Favorites

```dart
Future<void> addFavorite(WidgetRef ref) async {
  final clientManager = SupabaseClientManager();
  final userId = clientManager.userId!;

  final favRepo = ref.read(favoriteRepositoryProvider);
  await favRepo.addFavorite(
    userId: userId,
    storeId: 'store_123',
  );
}
```

### 6. Stream Providers for Reactive UI

Use these providers to automatically update UI when data changes:

```dart
// In your widget
final ordersAsync = ref.watch(getUserOrders);

ordersAsync.when(
  data: (orders) => ListView(
    children: orders.map((order) => OrderCard(order)).toList(),
  ),
  loading: () => CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### 7. Error Handling

All repository methods may throw exceptions:

```dart
try {
  final product = await productRepo.getProductById('123');
} on Exception catch (e) {
  AppLogger.error('Failed to load product: $e');
  // Handle error
}
```

### 8. Configuration

Supabase credentials are in `lib/config/supabase_config.dart`:

```dart
class SupabaseConfig {
  static const String projectUrl = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}
```

**Set environment variables before running:**

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

### 9. Troubleshooting

**Issue: "SupabaseClientManager must be initialized"**

- Solution: Supabase is initialized in main.dart before runApp(). Ensure no code tries to access it before main() completes.

**Issue: "User not authenticated"**

- Solution: Check `SupabaseClientManager().isAuthenticated` before calling user-specific methods.

**Issue: "Table not found"**

- Solution: Verify Supabase database tables match repository method expectations.

### 10. Migration from Firebase

When updating Firebase code to Supabase:

1. **Replace Firebase imports:**

   ```dart
   // OLD
   import 'package:cloud_firestore/cloud_firestore.dart';

   // NEW
   import 'services/supabase/supabase_client.dart';
   import 'providers/repository_providers.dart';
   ```

2. **Replace Firebase calls:**

   ```dart
   // OLD
   FirebaseFirestore.instance.collection('products').get();

   // NEW
   ref.read(productRepositoryProvider).getAllProducts();
   ```

3. **Update user access:**

   ```dart
   // OLD
   FirebaseAuth.instance.currentUser?.uid

   // NEW
   SupabaseClientManager().userId
   ```

4. **Replace Firestore transactions:**
   - Most repository methods already handle transactions
   - For complex operations, use repository methods directly
   - Contact maintainers for custom transaction patterns

## Questions or Issues?

Refer to:

- [SUPABASE_MIGRATION_PROGRESS.md](SUPABASE_MIGRATION_PROGRESS.md) - Full migration status
- Repository files for method signatures
- main.dart - Initialization pattern
- Existing UI files - Usage examples
