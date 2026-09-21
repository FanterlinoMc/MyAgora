// Delete my account — the data half.
//
// Google Play requires an in-app way to delete an account (CTO, 2026-09-21).
// The whole erasure happens server-side in one call:
// `public.delete_my_account(p_confirm boolean, p_close_stores boolean)`
// (`supabase/migrations/20260921_delete_my_account.sql`). There is no
// `p_user_id` and there must never be one — the function acts on `auth.uid()`
// and nothing else — so this file sends consent, not an identity.
//
// THE CONTRACT (backend's report, 2026-09-21, "The client contract for
// accounts"), followed exactly:
//   · call with `{'p_confirm': true}`, decode with
//     `MarketplaceOperationResult.fromMap`;
//   · `store_owner_must_close_store` → `data['stores']` names the shops; ask,
//     then call again with `p_close_stores: true`;
//   · `store_has_open_orders` → `data['open_orders']`; a retry cannot help;
//   · `unauthorized` → the session is gone;
//   · `account_delete_internal_failure` → nothing was changed, a retry may;
//   · `confirmation_required` → a bug in THIS file (we sent `p_confirm` false
//     or null) and nothing was written. It is never shown raw; it is folded
//     into the generic "nothing was changed" outcome.
//   · PGRST202 / PGRST203 / 42883 → the migration is not applied. The entry
//     point is hidden; no error is shown and no dead button is drawn.
//
// TWO THINGS WORTH KNOWING
//   · **The availability probe is a real call, and it is safe.** There is no
//     other way to know the function exists, so `isAvailable` calls it with
//     `p_confirm: false`. The migration's confirmation guard returns the
//     `confirmation_required` envelope *before* the first DELETE
//     (20260921_delete_my_account.sql, the "guard: explicit confirmation"
//     block, ahead of every write), so the probe cannot delete anything. It
//     resolves once per app run: applying the migration while the app is open
//     needs a restart before the row appears.
//   · **`data` is decoded on a refusal too.** `MarketplaceOperationResult
//     .fromMap` runs its decoder before it looks at `success`, which is what
//     lets the two refusals above carry their payloads.
//
// The envelope's `warnings` are English server copy and are NOT localised:
// nothing here returns their text. Only the code before the first colon is
// read, and the screen keys its own bilingual sentence off that.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../services/marketplace/operation_result.dart';
import '../../../services/supabase/database/db_service.dart';

const String _deleteAccountFunction = 'delete_my_account';

/// The warning code that means the account is gone but orders the shopper was
/// still waiting for were left with their stores, anonymised.
const String deleteAccountOpenOrdersWarning = 'open_orders_anonymised';

/// "That function is not there" — the three codes the money path already
/// treats as "the migration is not applied yet" (CLAUDE.md, Pending).
///
/// Declared here rather than imported from the café's `cafeIsMissingFunction`:
/// that file is another team's, and this is one line.
bool deleteAccountFunctionMissing(Object error) {
  if (error is! PostgrestException) return false;
  final code = error.code ?? '';
  return code == 'PGRST202' || code == 'PGRST203' || code == '42883';
}

/// A shop the account owns, as the refusal names it.
@immutable
class DeleteAccountStore {
  final String id;

  /// `business_name` as stored. It can be empty — the column has no NOT NULL
  /// behind it and the refusal does not coalesce — so the screen falls back to
  /// a generic noun rather than printing nothing or "null".
  final String name;

  const DeleteAccountStore({required this.id, required this.name});
}

enum DeleteAccountOutcomeKind {
  /// The account is gone. The caller must sign out, whatever else it does.
  deleted,

  /// A live shop must be closed first, and the user has not said so yet.
  mustCloseStores,

  /// Someone is waiting for an order from a shop this account owns. No flag
  /// overrides this; a retry cannot help.
  storeHasOpenOrders,

  /// No session. Nothing was written.
  sessionGone,

  /// Nothing was changed. A retry may work.
  failed,
}

@immutable
class DeleteAccountOutcome {
  final DeleteAccountOutcomeKind kind;

  /// Set only for [DeleteAccountOutcomeKind.mustCloseStores].
  final List<DeleteAccountStore> stores;

  /// Set only for [DeleteAccountOutcomeKind.storeHasOpenOrders]: one printable
  /// reference per unfinished order.
  final List<String> openOrderRefs;

  /// Set only on [DeleteAccountOutcomeKind.deleted]: the account had orders of
  /// its own still in flight, which stayed with their stores without the
  /// shopper's name, phone or address.
  final bool openOrdersAnonymised;

  const DeleteAccountOutcome._({
    required this.kind,
    this.stores = const <DeleteAccountStore>[],
    this.openOrderRefs = const <String>[],
    this.openOrdersAnonymised = false,
  });

  const DeleteAccountOutcome.deleted({bool openOrdersAnonymised = false})
      : this._(
          kind: DeleteAccountOutcomeKind.deleted,
          openOrdersAnonymised: openOrdersAnonymised,
        );

  const DeleteAccountOutcome.mustCloseStores(List<DeleteAccountStore> stores)
      : this._(kind: DeleteAccountOutcomeKind.mustCloseStores, stores: stores);

  const DeleteAccountOutcome.storeHasOpenOrders(List<String> openOrderRefs)
      : this._(
          kind: DeleteAccountOutcomeKind.storeHasOpenOrders,
          openOrderRefs: openOrderRefs,
        );

  const DeleteAccountOutcome.sessionGone()
      : this._(kind: DeleteAccountOutcomeKind.sessionGone);

  const DeleteAccountOutcome.failed()
      : this._(kind: DeleteAccountOutcomeKind.failed);
}

class DeleteAccountService {
  final SupabaseDBService _db;

  DeleteAccountService({SupabaseDBService? db})
      : _db = db ?? SupabaseDBService();

  /// Is the migration applied? See the header: this asks the function itself,
  /// with the confirmation withheld, which the function refuses before it
  /// writes anything.
  ///
  /// Anything other than the three "no such function" codes counts as present:
  /// a flat network is a reason to fail the action later, not a reason to hide
  /// a feature the database may well have.
  Future<bool> isAvailable() async {
    try {
      await _db.rpc(
        functionName: _deleteAccountFunction,
        params: const <String, dynamic>{'p_confirm': false},
      );
      return true;
    } catch (error) {
      return !deleteAccountFunctionMissing(error);
    }
  }

  /// The real call. [closeStores] is sent only when the user has read the
  /// shops' names and agreed they close for good.
  Future<DeleteAccountOutcome> delete({bool closeStores = false}) async {
    dynamic response;
    try {
      response = await _db.rpc(
        functionName: _deleteAccountFunction,
        params: <String, dynamic>{
          'p_confirm': true,
          if (closeStores) 'p_close_stores': true,
        },
      );
    } catch (error) {
      // Including the missing-function codes: the row should not have been
      // drawn at all, and "nothing was changed" is still the truth.
      return const DeleteAccountOutcome.failed();
    }

    // `rpc` returns `dynamic`. A shape we do not recognise is a failure, not a
    // crash.
    if (response is! Map) return const DeleteAccountOutcome.failed();

    final result = MarketplaceOperationResult<Map<String, dynamic>>.fromMap(
      Map<String, dynamic>.from(response),
      (raw) => raw is Map ? Map<String, dynamic>.from(raw) : null,
    );

    if (result.success) {
      return DeleteAccountOutcome.deleted(
        openOrdersAnonymised: result.warnings.any(
          (warning) => _warningCode(warning) == deleteAccountOpenOrdersWarning,
        ),
      );
    }

    final data = result.data ?? const <String, dynamic>{};

    switch (result.error?.code) {
      case 'store_owner_must_close_store':
        return DeleteAccountOutcome.mustCloseStores(_storesFrom(data['stores']));
      case 'store_has_open_orders':
        return DeleteAccountOutcome.storeHasOpenOrders(
          _orderRefsFrom(data['open_orders']),
        );
      case 'unauthorized':
        return const DeleteAccountOutcome.sessionGone();
      default:
        // `account_delete_internal_failure`, `confirmation_required` (our own
        // bug, never shown raw) and anything unknown: the function is
        // all-or-nothing, so nothing was changed.
        return const DeleteAccountOutcome.failed();
    }
  }
}

/// The code in front of `'<code>: <sentence>'`.
String _warningCode(String warning) {
  final colon = warning.indexOf(':');
  return (colon < 0 ? warning : warning.substring(0, colon)).trim();
}

List<DeleteAccountStore> _storesFrom(dynamic raw) {
  if (raw is! List) return const <DeleteAccountStore>[];

  final stores = <DeleteAccountStore>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    stores.add(
      DeleteAccountStore(
        id: entry['id']?.toString().trim() ?? '',
        name: entry['business_name']?.toString().trim() ?? '',
      ),
    );
  }
  return stores;
}

/// One printable reference per order.
///
/// `order_number` is built into the payload without a COALESCE, so it can
/// arrive null or blank; the first block of the uuid is the fallback, because
/// a bare "#" in front of an owner whose till is waiting is worse than a short
/// id they can search for.
List<String> _orderRefsFrom(dynamic raw) {
  if (raw is! List) return const <String>[];

  final refs = <String>[];
  for (final entry in raw) {
    if (entry is! Map) continue;

    final number = entry['order_number']?.toString().trim() ?? '';
    if (number.isNotEmpty) {
      refs.add(number);
      continue;
    }

    final id = entry['order_id']?.toString().trim() ?? '';
    if (id.isEmpty) continue;
    refs.add(id.split('-').first);
  }
  return refs;
}

final deleteAccountServiceProvider = Provider<DeleteAccountService>(
  (ref) => DeleteAccountService(),
);

/// Whether `delete_my_account` exists on this database.
///
/// Deliberately not `autoDispose`: the answer cannot change while the app
/// runs, and one probe per run is enough. The cost is that applying the
/// migration mid-session needs a restart before the row appears.
final deleteAccountAvailableProvider = FutureProvider<bool>(
  (ref) => ref.watch(deleteAccountServiceProvider).isAvailable(),
);
