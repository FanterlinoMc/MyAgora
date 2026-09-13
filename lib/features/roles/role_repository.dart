import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/app_logger.dart';

class UserOnboardingProfile {
  final String userId;
  final String? role;
  final bool hasCustomerProfile;
  final bool hasStoreProfile;
  final bool roleLoadedFromUserRoles;

  const UserOnboardingProfile({
    required this.userId,
    required this.role,
    required this.hasCustomerProfile,
    required this.hasStoreProfile,
    required this.roleLoadedFromUserRoles,
  });
}

class RoleRepository {
  final SupabaseClient _client;

  RoleRepository(this._client);

  /// Queries the user's role and onboarding-related profile state from
  /// Supabase using a fresh read after login / app resume.
  Future<String?> getUserRole(String userId) async {
    final profile = await fetchUserOnboardingProfile(userId);
    return profile.role;
  }

  Future<UserOnboardingProfile> fetchUserOnboardingProfile(String userId) async {
    try {
      final results = await Future.wait<dynamic>([
        _fetchRoleRows(userId),
        _client.from('users').select('role').eq('id', userId).maybeSingle(),
        _client.from('customers').select('id').eq('id', userId).limit(1),
        _client.from('stores').select('id').eq('owner_id', userId).limit(1),
      ]);

      final roleRows = (results[0] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final userRow = results[1] as Map<String, dynamic>?;
      final customerRows = (results[2] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final storeRows = (results[3] as List<dynamic>)
          .cast<Map<String, dynamic>>();

      if (roleRows.length > 1) {
        throw StateError('Duplicate user_roles rows found for user $userId');
      }

      final roleFromUserRoles =
          roleRows.isNotEmpty ? roleRows.first['role'] as String? : null;
      final roleFromUsers = userRow?['role'] as String?;
      final resolvedRole = roleFromUserRoles ??
          _fallbackRoleFromUsers(
            roleFromUsers,
            hasCustomerProfile: customerRows.isNotEmpty,
            hasStoreProfile: storeRows.isNotEmpty,
          );

      return UserOnboardingProfile(
        userId: userId,
        role: resolvedRole,
        hasCustomerProfile: customerRows.isNotEmpty,
        hasStoreProfile: storeRows.isNotEmpty,
        roleLoadedFromUserRoles: roleFromUserRoles != null,
      );
    } catch (e, st) {
      AppLogger.error(
        'Failed to fetch onboarding profile for user $userId: $e',
        e,
        st,
      );
      rethrow;
    }
  }

  /// Upserts the user's role into both role tables so re-sign-in remains
  /// stable even if one source is temporarily out of sync.
  Future<void> setUserRole(String userId, String role) async {
    final user = _client.auth.currentUser;
    final resolvedName = user?.userMetadata?['full_name'] ??
        user?.userMetadata?['name'];
    final resolvedPhoto = user?.userMetadata?['avatar_url'] ??
        user?.userMetadata?['picture'];

    // Google's name and photo only fill a gap. Every role write used to send
    // them, so choosing a role again (or a setup form's "switch role")
    // reverted a name the user had typed. Read the row first and send each
    // field only when the stored value is empty or the row does not exist yet.
    // If the read fails, send neither: a stale Google value is not worth
    // overwriting a real one.
    bool fillName = false;
    bool fillPhoto = false;
    try {
      final existing = await _client
          .from('users')
          .select('name,photo_url')
          .eq('id', userId)
          .maybeSingle();
      fillName = _isBlank(existing?['name']);
      fillPhoto = _isBlank(existing?['photo_url']);
    } catch (e, st) {
      AppLogger.error(
        'setUserRole: could not read users row for $userId, keeping name and photo as stored: $e',
        e,
        st,
      );
    }

    final userUpsert = <String, dynamic>{
      'id': userId,
      'role': role,
      if (user?.email != null) 'email': user!.email,
      if (fillName && !_isBlank(resolvedName)) 'name': resolvedName,
      if (fillPhoto && !_isBlank(resolvedPhoto)) 'photo_url': resolvedPhoto,
    };

    await Future.wait([
      _client.from('user_roles').upsert(
        {
          'user_id': userId,
          'role': role,
        },
        onConflict: 'user_id',
      ),
      _client.from('users').upsert(
        userUpsert,
        onConflict: 'id',
      ),
    ]);
  }

  Future<List<Map<String, dynamic>>> _fetchRoleRows(String userId) async {
    final response = await _client
        .from('user_roles')
        .select('role')
        .eq('user_id', userId)
        .limit(2);
    return response.cast<Map<String, dynamic>>();
  }

  static bool _isBlank(Object? value) =>
      value == null || value.toString().trim().isEmpty;

  String? _fallbackRoleFromUsers(
    String? role, {
    required bool hasCustomerProfile,
    required bool hasStoreProfile,
  }) {
    if (role == 'customer' && hasCustomerProfile) {
      return role;
    }
    if (role == 'store_owner' && hasStoreProfile) {
      return role;
    }
    return null;
  }
}
