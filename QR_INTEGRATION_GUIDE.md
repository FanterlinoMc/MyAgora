# QR Regeneration Safety - Integration Guide

## Quick Start

### Step 1: Initialize QR on Table Creation

When creating a new table, immediately initialize the QR code:

```dart
final tableService = TableService();

// Create the table
final tableId = await tableService.createTable(
  tableNumber: 'T-01',
  capacity: 4,
);

// Initialize QR code (MUST be done before customers use table)
await tableService.regenerateTableQr(tableId);

// Generate QR link for QR code graphic
final qrLink = await tableService.generateTableLink(tableId: tableId);
```

### Step 2: Generate QR Code from Link

```dart
// qrLink format: https://cloudestores.com/cloudehub/menu?storeId=...&tableId=...&qr=...

import 'package:qr_flutter/qr_flutter.dart';

QrImage(
  data: qrLink,
  version: QrVersions.auto,
  size: 200.0,
);
```

### Step 3: Validate on Customer Scan

When a customer scans the QR code, your web app receives `tableId` and `qr` token from the URL:

```dart
// From URL: cloudehub/menu?storeId=...&tableId=abc123&qr=token456

final tableId = params['tableId'] as String;
final qrToken = params['qr'] as String;

// Validate
final isValid = await tableService.validateQr(tableId, qrToken);

if (isValid) {
  // Load menu for this table
  showMenu(tableId);
} else {
  // Invalid or expired QR
  showError('This QR code is no longer valid. Please ask staff for a new one.');
}
```

### Step 4: Regenerate if Needed

To update the QR code (e.g., print new one):

```dart
// Generate new token
final newToken = await tableService.regenerateTableQr(tableId);

// Old token is now invalid
// Generate new QR graphic from updated link
final newLink = await tableService.generateTableLink(tableId: tableId);

// Print/display new QR
```

### Step 5: Disable if Needed

To immediately revoke all QR codes for a table:

```dart
// Revoke all existing QR codes
await tableService.disableTableQr(tableId);

// If you want to enable again later
await tableService.regenerateTableQr(tableId);
```

---

## Architecture Benefits

### ✓ Firestore Doc ID is Source of Truth

- `tableId` = Firestore document ID
- No duplicate identifiers
- Clean, auditable design

### ✓ QR Tokens are Ephemeral

- Can be regenerated without changing tableId
- Old tokens become invalid immediately
- No need for revocation lists

### ✓ Atomic Transactions

- Version increments are thread-safe
- No race conditions
- Production-ready

### ✓ Validation is Server-Side

- Client cannot spoof tokens
- All checks run on Firestore
- Completely trustworthy

---

## Common Patterns

### Pattern 1: Admin Regenerates QR

```dart
// Admin wants to generate a new QR code
class AdminTableScreen {
  final tableService = TableService();

  Future<void> regenerateQr(String tableId) async {
    try {
      final newToken = await tableService.regenerateTableQr(tableId);
      final newLink = await tableService.generateTableLink(tableId: tableId);

      // Display new QR to print/display
      showQrCode(newLink);
    } catch (e) {
      showError('Failed to regenerate QR: $e');
    }
  }
}
```

### Pattern 2: Customer Scans QR

```dart
// Web app receives from URL
class MenuScreen {
  final tableService = TableService();

  Future<void> loadMenu(String tableId, String qrToken) async {
    final isValid = await tableService.validateQr(tableId, qrToken);

    if (!isValid) {
      showError('Invalid or expired QR code');
      return;
    }

    // Safe to load menu
    final table = await getTableData(tableId);
    showMenu(table);
  }
}
```

### Pattern 3: Emergency Access Revocation

```dart
// Staff needs to immediately block table access
class TableManagementScreen {
  final tableService = TableService();

  Future<void> revokeAccess(String tableId) async {
    final success = await tableService.disableTableQr(tableId);

    if (success) {
      showNotification('All QR codes for this table are now invalid');

      // Optional: regenerate to re-enable
      // await tableService.regenerateTableQr(tableId);
    }
  }
}
```

---

## Firestore Data Example

```json
{
  "tables": {
    "table-uuid-123": {
      "id": "table-uuid-123",
      "tableId": "table-uuid-123",
      "storeId": "store-uuid-456",
      "tableNumber": "T-01",
      "capacity": 4,
      "status": "available",
      "location": "Corner by window",
      "notes": "High-top table",
      "qr": {
        "token": "550e8400-e29b-41d4-a716-446655440000",
        "version": 2,
        "regeneratedAt": "2025-12-25T10:30:00Z",
        "disabled": false
      },
      "createdAt": "2025-12-20T15:00:00Z",
      "updatedAt": "2025-12-25T10:30:00Z"
    }
  }
}
```

---

## Error Handling Reference

### regenerateTableQr()

```dart
try {
  final token = await tableService.regenerateTableQr(tableId);
  // Success
} catch (ArgumentError) {
  // tableId is empty or table doesn't exist
  showError('Invalid table ID');
} catch (Exception) {
  // Firestore error
  showError('Failed to regenerate QR');
}
```

### validateQr()

```dart
// Never throws - always safe
final isValid = await tableService.validateQr(tableId, token);
if (isValid) {
  // Valid QR
} else {
  // Invalid, disabled, or doesn't exist
}
```

### disableTableQr()

```dart
final success = await tableService.disableTableQr(tableId);
if (!success) {
  showError('Failed to disable QR');
}
```

### generateTableLink()

```dart
try {
  final link = await tableService.generateTableLink(tableId: tableId);
  // Use link
} catch (ArgumentError) {
  showError('Table not found');
} catch (StateError) {
  showError('QR not initialized. Call regenerateTableQr first.');
}
```

---

## Testing Checklist

- [ ] Create table and initialize QR
- [ ] Generate QR link from new token
- [ ] Validate QR with correct token → `true`
- [ ] Validate QR with wrong token → `false`
- [ ] Regenerate QR, verify version increments
- [ ] Validate old token after regeneration → `false`
- [ ] Validate new token after regeneration → `true`
- [ ] Disable QR, validate current token → `false`
- [ ] Regenerate after disabling, verify re-enabled → `true`
- [ ] Delete table, validate any token → `false`
- [ ] Handle network errors gracefully

---

## Production Checklist

- [ ] All tables have QR initialized
- [ ] QR links are generated correctly
- [ ] Validation runs on every menu access
- [ ] Admin can regenerate QR via staff UI
- [ ] Disabled QR codes are clearly communicated
- [ ] Old QR codes don't work (regeneration tested)
- [ ] Database rules prevent direct table updates
- [ ] Error messages are user-friendly
- [ ] Logging captures QR regeneration events
- [ ] Regular QR rotation policy is documented

---

## Notes

- **tableId never changes** - it's the Firestore document ID
- **Tokens are ephemeral** - regenerate freely without impact on table
- **Validation is server-side** - no client-side trust
- **Atomic operations** - version increments are thread-safe
- **Disabled ≠ Deleted** - can re-enable by regenerating
