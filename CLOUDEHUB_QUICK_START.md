# CloudeHub Quick Start Guide

## 🎯 What You Have Now

A complete digital menu system for coffee shops with:

- ✅ QR code scanning → Menu browsing
- ✅ Item customization (size, milk, add-ons)
- ✅ Real-time cart syncing (multiple users per table)
- ✅ Order placement and management
- ✅ Cashier dashboard for order tracking
- ✅ Admin menu management

## 🚀 Getting Started in 5 Steps

### Step 1: Create Your First Menu Category

```dart
// In your app initialization or admin panel
final menuService = MenuService();
final storeId = FirebaseAuth.instance.currentUser?.uid;

final categoryId = await menuService.createCategory(
  storeId: storeId!,
  name: 'Coffee',
  order: 1,
);
```

### Step 2: Add Menu Items

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:Myagoraz/Models/menu_item_model.dart';

final item = MenuItemModel(
  itemId: 'latte_001',
  storeId: storeId,
  name: 'Latte',
  description: 'Espresso with steamed milk',
  price: 20.0,
  categoryId: categoryId!,
  customizations: MenuCustomizations(
    sizes: [
      CustomizationOption(name: 'Small', price: 0, isDefault: true),
      CustomizationOption(name: 'Medium', price: 5),
      CustomizationOption(name: 'Large', price: 10),
    ],
    milkTypes: [
      CustomizationOption(name: 'Whole Milk', price: 0, isDefault: true),
      CustomizationOption(name: 'Almond Milk', price: 3),
      CustomizationOption(name: 'Oat Milk', price: 3),
    ],
    addOns: [
      CustomizationOption(name: 'Extra Shot', price: 5),
      CustomizationOption(name: 'Vanilla Syrup', price: 3),
      CustomizationOption(name: 'Caramel Syrup', price: 3),
    ],
  ),
  createdAt: Timestamp.now(),
);

await menuService.createMenuItem(storeId: storeId, item: item);
```

### Step 3: Create Tables with QR Codes

Use the existing table creation system:

1. Go to `/CreateTables`
2. Enter table number
3. Generate QR code
4. Print/display QR code at table

### Step 4: Test Customer Flow

1. Scan QR code → Opens TablePage
2. Click "View Menu" → Opens MenuScreen
3. Browse categories and items
4. Tap item → Customize → Add to cart
5. View cart → Place order

### Step 5: Access Cashier Dashboard

Add a button in your store dashboard:

```dart
ElevatedButton(
  onPressed: () {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CashierDashboard(
          storeId: FirebaseAuth.instance.currentUser!.uid,
        ),
      ),
    );
  },
  child: const Text('Cashier Dashboard'),
)
```

## 📱 Navigation Routes

- **Menu Screen**: `/cloudehub/menu` (with tableId and storeId)
- **Cashier Dashboard**: `/cloudehub/cashier?storeId=...`
- **Admin Menu**: `/cloudehub/admin/menu?storeId=...`

## 🔥 Firestore Setup

### Required Collections

The system automatically creates these when you use the services:

- `menus/{storeId}/categories/`
- `menus/{storeId}/items/`
- `realtime_cart/{storeId}/{tableId}/{userId}`
- `pending_orders/{storeId}/orders/`
- `active_tables/{storeId}/tables/`

### Security Rules

Add to your Firestore rules (see `CLOUDEHUB_INTEGRATION_GUIDE.md` for full rules):

```javascript
match /menus/{storeId}/{document=**} {
  allow read: if true;
  allow write: if request.auth != null && request.auth.uid == storeId;
}

match /realtime_cart/{storeId}/{tableId}/{userId} {
  allow read: if true;
  allow write: if request.auth != null && request.auth.uid == userId;
}

match /active_tables/{storeId}/{document=**} {
  allow read, write: if request.auth != null && request.auth.uid == storeId;
}
```

## 🎨 Customization Examples

### Example Menu Item: Cappuccino

```dart
MenuItemModel(
  itemId: 'cappuccino_001',
  storeId: storeId,
  name: 'Cappuccino',
  description: 'Espresso with foamed milk',
  price: 22.0,
  categoryId: 'coffee_category_id',
  customizations: MenuCustomizations(
    sizes: [
      CustomizationOption(name: 'Small', price: 0, isDefault: true),
      CustomizationOption(name: 'Medium', price: 5),
      CustomizationOption(name: 'Large', price: 10),
    ],
    milkTypes: [
      CustomizationOption(name: 'Whole Milk', price: 0, isDefault: true),
      CustomizationOption(name: 'Skim Milk', price: 0),
      CustomizationOption(name: 'Almond Milk', price: 3),
      CustomizationOption(name: 'Oat Milk', price: 3),
      CustomizationOption(name: 'Soy Milk', price: 3),
    ],
    addOns: [
      CustomizationOption(name: 'Extra Shot', price: 5),
      CustomizationOption(name: 'Double Shot', price: 8),
      CustomizationOption(name: 'Vanilla Syrup', price: 3),
      CustomizationOption(name: 'Caramel Syrup', price: 3),
      CustomizationOption(name: 'Hazelnut Syrup', price: 3),
      CustomizationOption(name: 'Cinnamon', price: 2),
    ],
  ),
  createdAt: Timestamp.now(),
)
```

## 🔍 Testing Scenarios

### Test Real-time Cart Sync

1. Open app on two devices
2. Both scan same table QR code
3. Device 1: Add item to cart
4. Device 2: Should see item appear automatically
5. Device 2: Add different item
6. Both devices: See combined cart

### Test Order Flow

1. Add items to cart
2. Place order
3. Check Firestore: Order in `active_tables`
4. Open cashier dashboard
5. See order appear
6. Update status to "preparing"
7. Update status to "ready"
8. Process payment

## 🐛 Common Issues & Solutions

### Issue: Menu not loading

**Solution**: Check Firestore security rules allow read access

### Issue: Cart not syncing

**Solution**: Verify user is authenticated and tableId matches

### Issue: Orders not appearing in dashboard

**Solution**: Ensure storeId matches authenticated user's UID

### Issue: Customization prices not calculating

**Solution**: Prices are calculated in CustomizationDialog - check itemTotal field

## 📚 Additional Resources

- **Architecture**: See `ARCHITECTURE_CLOUDEHUB.md`
- **Integration**: See `CLOUDEHUB_INTEGRATION_GUIDE.md`
- **Complete Docs**: See `CLOUDEHUB_COMPLETE_IMPLEMENTATION.md`

## 🎉 You're Ready!

The system is fully functional. Start by:

1. Creating a few menu categories
2. Adding some menu items
3. Creating tables with QR codes
4. Testing the full flow
5. Training your staff on the cashier dashboard

Happy coding! ☕
