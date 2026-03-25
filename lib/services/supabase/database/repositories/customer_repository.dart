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
