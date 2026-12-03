/// Supabase Configuration
/// Store your Supabase credentials securely
/// In production, use environment variables or secure config files
library;

class SupabaseConfig {
  /// Supabase Project URL
  /// Get this from your Supabase project settings
  /// Format: https://your-project-id.supabase.co
  static const String projectUrl = 'https://asafsxkxrogbzjkmajxq.supabase.co';

  /// Supabase Anonymous Key (Public Key)
  /// Get this from your Supabase project settings
  /// This is safe to expose in the client app
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFzYWZzeGt4cm9nYnpqa21hanhxIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM0MzQ1ODAsImV4cCI6MjA4OTAxMDU4MH0.aLX9pKTEXZnf3Dhq4SPUH6O5RmGHEe0YaCL-AEA5k0M';

  /// API Request Timeout (seconds)
  static const int requestTimeout = 30;
}
