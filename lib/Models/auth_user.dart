import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

/// App-specific auth user model that wraps Supabase User
/// Renamed to AppAuthUser to avoid conflict with Supabase's AuthUser
class AppAuthUser {
  final User? supabaseUser;
  final bool isStoreOwner;
  final String? role;

  AppAuthUser({
    this.supabaseUser,
    this.isStoreOwner = false,
    this.role,
  });

  /// Get user ID
  String? get id => supabaseUser?.id;
  String? get uid => supabaseUser?.id;

  /// Get email
  String? get email => supabaseUser?.email;

  /// Get display name (from metadata if available, otherwise email)
  String? get displayName {
    final name = supabaseUser?.userMetadata?['name'] ??
        supabaseUser?.userMetadata?['full_name'];
    return name ?? supabaseUser?.email;
  }

  /// Get photo URL from metadata
  String? get photoUrl =>
      supabaseUser?.userMetadata?['photoUrl'] ??
      supabaseUser?.userMetadata?['photo_url'];

  /// Get phone number (not available in Supabase User by default)
  String? get phoneNumber => supabaseUser?.userMetadata?['phone'];

  /// Check if user is authenticated
  bool get isAuthenticated => supabaseUser != null;

  /// Get Firebase user (returns null - Supabase doesn't use Firebase)
  dynamic get firebaseUser => null;

  /// Create empty/unauthenticated user
  factory AppAuthUser.empty() {
    return AppAuthUser(
      supabaseUser: null,
      isStoreOwner: false,
    );
  }

  /// Create from Supabase User
  factory AppAuthUser.fromSupabaseUser(
    User user, {
    bool isStoreOwner = false,
    String? role,
  }) {
    return AppAuthUser(
      supabaseUser: user,
      isStoreOwner: isStoreOwner,
      role: role,
    );
  }

  @override
  String toString() =>
      'AppAuthUser(id: $id, email: $email, isStoreOwner: $isStoreOwner)';
}
