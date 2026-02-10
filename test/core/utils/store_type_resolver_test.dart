// test/core/utils/store_type_resolver_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:Myagoraz/core/utils/store_type_resolver.dart';
import 'package:Myagoraz/core/constants/store_categories.dart';

void main() {
  group('ProductTypeResolver', () {
    group('Deliverable Categories', () {
      for (final category in deliverableCategories) {
        test('should resolve "$category" to ProductType.delivery', () {
          final result = resolveProductType(category);
          expect(result, equals(ProductType.delivery));
        });
      }
    });

    group('In-Store Categories', () {
      for (final category in inStoreCategories) {
        test('should resolve "$category" to ProductType.inStore', () {
          final result = resolveProductType(category);
          expect(result, equals(ProductType.inStore));
        });
      }
    });

    group('Unknown Categories', () {
      test('should throw exception for unknown category', () {
        expect(
          () => resolveProductType('Unknown Category'),
          throwsA(isA<Exception>()),
        );
      });

      test('should throw exception with descriptive message', () {
        try {
          resolveProductType('Invalid');
          fail('Should have thrown an exception');
        } catch (e) {
          expect(e.toString(), contains('Unknown category: Invalid'));
        }
      });
    });

    group('Edge Cases', () {
      test('should be case-sensitive', () {
        expect(
          () => resolveProductType('fashion'), // lowercase
          throwsA(isA<Exception>()),
        );
      });

      test('should not accept empty string', () {
        expect(
          () => resolveProductType(''),
          throwsA(isA<Exception>()),
        );
      });
    });
  });
}
