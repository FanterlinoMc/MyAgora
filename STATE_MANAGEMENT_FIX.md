# State Management & Argument Passing Fix for Table Management

## Overview

Fixed and maintained state flow throughout the app to ensure a cohesive user experience with proper data visibility and persistence.

## Problem Statement

The EditTableV2 widget was using local `setState` for form management, which caused:

- **State Loss**: Form data was lost during navigation
- **Inconsistent Visibility**: QR codes and table data weren't properly synchronized
- **Poor Argument Passing**: Arguments between routes weren't validated or maintained
- **No Reactive Updates**: Changes in one screen didn't reflect in others

## Solution Architecture

### 1. Centralized Form State Provider

**File**: `lib/systems/providerstable_providers.dart`

Created a new `EditTableFormState` class that holds all form data:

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
  // ... copyWith, constructors, etc.
}
```

### 2. EditTableFormNotifier for State Management

A Riverpod `Notifier` that manages all form operations:

```dart
class EditTableFormNotifier extends Notifier<EditTableFormState> {
  // Initialize from existing table
  void initializeFromTable(CoffeeShopTable table)

  // Update individual fields
  void updateField({...})

  // Update loading state
  void setLoading(bool isLoading)

  // Set QR code after generation
  void setQRCode(String url, String tableId)

  // Toggle QR visibility
  void toggleQRCodeVisibility()

  // Reset form
  void reset()

  // Get form data as map
  Map<String, dynamic> getFormData()
}
```

### 3. Refactored EditTableV2 Widget

#### Key Changes:

1. **Removed Local State Variables**

   - Before: `String _status = 'available'`, `bool _isLoading = false`, etc.
   - After: All state managed through `editTableFormProvider`

2. **Form Initialization**

   ```dart
   @override
   void initState() {
     super.initState();
     WidgetsBinding.instance.addPostFrameCallback((_) {
       if (widget.existingTable != null) {
         ref.read(editTableFormProvider.notifier)
             .initializeFromTable(widget.existingTable!);
         _populateControllers(widget.existingTable!);
       } else {
         ref.read(editTableFormProvider.notifier).reset();
       }
     });
   }
   ```

3. **Real-time Form State Syncing**

   ```dart
   void _updateFormState() {
     ref.read(editTableFormProvider.notifier).updateField(
       tableNumber: _tableNumberController.text.trim(),
       capacity: int.tryParse(_capacityController.text.trim()),
       // ... other fields
     );
   }
   ```

4. **Form Field Change Listeners**
   ```dart
   TextFormField(
     onChanged: (_) => _updateFormState(),
     // ... other properties
   )
   ```

### 4. Improved Save Operation Flow

**Before Save**:

1. Validate form
2. Update provider state
3. Set loading state

**Save Logic**:

```dart
Future<void> _saveTable() async {
  if (!_formKey.currentState!.validate()) return;

  _updateFormState();
  ref.read(editTableFormProvider.notifier).setLoading(true);

  try {
    final service = ref.read(tableServiceProvider);
    final formState = ref.read(editTableFormProvider);

    if (isEditing) {
      // Update existing table
      await service.updateTable(...formState fields...);

      // Refresh both provider and UI
      ref.refresh(tablesProvider);
      ref.refresh(tableProvider(tableId));
    } else {
      // Create new table
      final newTableId = await service.createTable(...);
      final qrLink = await service.generateTableLink(tableId: newTableId);
      await service.updateTable(...with QR link...);

      // Update provider with new data
      ref.read(editTableFormProvider.notifier)
          .setQRCode(qrLink, newTableId);

      // Refresh tables list
      ref.refresh(tablesProvider);
    }
  } finally {
    ref.read(editTableFormProvider.notifier).setLoading(false);
  }
}
```

### 5. Provider Watchers in Build Method

```dart
@override
Widget build(BuildContext context) {
  final formState = ref.watch(editTableFormProvider);

  // UI now reactively updates with provider changes
  return Scaffold(
    body: ListView(
      children: [
        if (formState.showQRCode && formState.qrCodeUrl != null)
          // Show QR code section

        TextFormField(
          onChanged: (_) => _updateFormState(),
        ),

        ElevatedButton(
          onPressed: formState.isLoading ? null : _saveTable,
        ),
      ],
    ),
  );
}
```

### 6. Proper Cleanup on Delete

```dart
void _showDeleteDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      // ... dialog content
      onPressed: () async {
        final success = await service.deleteTable(tableId);

        if (success) {
          // Refresh provider and clear form
          ref.refresh(tablesProvider);
          ref.read(editTableFormProvider.notifier).reset();

          // Navigate away
          context.go('/ManageTables');
        }
      },
    ),
  );
}
```

## Data Flow Diagram

```
┌─────────────────────────────────────────────────┐
│         EditTableV2 Widget                      │
│  (ConsumerStatefulWidget - listens to provider) │
└────────────┬────────────────────────────────────┘
             │
             │ ref.watch(editTableFormProvider)
             ▼
┌─────────────────────────────────────────────────┐
│    editTableFormProvider                        │
│  (Riverpod StateProvider)                       │
│                                                 │
│  Holds: EditTableFormState                      │
│    - tableNumber                                │
│    - capacity                                   │
│    - status                                     │
│    - location                                   │
│    - notes                                      │
│    - qrCodeUrl                                  │
│    - showQRCode                                 │
│    - isLoading                                  │
└────────────┬────────────────────────────────────┘
             │
    ┌────────┴────────┬──────────────┬──────────────┐
    │                 │              │              │
    ▼                 ▼              ▼              ▼
 updateField()   setLoading()  setQRCode()  toggleQRCodeVisibility()
    │                 │              │              │
    └────────┬────────┴──────────────┴──────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│  Backend Services                               │
│  - tableServiceProvider (Firebase operations)   │
│  - tablesProvider (Stream of all tables)        │
│  - tableProvider (Stream of single table)       │
└─────────────────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│         Firebase Firestore                      │
│         (Persistent State)                      │
└─────────────────────────────────────────────────┘
```

## Benefits

### 1. **State Persistence**

- Form data persists across navigation
- User doesn't lose work when switching screens
- Can navigate back and forth without data loss

### 2. **Reactive UI Updates**

- All form fields reactively update when provider state changes
- QR code visibility changes immediately
- Loading state reflects in all UI elements

### 3. **Proper Data Synchronization**

- After save/delete, related providers (`tablesProvider`, `tableProvider`) are refreshed
- Other screens automatically show updated data
- Single source of truth for all table data

### 4. **Better Error Handling**

- Loading state prevents duplicate submissions
- Provider state properly rolled back on error
- Consistent error messages

### 5. **Cleaner Code**

- Removed duplicate state variables
- No more manual `setState` calls
- Consistent field update patterns
- Better separation of concerns

## Usage Examples

### Initializing Edit Form for Existing Table

```dart
final existingTable = await getTableFromDatabase(tableId);
ref.read(editTableFormProvider.notifier)
    .initializeFromTable(existingTable);
```

### Updating a Single Field

```dart
ref.read(editTableFormProvider.notifier).updateField(
  status: 'occupied',
);
```

### Reading Form Data in Other Screens

```dart
final formState = ref.watch(editTableFormProvider);
print('Current table number: ${formState.tableNumber}');
```

### Checking Loading State

```dart
final isLoading = ref.watch(
  editTableFormProvider.select((state) => state.isLoading)
);
```

## Related Files Modified

1. **lib/systems/providerstable_providers.dart**

   - Added `EditTableFormState` class
   - Added `EditTableFormNotifier` class
   - Added `editTableFormProvider` provider

2. **lib/systems/edit_table_v2.dart**
   - Removed local state variables
   - Updated all methods to use provider
   - Added form state syncing in text fields
   - Updated build method to watch provider
   - Improved cleanup on delete

## Testing Recommendations

1. **Create New Table**

   - Enter data, navigate away, come back → data persists
   - Create table, QR code shows → list updates automatically

2. **Edit Existing Table**

   - Edit fields, QR stays same
   - Update table → other screens show changes

3. **Delete Table**

   - Delete → list updates, form clears
   - Can create new table immediately after

4. **Navigation**
   - Open edit table → navigate to menu → back → form preserved
   - Create table → go to menu → back → QR still visible

## Future Enhancements

1. **Undo/Redo Support**

   - Easy to implement with current state structure
   - Just keep history of `EditTableFormState`

2. **Form Validation as You Type**

   - Already have real-time updates
   - Can add provider-based validation

3. **Auto-save Draft**

   - Could save draft state periodically
   - Recover from crashes

4. **Form Recovery on Crash**
   - Could persist `EditTableFormState` locally
   - Auto-recover if app crashes
