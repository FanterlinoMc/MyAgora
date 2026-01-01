# Quick Implementation Reference

## What Was Fixed

### Problem: Scattered State Management
Before, the EditTableV2 widget had state scattered everywhere:
- Form fields: `_tableNumberController`, `_capacityController`, etc.
- UI state: `_isLoading`, `_showQRCode`
- Data state: `_qrCodeUrl`, `_generatedTableId`, `_status`

This caused **data loss on navigation** and **UI inconsistency**.

### Solution: Centralized Riverpod Provider
All form state now lives in ONE place: `editTableFormProvider`

## Key Components

### 1. EditTableFormState (The Data Container)
```dart
class EditTableFormState {
  final String tableNumber;
  final int? capacity;
  final String status;
  final String? location;
  final String? notes;
  final String? qrCodeUrl;
  final String? generatedTableId;
  final bool showQRCode;
  final bool isLoading;
}
```

### 2. EditTableFormNotifier (The Manager)
```dart
class EditTableFormNotifier extends Notifier<EditTableFormState> {
  void initializeFromTable(CoffeeShopTable table) { }
  void updateField({ ... }) { }
  void setLoading(bool) { }
  void setQRCode(String url, String tableId) { }
  void toggleQRCodeVisibility() { }
  void reset() { }
}
```

### 3. The Provider
```dart
final editTableFormProvider = 
  NotifierProvider<EditTableFormNotifier, EditTableFormState>(
    EditTableFormNotifier.new
  );
```

## Usage Pattern

### Reading Provider State
```dart
// Get current state (for one-time reads)
final formState = ref.read(editTableFormProvider);

// Watch provider (for UI that needs to rebuild)
final formState = ref.watch(editTableFormProvider);
```

### Updating Provider State
```dart
// Update a single field
ref.read(editTableFormProvider.notifier).updateField(
  tableNumber: 'Table 5',
);

// Set loading
ref.read(editTableFormProvider.notifier).setLoading(true);

// Set QR code
ref.read(editTableFormProvider.notifier).setQRCode(url, tableId);
```

### Refreshing Related Data
```dart
// After saving, refresh the table list
ref.refresh(tablesProvider);

// Refresh single table
ref.refresh(tableProvider(tableId));

// Clear form when done
ref.read(editTableFormProvider.notifier).reset();
```

## Form State Lifecycle

```
1. Widget Created
   └─> initState() calls initializeFromTable() OR reset()

2. User Enters Data
   └─> onChanged callbacks call _updateFormState()
   └─> Which calls ref.read(...notifier).updateField()
   └─> Provider notifies listeners
   └─> UI rebuilds with new data

3. User Presses Save
   └─> _saveTable() is called
   └─> setLoading(true) prevents duplicate clicks
   └─> Save to Firebase
   └─> setQRCode() updates state on success
   └─> ref.refresh() updates related providers
   └─> UI shows success message

4. User Navigates Away
   └─> Form state PERSISTS in provider
   └─> When user comes back, they see their data

5. User Deletes or Resets
   └─> reset() clears provider state
   └─> ref.refresh() updates lists
   └─> Form ready for new entry
```

## Field Synchronization

### Controllers ↔ Provider
```dart
// When user types → update provider
TextFormField(
  controller: _tableNumberController,
  onChanged: (_) => _updateFormState(),
)

// When provider updates → update UI
void _updateFormState() {
  ref.read(editTableFormProvider.notifier).updateField(
    tableNumber: _tableNumberController.text.trim(),
  );
}

// Form shows provider state
DropdownButtonFormField<String>(
  value: formState.status,  // ← From provider
  onChanged: (value) {
    ref.read(editTableFormProvider.notifier).updateField(
      status: value,
    );
  },
)
```

## Common Operations

### Initialize Form for Edit
```dart
if (widget.existingTable != null) {
  ref.read(editTableFormProvider.notifier)
      .initializeFromTable(widget.existingTable!);
  _populateControllers(widget.existingTable!);
}
```

### Create New Table
```dart
final formState = ref.read(editTableFormProvider);
final newTableId = await service.createTable(
  tableNumber: formState.tableNumber,
  capacity: formState.capacity,
  location: formState.location,
  notes: formState.notes,
  qrCodeUrl: null,
);
final qrLink = await service.generateTableLink(tableId: newTableId);
await service.updateTable(..., qrCodeUrl: qrLink);

// Update provider with results
ref.read(editTableFormProvider.notifier)
    .setQRCode(qrLink, newTableId);
```

### Update Existing Table
```dart
final formState = ref.read(editTableFormProvider);
final success = await service.updateTable(
  tableId: widget.existingTable!.id,
  tableNumber: formState.tableNumber,
  capacity: formState.capacity,
  status: formState.status,
  location: formState.location,
  notes: formState.notes,
  qrCodeUrl: widget.existingTable!.qrCodeUrl,
);

if (success) {
  ref.refresh(tablesProvider);
  ref.refresh(tableProvider(widget.existingTable!.id));
}
```

### Delete Table
```dart
final success = await service.deleteTable(tableId);
if (success) {
  ref.refresh(tablesProvider);
  ref.read(editTableFormProvider.notifier).reset();
  context.go('/ManageTables');
}
```

## Error Handling

```dart
try {
  ref.read(editTableFormProvider.notifier).setLoading(true);
  
  // Perform operation
  await service.updateTable(...);
  
  // Success - update provider
  ref.refresh(tablesProvider);
  
} catch (e) {
  _showError('Error: ${e.toString()}');
  // Provider state remains unchanged (can retry)
  
} finally {
  ref.read(editTableFormProvider.notifier).setLoading(false);
}
```

## Debugging Tips

### Check Current Form State
```dart
final formState = ref.read(editTableFormProvider);
debugPrint('Form state: $formState');
```

### Watch for Provider Updates
```dart
final formState = ref.watch(editTableFormProvider);
// This widget rebuilds whenever formState changes
```

### Monitor Specific Fields
```dart
// Only rebuild when table number changes
final tableNumber = ref.watch(
  editTableFormProvider.select((state) => state.tableNumber)
);
```

### Check Loading State
```dart
final isLoading = ref.watch(
  editTableFormProvider.select((state) => state.isLoading)
);
```

## Performance Considerations

1. **Use `.select()` for Specific Fields**
   ```dart
   // Good - only rebuilds when isLoading changes
   final isLoading = ref.watch(
     editTableFormProvider.select((state) => state.isLoading)
   );
   
   // Less efficient - rebuilds when any field changes
   final formState = ref.watch(editTableFormProvider);
   ```

2. **Debounce Field Changes if Needed**
   ```dart
   // Current: Updates on every keystroke
   // If needed: Could add debounce in _updateFormState()
   ```

3. **Lazy Provider Watching**
   ```dart
   // Only watch provider when needed
   // Don't watch in build() if not displayed
   ```

## Integration with Other Screens

### From ManageTables Screen
```dart
// Navigate to edit table with proper state initialization
context.push('/EditTable', extra: existingTable);

// The EditTableV2 widget will:
// 1. Receive existingTable as parameter
// 2. Call initializeFromTable() in initState
// 3. Form state is ready for user interaction
```

### From Menu Screen
```dart
// When coming back from menu, form state persists
// User can still access QR code, edit info, etc.
```

### Syncing with Analytics
```dart
// Tables list auto-updates via tablesProvider refresh
// Analytics screen watches same tablesProvider
// All screens see same data automatically
```
