// The one place the device writes or removes its push token.
//
// ─────────────────────────────────────────────────────────────────────────────
// THE CONTRACT (device side, 2026-09-26). Nothing below exists in the database
// yet: `eng-backend` writes the migration. Until it does, every call here
// degrades to silence — the app keeps working, no token is stored, and no
// error reaches the reader.
//
// Two RPCs, because an RPC lets the server own `user_id` (from `auth.uid()`),
// `created_at` and `last_seen_at`, and lets a token be replaced without the
// device needing to know whether the row already exists:
//
//   public.register_push_token(
//     p_token       text,     -- the FCM registration token
//     p_platform    text,     -- 'android' | 'ios' | 'web'
//     p_app_version text,     -- AppConfig.appVersion, e.g. '1.0.0'
//     p_locale      text      -- 'en' | 'ar', the app locale, for the sender
//   ) returns void            -- (a row or json envelope is fine too; unread)
//
//   public.delete_push_token(p_token text) returns void
//
// Requirements the device depends on:
//   * `register_push_token` is an UPSERT on the token (the token is unique, and
//     one device has exactly one). Re-registering the same token for the same
//     user must only move `last_seen_at`, never duplicate the row, and must
//     move `user_id` when the same browser or phone signs in as someone else.
//   * `delete_push_token` must work for a session whose JWT has **already
//     gone**: `AuthChangeEvent.signedOut` fires after sign-out completes, so
//     the delete runs as `anon`. Key it on the token alone (the token is the
//     capability — whoever holds it can already receive that device's pushes),
//     or accept `auth.uid() is null`. If it is `user_id`-scoped instead, a
//     signed-out device cannot clean up and the row is left to the two
//     backstops below.
//   * `push_tokens.user_id references auth.users(id) on delete cascade`, so
//     deleting an account takes its tokens with it.
//   * the sender prunes on FCM `UNREGISTERED` / `NotRegistered`, which is the
//     only thing that catches a device killed before it could sign out. The
//     device also calls `FirebaseMessaging.deleteToken()` on sign-out, so the
//     token stops working immediately even when the row survives.
//   * RLS: own rows only for select; the writes go through these two
//     `security definer` functions, so no client needs insert or update.
//
// What a token row MUST carry: `user_id`, `token`, `platform`, `app_version`,
// `locale`, `created_at`, `last_seen_at`.
//
// What it must NOT carry, because push does not need it and it would turn a
// delivery table into a device register: no device model, manufacturer, OS
// build or screen size; no advertising or vendor id; no installation id beyond
// the FCM token itself; no IP address or coordinates; no email or phone; no
// session or access token. `app_version` and `locale` are in because the sender
// needs them — the language a notification is written in, and whether a payload
// shape is safe for that build. Nothing here is ever logged: the token is a
// send capability, so this file logs that a write happened, never what.
// ─────────────────────────────────────────────────────────────────────────────

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/app_logger.dart';

class PushTokenRepository {
  const PushTokenRepository();

  /// The RPC that stores (upserts) this device's token for the signed-in user.
  static const String registerRpc = 'register_push_token';

  /// The RPC that removes a token, on sign-out or account deletion.
  static const String deleteRpc = 'delete_push_token';

  /// Every answer that means "this database does not have the token store (or
  /// will not let this session write it)". Each one degrades to silence and is
  /// never retried:
  ///   PGRST202  the function is not in the schema cache (not deployed)
  ///   PGRST203  an overloaded function could not be resolved
  ///   PGRST205  the table is not in the schema cache
  ///   42883     undefined_function
  ///   42P01     undefined_table
  ///   42501     insufficient_privilege (RLS refused, e.g. signed out)
  static const Set<String> absentOrRefusedCodes = <String>{
    'PGRST202',
    'PGRST203',
    'PGRST205',
    '42883',
    '42P01',
    '42501',
  };

  /// Stores [token] for the signed-in user. Returns true only when the row is
  /// known to be stored.
  Future<bool> register({
    required String token,
    required String platform,
    required String appVersion,
    required String locale,
  }) async {
    return _call(
      registerRpc,
      <String, dynamic>{
        'p_token': token,
        'p_platform': platform,
        'p_app_version': appVersion,
        'p_locale': locale,
      },
      'register',
    );
  }

  /// Removes [token] wherever it is stored. Returns true only when the row is
  /// known to be gone.
  Future<bool> forget(String token) async {
    return _call(
      deleteRpc,
      <String, dynamic>{'p_token': token},
      'delete',
    );
  }

  Future<bool> _call(
    String rpc,
    Map<String, dynamic> params,
    String what,
  ) async {
    final SupabaseClient? client = _client();
    if (client == null) {
      return false;
    }
    try {
      await client.rpc<dynamic>(rpc, params: params);
      // Never log the token itself.
      AppLogger.debug('Push token $what stored via $rpc()');
      return true;
    } catch (error) {
      if (isAbsentOrRefused(error)) {
        AppLogger.debug(
          'Push token $what skipped: $rpc() is not available on this database',
        );
        return false;
      }
      // A network failure or an unexpected answer. Warning, never
      // AppLogger.error: error/wtf raise a non-fatal Crashlytics report, and a
      // push token that did not store is not a crash.
      AppLogger.warning('Push token $what failed: $error');
      return false;
    }
  }

  /// True when [error] means the token store is absent or refused this write.
  bool isAbsentOrRefused(Object error) {
    if (error is PostgrestException) {
      final String? code = error.code;
      if (code != null && absentOrRefusedCodes.contains(code)) {
        return true;
      }
      final String message = error.message.toLowerCase();
      return message.contains(registerRpc) ||
          message.contains(deleteRpc) ||
          message.contains('push_tokens');
    }
    return false;
  }

  SupabaseClient? _client() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      // Supabase was never initialised in this isolate (the FCM background
      // handler runs in its own). Nothing to write to.
      return null;
    }
  }
}
