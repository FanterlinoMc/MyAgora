import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for user-related database operations
/// Handles fetching, creating, updating user profiles and data
class UserRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _table = 'users';

  /// Create a new user in the database
  Future<Map<String, dynamic>> createUser({
    required String userId,
    required String email,
    required String phone,
    required String name,
    String? photoUrl,
    required String role, // 'customer', 'store_owner', 'admin'
    Map<String, dynamic>? metadata,
  }) async {
    try {
      AppLogger.info('Creating user: $userId');

      final data = {
        'id': userId,
        'email': email,
        'phone': phone,
        'name': name,
        'photo_url': photoUrl,
        'role': role,
        'metadata': metadata ?? {},
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
        'is_active': true,
      };

      final result = await _dbService.insert(table: _table, data: data);
      
      if (result == null) {
        throw Exception('Failed to create user record: Database returned no data.');
      }

      AppLogger.info('User created successfully: $userId');
      return result;
    } catch (e) {
      AppLogger.error('Failed to create user: $e');
      rethrow;
    }
  }

  /// Get user by ID.
  /// Returns null if the user or the 'users' table doesn't exist.
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final results = await _dbService.select(
        table: _table,
        filters: {'id': userId},
        limit: 1,
      );
      return results.isNotEmpty ? results.first : null;
    } catch (e) {
      AppLogger.error('getUserById failed: $e');
      rethrow;
    }
  }

  /// Get user by email.
  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    try {
      final results = await _dbService.select(
        table: _table,
        filters: {'email': email},
        limit: 1,
      );
      return results.isNotEmpty ? results.first : null;
    } catch (e) {
      AppLogger.error('getUserByEmail failed: $e');
      rethrow;
    }
  }

  /// Update user profile.
  Future<Map<String, dynamic>?> updateUser({
    required String userId,
    String? name,
    String? email,
    String? phone,
    String? photoUrl,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      AppLogger.info('Updating user: $userId');
      final updates = <String, dynamic>{
        if (name != null) 'name': name,
        if (email != null) 'email': email,
        if (phone != null) 'phone': phone,
        if (photoUrl != null) 'photo_url': photoUrl,
        if (metadata != null) 'metadata': metadata,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final result = await _dbService.update(
        table: _table,
        data: updates,
        filters: {'id': userId},
        returnData: true,
      );

      return result?.isNotEmpty == true ? result!.first : null;
    } catch (e) {
      AppLogger.error('updateUser failed: $e');
      rethrow;
    }
  }

  /// Update user role.
  Future<void> updateUserRole({
    required String userId,
    required String newRole,
  }) async {
    try {
      AppLogger.info('Updating role for user: $userId to $newRole');
      await _dbService.update(
        table: _table,
        data: {
          'role': newRole,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': userId},
        returnData: false,
      );
    } catch (e) {
      AppLogger.error('updateUserRole failed: $e');
      rethrow;
    }
  }

  /// Deactivate user account.
  Future<void> deactivateUser(String userId) async {
    try {
      await _dbService.update(
        table: _table,
        data: {
          'is_active': false,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': userId},
        returnData: false,
      );
    } catch (e) {
      AppLogger.error('deactivateUser failed: $e');
      rethrow;
    }
  }

  /// Delete user (hard delete).
  Future<void> deleteUser(String userId) async {
    try {
      await _dbService.delete(
        table: _table,
        filters: {'id': userId},
      );
    } catch (e) {
      AppLogger.error('deleteUser failed: $e');
      rethrow;
    }
  }

  /// Get all users with a specific role.
  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      return await _dbService.select(
        table: _table,
        filters: {'role': role},
      );
    } catch (e) {
      AppLogger.error('getUsersByRole failed: $e');
      rethrow;
    }
  }

  /// Search users by name or email.
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final results = await _dbService.select(table: _table);
      if (results.isEmpty) return [];

      return results.where((user) {
        final name = user['name']?.toString().toLowerCase() ?? '';
        final email = user['email']?.toString().toLowerCase() ?? '';
        final search = query.toLowerCase();
        return name.contains(search) || email.contains(search);
      }).toList();
    } catch (e) {
      AppLogger.error('searchUsers failed: $e');
      rethrow;
    }
  }

  /// Check if user exists.
  Future<bool> userExists(String userId) async {
    try {
      return await _dbService.exists(
        table: _table,
        filters: {'id': userId},
      );
    } catch (e) {
      AppLogger.error('userExists failed: $e');
      rethrow;
    }
  }

  /// Get user count.
  Future<int> getUserCount() async {
    try {
      return await _dbService.count(table: _table);
    } catch (e) {
      AppLogger.error('getUserCount failed: $e');
      rethrow;
    }
  }

  /// Listen to user updates in real-time
  /// NOTE: Real-time functionality requires proper setup in your Supabase database
  /// This method is commented out as the real-time subscription pattern has changed
  /// For now, consider using polling with the select() method or webhook integrations
  /*
  Stream<PostgresChangePayload> onUserChanges() {
    return _dbService.onTableChange(table: _table);
  }
  */
  /// Ensure a user record exists in the public.users table.
  /// If it doesn't exist, it creates a basic record.
  Future<void> ensureUserExists(String userId, {String? email, String? name}) async {
    try {
      final authUser = Supabase.instance.client.auth.currentUser;
      final resolvedEmail = (email != null && email.trim().isNotEmpty)
          ? email.trim()
          : (authUser?.email ?? '');
      final resolvedName = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : (authUser?.userMetadata?['name']?.toString().trim().isNotEmpty == true
                ? authUser!.userMetadata!['name'].toString().trim()
                : authUser?.userMetadata?['full_name']?.toString().trim().isNotEmpty ==
                        true
                    ? authUser!.userMetadata!['full_name'].toString().trim()
                    : '');
      final exists = await userExists(userId);
      if (!exists) {
        AppLogger.info('User $userId missing from public.users, creating basic record...');
        await _dbService.upsert(
          table: _table,
          data: {
            'id': userId,
            'email': resolvedEmail,
            'name': resolvedName,
            'role': 'customer',
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
            'is_active': true,
          },
          onConflict: 'id',
          returnData: false,
        );
      }
    } catch (e) {
      AppLogger.error('ensureUserExists failed: $e');
      // If it fails because of a race condition (user was created in the meantime), we can ignore it
    }
  }
}
