// lib/features/product/providers/product_repository_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/firebase_providers.dart';
import '../data/product_repository.dart';

/// Provides the ProductRepository instance with injected dependencies
final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return ProductRepository(firestore);
});
