import 'package:supabase_flutter/supabase_flutter.dart';

class FirebaseAuthException implements Exception {
  final String code;
  final String? message;
  FirebaseAuthException({required this.code, this.message});
}

class FirebaseAuth {
  static final instance = FirebaseAuth();
  
  User? get currentUser => Supabase.instance.client.auth.currentUser;
  
  Stream<User?> authStateChanges() {
    return Supabase.instance.client.auth.onAuthStateChange.map((data) => data.session?.user);
  }
}

extension SupabaseUserCompat on User {
  String get uid => id;
}
