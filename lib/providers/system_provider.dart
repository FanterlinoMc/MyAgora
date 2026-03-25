import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase/supabase_client.dart';

/// Provider to track if the Supabase database is ready (tables created)
final supabaseSchemaReadyProvider = StateNotifierProvider<SupabaseSchemaNotifier, bool>((ref) {
  return SupabaseSchemaNotifier();
});

class SupabaseSchemaNotifier extends StateNotifier<bool> {
  SupabaseSchemaNotifier() : super(true) {
    checkReadiness();
  }

  Future<void> checkReadiness() async {
    final isReady = await SupabaseClientManager().checkSystemReadiness();
    state = isReady;
  }
}
