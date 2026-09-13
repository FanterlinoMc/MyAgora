import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../helpers/app_logger.dart';
import '../../../../Models/customer.dart';
import '../db_service.dart';

/// Repository for customer-specific database operations
class CustomerRepository {
  final SupabaseDBService _dbService = SupabaseDBService();
  static const String _table = 'customers';

  /// Create or update customer profile
  Future<CustomerModel?> upsertCustomer(CustomerModel customer) async {
    if (customer.id.isEmpty) return null;
    try {
      AppLogger.info('Upserting customer: ${customer.id}');
      final data = customer.toMap();

      final result = await Supabase.instance.client
          .from(_table)
          .upsert(data)
          .select();

      return result.isNotEmpty ? CustomerModel.fromMap(result.first) : null;
    } catch (e) {
      AppLogger.error('upsertCustomer failed: $e');
      rethrow;
    }
  }

  /// Create the customer row, or patch it, writing only the supplied fields.
  ///
  /// A null argument leaves that column as stored (or at its default on
  /// insert). [upsertCustomer] sends every column through
  /// `CustomerModel.toMap`, so a save without a photo blanked `photo_url`.
  /// PostgREST's merge-duplicates upsert updates only the columns in the
  /// payload, so the row is still created on first-run setup.
  Future<void> upsertCustomerFields({
    required String userId,
    String? name,
    String? phone,
    String? photoUrl,
    Map<String, dynamic>? metadata,
  }) async {
    if (userId.isEmpty) return;
    try {
      AppLogger.info('Upserting customer fields: $userId');
      final data = <String, dynamic>{
        'id': userId,
        if (name != null) 'name': name,
        if (phone != null) 'phone': phone,
        if (photoUrl != null) 'photo_url': photoUrl,
        if (metadata != null) 'metadata': metadata,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await Supabase.instance.client
          .from(_table)
          .upsert(data, onConflict: 'id');
    } catch (e) {
      AppLogger.error('upsertCustomerFields failed: $e');
      rethrow;
    }
  }

  /// Get customer by ID
  Future<CustomerModel?> getCustomerById(String userId) async {
    if (userId.isEmpty) return null;
    try {
      final results = await _dbService.select(
        table: _table,
        filters: {'id': userId},
        limit: 1,
      );
      return results.isNotEmpty ? CustomerModel.fromMap(results.first) : null;
    } catch (e) {
      AppLogger.error('getCustomerById failed: $e');
      return null;
    }
  }

  /// Stream customer profile
  Stream<CustomerModel?> streamCustomerById(String userId) {
    if (userId.isEmpty) return Stream.value(null);
    return Supabase.instance.client
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('id', userId)
        .map((data) => data.isNotEmpty ? CustomerModel.fromMap(data.first) : null);
  }
}
