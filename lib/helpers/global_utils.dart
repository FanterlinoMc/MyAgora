import '/services/supabase/supabase_client.dart';

/// Global utility getters to maintain compatibility across the project
/// without needing to define these variables in every file.
/// These now use Supabase instead of Firebase

String? get uid => SupabaseClientManager().userId;
String? get fUserP => SupabaseClientManager().user?.userMetadata?['photoURL'] as String?;
String? get fUserN => SupabaseClientManager().user?.userMetadata?['displayName'] as String?;
String? get fUserE => SupabaseClientManager().user?.email;
String? get fUserPhone => SupabaseClientManager().user?.phone;
