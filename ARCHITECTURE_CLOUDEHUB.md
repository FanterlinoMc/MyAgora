# CloudeHub Architecture

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         CloudeHub System                        │
└─────────────────────────────────────────────────────────────────┘

┌──────────────────┐         ┌──────────────────┐         ┌──────────────────┐
│   Customer Flow  │         │   Cashier Flow   │         │   Admin Flow     │
├──────────────────┤         ├──────────────────┤         ├──────────────────┤
│ 1. Scan QR Code  │         │ 1. Login/Verify  │         │ 1. Login/Verify  │
│ 2. View Menu     │         │ 2. View Dashboard│         │ 2. Manage Menu   │
│ 3. Customize     │         │ 3. Update Status │         │ 3. Edit Items    │
│ 4. Add to Cart   │         │ 4. Process Order │         │ 4. Set Prices    │
│ 5. Place Order   │         │ 5. Mark Ready    │         │ 5. Upload Images │
└──────────────────┘         └──────────────────┘         └──────────────────┘
         │                           │                           │
         └───────────────────────────┼───────────────────────────┘
                                     │
                    ┌────────────────▼────────────────┐
                    │      Firebase Backend           │
                    ├─────────────────────────────────┤
                    │  • Firestore (Menu, Orders)    │
                    │  • Realtime Database (Cart)    │
                    │  • Storage (Menu Images)        │
                    │  • Auth (Users, Admins)        │
                    └─────────────────────────────────┘
```

## Data Structure

### Firestore Collections

```
/menus/{storeId}/
  ├── categories/
  │   └── {categoryId}/
  │       ├── name: "Coffee"
  │       ├── order: 1
  │       └── isActive: true
  └── items/
      └── {itemId}/
          ├── name: "Espresso"
          ├── description: "Strong coffee"
          ├── price: 15.00
          ├── categoryId: "cat123"
          ├── imageUrl: "https://..."
          ├── customizations: {
          │     sizes: [{name: "Small", price: 0}, ...],
          │     milkTypes: [{name: "Whole", price: 0}, ...],
          │     addOns: [{name: "Extra Shot", price: 5}, ...]
          │   }
          └── isAvailable: true

/pending_orders/{storeId}/
  └── {tableId}/
      ├── tableId: "table_123"
      ├── storeId: "store_456"
      ├── createdAt: Timestamp
      ├── status: "pending"
      ├── totalAmount: 45.00
      └── items/
          └── {itemId}/
              ├── menuItemId: "item_789"
              ├── name: "Latte"
              ├── basePrice: 20.00
              ├── customizations: {
              │     size: "Large",
              │     milkType: "Oat",
              │     addOns: ["Extra Shot"]
              │   }
              ├── quantity: 2
              ├── itemTotal: 50.00
              └── userId: "user_abc"

/active_tables/{storeId}/
  └── {tableId}/
      ├── tableId: "table_123"
      ├── storeId: "store_456"
      ├── orderId: "order_xyz"
      ├── status: "preparing" | "ready" | "paid"
      ├── totalAmount: 45.00
      ├── items: [...]
      ├── notes: "No sugar"
      ├── createdAt: Timestamp
      └── updatedAt: Timestamp

/realtime_cart/{storeId}/{tableId}/
  └── {userId}/
      ├── items: [...]
      ├── lastUpdated: Timestamp
      └── userId: "user_abc"
```

## Component Structure

```
lib/
├── systems/
│   └── coffee_shops/
│       ├── cloudehub/
│       │   ├── models/
│       │   │   ├── menu_item_model.dart
│       │   │   ├── menu_category_model.dart
│       │   │   ├── cart_item_model.dart
│       │   │   ├── table_order_model.dart
│       │   │   └── customization_model.dart
│       │   ├── services/
│       │   │   ├── menu_service.dart
│       │   │   ├── cart_service.dart
│       │   │   └── order_service.dart
│       │   ├── providers/
│       │   │   ├── menu_provider.dart
│       │   │   ├── cart_provider.dart
│       │   │   └── order_provider.dart
│       │   ├── screens/
│       │   │   ├── customer/
│       │   │   │   ├── menu_screen.dart
│       │   │   │   ├── cart_screen.dart
│       │   │   │   └── customization_dialog.dart
│       │   │   ├── cashier/
│       │   │   │   └── cashier_dashboard.dart
│       │   │   └── admin/
│       │   │       └── menu_management_screen.dart
│       │   └── widgets/
│       │       ├── menu_item_card.dart
│       │       ├── category_chip.dart
│       │       └── order_status_badge.dart
```

## Flow Diagrams

### Customer Order Flow
```
Scan QR → Extract Table ID → Load Menu → Select Item → 
Customize → Add to Cart → Real-time Sync → 
View Cart → Place Order → Move to pending_orders → 
Wait for Status Updates
```

### Cashier Management Flow
```
Login → View Active Tables → Select Table → 
View Order Details → Update Status → 
Mark Ready → Process Payment → Complete Order
```

### Real-time Cart Sync
```
User A adds item → Update Firestore → 
Realtime listener → User B sees update → 
Merge carts → Display grouped items
```

