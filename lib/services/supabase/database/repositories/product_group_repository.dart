import 'package:supabase_flutter/supabase_flutter.dart';

/// One of a store's product groups (`store_product_groups`).
class ProductGroup {
  const ProductGroup({
    required this.id,
    required this.name,
    required this.productCount,
  });

  final String id;
  final String name;

  /// Every product of the group, hidden ones included: a delete must move
  /// those too.
  final int productCount;
}

/// A group change the server refused.
enum ProductGroupRefusal { nameLength, nameTaken, limit, other }

/// Reads and changes a store's product groups.
///
/// Every change is one server function (20261202_store_product_groups.sql)
/// that carries the group's products with it in the same transaction. Nothing
/// here writes a group name to a product. On a database without that
/// migration the read throws, and the screen says so.
class ProductGroupRepository {
  SupabaseClient get _client => Supabase.instance.client;

  /// Mirrors the limits in the migration.
  static const int maxGroups = 20;
  static const int minNameLength = 2;
  static const int maxNameLength = 40;

  /// In the owner's order.
  Future<List<ProductGroup>> getGroups(String storeId) async {
    final rows = await _client
        .from('store_product_groups')
        .select('id, name, products(count)')
        .eq('store_id', storeId)
        .order('position', ascending: true);
    return <ProductGroup>[
      for (final row in rows)
        ProductGroup(
          id: row['id'].toString(),
          name: row['name'].toString(),
          productCount: _count(row['products']),
        ),
    ];
  }

  Future<void> add(String storeId, String name) => _client.rpc(
        'store_group_add',
        params: <String, dynamic>{'p_store_id': storeId, 'p_name': name},
      );

  Future<void> rename(String groupId, String name) => _client.rpc(
        'store_group_rename',
        params: <String, dynamic>{'p_group_id': groupId, 'p_name': name},
      );

  /// [moveTo] takes the group's products; the server refuses to delete a
  /// group that has any without it.
  Future<void> delete(String groupId, {String? moveTo}) => _client.rpc(
        'store_group_delete',
        params: <String, dynamic>{
          'p_group_id': groupId,
          'p_move_to': moveTo,
        },
      );

  /// [groupIds]: every group of the store, in the new order.
  Future<void> reorder(String storeId, List<String> groupIds) => _client.rpc(
        'store_groups_reorder',
        params: <String, dynamic>{
          'p_store_id': storeId,
          'p_group_ids': groupIds,
        },
      );

  static ProductGroupRefusal refusalOf(Object error) {
    if (error is! PostgrestException) return ProductGroupRefusal.other;
    return switch (error.message) {
      'group_name_length' => ProductGroupRefusal.nameLength,
      'group_name_taken' => ProductGroupRefusal.nameTaken,
      'group_limit' => ProductGroupRefusal.limit,
      _ => ProductGroupRefusal.other,
    };
  }

  /// PostgREST's embedded aggregate: `[{count: n}]`.
  static int _count(Object? embedded) {
    if (embedded is! List || embedded.isEmpty) return 0;
    final first = embedded.first;
    final count = first is Map ? first['count'] : null;
    return count is num ? count.toInt() : 0;
  }
}
