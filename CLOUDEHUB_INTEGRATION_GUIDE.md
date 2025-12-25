# CloudeHub Integration Guide

## Overview
CloudeHub is a complete digital menu system for coffee shops integrated into CloudeStores. It allows customers to scan QR codes at tables, browse menus, customize orders, and place them from their phones. Cashiers can manage orders in real-time through a dedicated dashboard.

## Architecture

### Data Flow
```
Customer scans QR → Table Page → Menu Screen → Customization → Cart → Order
                                                                    ↓
Cashier Dashboard ← Active Tables ← Order Service ← Firestore
```

### Key Components

1. **Models** (`lib/Models/`)
   - `menu_item_model.dart` - Menu items with customizations
   - `cart_item_model.dart` - Cart items with user customizations
   - `table_order_model.dart` - Grouped table orders

2. **Services** (`lib/systems/coffee_shops/cloudehub/services/`)
   - `menu_service.dart` - Menu CRUD operations
   - `cart_service.dart` - Real-time cart management
   - `order_service.dart` - Order placement and management

3. **Providers** (`lib/systems/coffee_shops/cloudehub/providers/`)
   - Riverpod providers for state management
   - Real-time streams for cart and orders

4. **Screens** (`lib/systems/coffee_shops/cloudehub/screens/`)
   - Customer: Menu, Cart, Customization
   - Cashier: Dashboard
   - Admin: Menu Management

## Firestore Structure

### Collections Setup

```dart
// Menu structure
/menus/{storeId}/
  /categories/{categoryId}
  /items/{itemId}

// Real-time cart (per table, per user)
/realtime_cart/{storeId}/{tableId}/{userId}

// Pending orders
/pending_orders/{storeId}/orders/{orderId}

// Active tables (cashier view)
/active_tables/{storeId}/tables/{tableId}
```

## Integration Steps

### 1. Update Table Deep Link Handler

The table page already navigates to the menu screen. Ensure your table QR codes include the `storeId` parameter:

```dart
// In link_router_provider.dart, table navigation is already set up
case DeepLinkType.table:
  // Navigates to /table/:tableId?storeId=...
```

### 2. Initialize Menu Data

Create initial menu structure in Firestore:

```dart
// Example: Create a category
final menuService = MenuService();
await menuService.createCategory(
  storeId: 'your_store_id',
  name: 'Coffee',
  order: 1,
);

// Example: Create a menu item
final item = MenuItemModel(
  itemId: 'item_123',
  storeId: 'your_store_id',
  name: 'Espresso',
  description: 'Strong coffee shot',
  price: 15.0,
  categoryId: 'category_id',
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
    ],
  ),
  createdAt: Timestamp.now(),
);
await menuService.createMenuItem(storeId: 'your_store_id', item: item);
```

### 3. Access Cashier Dashboard

Add navigation to cashier dashboard in your admin/store owner section:

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (context) => CashierDashboard(
      storeId: currentUser.uid, // or store owner's store ID
    ),
  ),
);
```

### 4. Access Admin Menu Management

Add navigation to menu management:

```dart
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (context) => MenuManagementScreen(
      storeId: currentUser.uid,
    ),
  ),
);
```

## Usage Examples

### Customer Flow

1. **Scan QR Code**: Customer scans table QR code
2. **View Menu**: Menu screen loads with categories
3. **Select Item**: Tap item to open customization dialog
4. **Customize**: Choose size, milk type, add-ons
5. **Add to Cart**: Item added with real-time sync
6. **View Cart**: See all items from all users at table
7. **Place Order**: Order moves to pending_orders and active_tables

### Cashier Flow

1. **Open Dashboard**: View all active tables
2. **Select Table**: Expand to see order details
3. **Update Status**: Mark as preparing → ready
4. **Process Payment**: Select payment method and confirm
5. **Complete**: Order marked as paid

### Admin Flow

1. **Manage Categories**: Add/edit/delete categories
2. **Manage Items**: Add/edit/delete menu items
3. **Set Prices**: Update item prices and customization costs
4. **Upload Images**: Add item images via Firebase Storage

## Security Rules

Add these Firestore security rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Menu - read for all, write for store owners
    match /menus/{storeId}/{document=**} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == storeId;
    }
    
    // Cart - users can only modify their own cart
    match /realtime_cart/{storeId}/{tableId}/{userId} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Orders - read for store owners, write for authenticated users
    match /pending_orders/{storeId}/{document=**} {
      allow read: if request.auth != null && request.auth.uid == storeId;
      allow create: if request.auth != null;
      allow update, delete: if false;
    }
    
    // Active tables - read/write for store owners
    match /active_tables/{storeId}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == storeId;
    }
  }
}
```

## Testing

### Unit Tests
- Test menu service CRUD operations
- Test cart calculations
- Test order aggregation

### Integration Tests
- Test real-time cart sync between multiple users
- Test order placement flow
- Test cashier status updates

### Manual Testing Checklist
- [ ] Scan QR code opens menu
- [ ] Menu items load correctly
- [ ] Customization dialog works
- [ ] Add to cart updates in real-time
- [ ] Multiple users can add to same table cart
- [ ] Place order moves to active_tables
- [ ] Cashier dashboard shows orders
- [ ] Status updates reflect in real-time
- [ ] Payment processing works

## Performance Optimization

1. **Image Caching**: Use `cached_network_image` (already included)
2. **Pagination**: Implement for large menus
3. **Offline Support**: Cache menu items locally
4. **Indexes**: Create Firestore indexes for queries

## Scalability Considerations

1. **Menu Size**: Consider pagination for 100+ items
2. **Concurrent Users**: Firestore handles real-time sync well
3. **Order Volume**: Use batch writes for high volume
4. **Storage**: Compress menu images before upload

## Monetization Suggestions

1. **Subscription Model**: 
   - Basic: Free for 1 store, 10 tables
   - Pro: $29/month for unlimited tables, analytics
   - Enterprise: Custom pricing for chains

2. **Transaction Fees**:
   - 2-3% per order (if processing payments)

3. **Premium Features**:
   - Advanced analytics
   - Custom branding
   - Multi-language support
   - Integration with POS systems

## Future Enhancements

1. **Order Tracking**: Real-time status updates for customers
2. **Loyalty Program**: Points/rewards integration
3. **Split Bill**: Multiple payment methods per table
4. **Reservations**: Table booking system
5. **Analytics Dashboard**: Sales reports, popular items
6. **Multi-language**: Support for Arabic/English
7. **Push Notifications**: Order ready alerts
8. **POS Integration**: Connect with existing POS systems

## Troubleshooting

### Cart not syncing
- Check Firestore security rules
- Verify user authentication
- Check network connectivity

### Orders not appearing
- Verify storeId matches authenticated user
- Check Firestore indexes
- Review order service logs

### Images not loading
- Verify Firebase Storage rules
- Check image URLs in Firestore
- Ensure proper image format (PNG/JPG)

## Support

For issues or questions:
1. Check Firestore console for data structure
2. Review security rules
3. Check Firebase Authentication status
4. Verify table IDs match QR codes

