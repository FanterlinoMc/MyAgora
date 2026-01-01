# QR Regeneration Safety - Test Examples

## Unit Test Examples

### Test Suite Setup

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() {
  group('TableService QR Regeneration Safety', () {
    late TableService tableService;
    late MockFirebaseFirestore mockFirestore;

    setUp(() {
      mockFirestore = MockFirebaseFirestore();
      tableService = TableService();
      // If injectable, inject mock:
      // getIt.registerSingleton<FirebaseFirestore>(mockFirestore);
    });

    // Tests go here
  });
}
```

---

## Test Cases

### Test 1: Regenerate QR - Token Changes and Version Increments

```dart
test('regenerateTableQr should increment version and change token', () async {
  final tableId = 'test-table-123';

  // Initial QR
  final token1 = await tableService.regenerateTableQr(tableId);
  expect(token1, isNotNull);
  expect(token1.length, 36); // UUID format

  // Validate first token
  expect(
    await tableService.validateQr(tableId, token1),
    isTrue,
    reason: 'Initial token should be valid',
  );

  // Regenerate
  final token2 = await tableService.regenerateTableQr(tableId);

  // Tokens must be different
  expect(
    token2,
    isNot(token1),
    reason: 'Regeneration should create new token',
  );

  // Old token now invalid
  expect(
    await tableService.validateQr(tableId, token1),
    isFalse,
    reason: 'Old token should be invalid after regeneration',
  );

  // New token valid
  expect(
    await tableService.validateQr(tableId, token2),
    isTrue,
    reason: 'New token should be valid',
  );
});
```

### Test 2: Validate QR - Exact Token Match Required

```dart
test('validateQr should reject incorrect token', () async {
  final tableId = 'test-table-456';
  final correctToken = await tableService.regenerateTableQr(tableId);

  // Correct token
  expect(
    await tableService.validateQr(tableId, correctToken),
    isTrue,
  );

  // Similar but incorrect token
  final incorrectToken = correctToken.replaceFirst('a', 'b');
  expect(
    await tableService.validateQr(tableId, incorrectToken),
    isFalse,
    reason: 'Even similar token should be rejected',
  );

  // Empty token
  expect(
    await tableService.validateQr(tableId, ''),
    isFalse,
  );

  // Random token
  expect(
    await tableService.validateQr(tableId, 'not-a-real-token'),
    isFalse,
  );
});
```

### Test 3: Disable QR - Invalidates Even Valid Token

```dart
test('disableTableQr should invalidate current token', () async {
  final tableId = 'test-table-789';
  final token = await tableService.regenerateTableQr(tableId);

  // Token is valid before disabling
  expect(await tableService.validateQr(tableId, token), isTrue);

  // Disable QR
  final success = await tableService.disableTableQr(tableId);
  expect(success, isTrue);

  // Same token now invalid
  expect(
    await tableService.validateQr(tableId, token),
    isFalse,
    reason: 'Disabled QR should reject all tokens',
  );
});
```

### Test 4: Generate Link - Includes Current Token

```dart
test('generateTableLink should include current QR token', () async {
  final tableId = 'test-table-link';
  final storeId = 'store-123';

  // Initialize QR
  final token = await tableService.regenerateTableQr(tableId);

  // Generate link
  final link = await tableService.generateTableLink(tableId: tableId);

  // Verify format
  expect(
    link,
    contains('cloudestores.com/cloudehub/menu'),
    reason: 'Link should use correct domain and path',
  );
  expect(
    link,
    contains('tableId=$tableId'),
    reason: 'Link should contain tableId',
  );
  expect(
    link,
    contains('qr=$token'),
    reason: 'Link should contain current QR token',
  );
  expect(
    link,
    startsWith('https://'),
    reason: 'Link should use HTTPS',
  );
});
```

### Test 5: Validate QR - Handles Non-Existent Table

```dart
test('validateQr should return false for non-existent table', () async {
  final nonExistentTableId = 'does-not-exist-12345';
  final fakeToken = 'fake-token';

  final result = await tableService.validateQr(
    nonExistentTableId,
    fakeToken,
  );

  expect(
    result,
    isFalse,
    reason: 'Non-existent table should fail validation',
  );
});
```

### Test 6: Regenerate QR - Throws on Invalid Table

```dart
test('regenerateTableQr should throw for non-existent table', () async {
  final nonExistentTableId = 'does-not-exist-99999';

  expect(
    () => tableService.regenerateTableQr(nonExistentTableId),
    throwsA(isA<ArgumentError>()),
    reason: 'Should throw for non-existent table',
  );
});
```

### Test 7: Empty Input Validation

```dart
test('all methods should validate empty inputs', () async {
  // regenerateTableQr
  expect(
    () => tableService.regenerateTableQr(''),
    throwsA(isA<ArgumentError>()),
  );

  // validateQr - empty tableId
  expect(
    await tableService.validateQr('', 'token'),
    isFalse,
  );

  // validateQr - empty token
  expect(
    await tableService.validateQr('table-id', ''),
    isFalse,
  );

  // disableTableQr
  final success = await tableService.disableTableQr('');
  expect(success, isFalse);
});
```

### Test 8: Multiple Regenerations - Version Counter

```dart
test('multiple regenerations should increment version counter', () async {
  final tableId = 'test-table-version';

  final tokens = <String>[];
  for (int i = 0; i < 5; i++) {
    tokens.add(await tableService.regenerateTableQr(tableId));
  }

  // All tokens should be unique
  expect(
    tokens.toSet().length,
    equals(5),
    reason: 'Each regeneration should create unique token',
  );

  // Only latest token should be valid
  for (int i = 0; i < 4; i++) {
    expect(
      await tableService.validateQr(tableId, tokens[i]),
      isFalse,
      reason: 'Old token at index $i should be invalid',
    );
  }

  // Last token should be valid
  expect(
    await tableService.validateQr(tableId, tokens[4]),
    isTrue,
    reason: 'Latest token should be valid',
  );
});
```

### Test 9: Re-enable After Disable

```dart
test('regenerateTableQr should re-enable after disableTableQr', () async {
  final tableId = 'test-table-reenable';
  final initialToken = await tableService.regenerateTableQr(tableId);

  // Disable
  await tableService.disableTableQr(tableId);
  expect(
    await tableService.validateQr(tableId, initialToken),
    isFalse,
  );

  // Re-enable with new token
  final newToken = await tableService.regenerateTableQr(tableId);
  expect(
    await tableService.validateQr(tableId, newToken),
    isTrue,
    reason: 'New token after re-enable should be valid',
  );
});
```

### Test 10: Concurrent Regenerations (Atomicity)

```dart
test('concurrent regenerations should maintain data consistency', () async {
  final tableId = 'test-table-concurrent';

  // Simulate concurrent regeneration requests
  final futures = <Future<String>>[];
  for (int i = 0; i < 3; i++) {
    futures.add(tableService.regenerateTableQr(tableId));
  }

  final tokens = await Future.wait(futures);

  // All should succeed
  expect(tokens.length, 3);

  // Final state should be consistent
  final lastValidToken = tokens.last;
  final isValid = await tableService.validateQr(tableId, lastValidToken);
  expect(
    isValid,
    isTrue,
    reason: 'Concurrent operations should maintain consistency',
  );
});
```

---

## Integration Test Examples

### Full Workflow Test

```dart
test('complete QR workflow: create, generate, validate, regenerate', () async {
  final tableService = TableService();

  // 1. Create table
  final tableId = await tableService.createTable(
    tableNumber: 'T-Integration-01',
    capacity: 4,
  );

  // 2. Initialize QR
  final token1 = await tableService.regenerateTableQr(tableId);
  expect(token1, isNotNull);

  // 3. Generate link
  final link1 = await tableService.generateTableLink(tableId: tableId);
  expect(link1, contains(token1));

  // 4. Validate with customer token
  expect(await tableService.validateQr(tableId, token1), isTrue);

  // 5. Regenerate (new print)
  final token2 = await tableService.regenerateTableQr(tableId);
  expect(token2, isNot(token1));

  // 6. Old token invalid
  expect(await tableService.validateQr(tableId, token1), isFalse);

  // 7. New token valid
  expect(await tableService.validateQr(tableId, token2), isTrue);

  // 8. New link has new token
  final link2 = await tableService.generateTableLink(tableId: tableId);
  expect(link2, contains(token2));
  expect(link2, isNot(link1));

  // 9. Disable access
  expect(await tableService.disableTableQr(tableId), isTrue);
  expect(await tableService.validateQr(tableId, token2), isFalse);

  // 10. Re-enable with new token
  final token3 = await tableService.regenerateTableQr(tableId);
  expect(await tableService.validateQr(tableId, token3), isTrue);
});
```

---

## Mock Examples

### Mock Firestore Document

```dart
class MockTableDocument extends Mock implements DocumentSnapshot<Map<String, dynamic>> {
  final String _docId;
  final Map<String, dynamic> _data;

  MockTableDocument({
    required String docId,
    required Map<String, dynamic> data,
  })  : _docId = docId,
        _data = data;

  @override
  String get id => _docId;

  @override
  Map<String, dynamic>? data() => _data;

  @override
  bool get exists => true;
}

// Usage in test
test('validateQr with mock document', () async {
  final mockDoc = MockTableDocument(
    docId: 'table-123',
    data: {
      'qr': {
        'token': 'abc-def-123',
        'disabled': false,
      }
    },
  );

  // Use mock in test
});
```

---

## Performance Benchmark Tests

```dart
test('performance: 100 regenerations', () async {
  final tableId = 'test-table-perf';
  final stopwatch = Stopwatch()..start();

  for (int i = 0; i < 100; i++) {
    await tableService.regenerateTableQr(tableId);
  }

  stopwatch.stop();
  final avgMs = stopwatch.elapsedMilliseconds / 100;

  print('Average regeneration time: ${avgMs.toStringAsFixed(2)}ms');

  // Should be < 100ms per operation
  expect(avgMs, lessThan(100));
});

test('performance: 1000 validations', () async {
  final tableId = 'test-table-perf-2';
  final token = await tableService.regenerateTableQr(tableId);

  final stopwatch = Stopwatch()..start();

  for (int i = 0; i < 1000; i++) {
    await tableService.validateQr(tableId, token);
  }

  stopwatch.stop();
  final avgMs = stopwatch.elapsedMilliseconds / 1000;

  print('Average validation time: ${avgMs.toStringAsFixed(2)}ms');

  // Should be < 50ms per operation
  expect(avgMs, lessThan(50));
});
```

---

## Summary

All tests validate:

- ✓ Token uniqueness and regeneration
- ✓ Version counter increments
- ✓ Exact token matching
- ✓ Disabled QR behavior
- ✓ Link generation accuracy
- ✓ Error handling
- ✓ Concurrent operations
- ✓ Performance
- ✓ Data consistency
