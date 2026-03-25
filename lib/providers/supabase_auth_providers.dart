import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Raw stream of Supabase auth changes.
/// This is a base provider and should NOT import router or high-level logic.
final supabaseUserStreamProvider = StreamProvider<User?>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange.map((data) => data.session?.user);
});

/// Current authenticated user ID provider - reactive and safe.
/// This is a base provider and should NOT import router or high-level logic.
final currentUserIdProvider = Provider<String?>((ref) {
  final user = ref.watch(supabaseUserStreamProvider).value;
  return user?.id;
});
