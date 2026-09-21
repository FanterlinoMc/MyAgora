import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'providers.dart';
import 'servicestable_service.dart';
import 'table_models.dart';

// ==================== SERVICE PROVIDER ====================
final tableServiceProvider = Provider<TableService>((ref) {
  return TableService();
});

// ==================== STORE TABLES ====================
final tablesProvider = StreamProvider.autoDispose<List<CoffeeShopTable>>((ref) {
  final service = ref.watch(tableServiceProvider);
  return service.getTablesStream();
});

// ==================== SINGLE TABLE ====================
final tableProvider =
    StreamProvider.autoDispose.family<CoffeeShopTable?, String>((ref, tableId) {
  final service = ref.watch(tableServiceProvider);
  return service.getTableStream(tableId);
});

// ==================== TABLE STATISTICS ====================
final tableStatsProvider = StreamProvider.autoDispose<Map<String, int>>((ref) {
  final prioritiesAsync = ref.watch(tablePrioritiesProvider);
  return prioritiesAsync.when(
    data: (priorities) async* {
      final stats = <String, int>{
        'available': 0,
        'occupied': 0,
        'reserved': 0,
        'out_of_order': 0,
      };
      for (final priority in priorities) {
        final status = priority.table.status;
        if (stats.containsKey(status)) {
          stats[status] = stats[status]! + 1;
        }
      }
      yield stats;
    },
    loading: () async* {
      yield {
        'available': 0,
        'occupied': 0,
        'reserved': 0,
        'out_of_order': 0,
      };
    },
    error: (_, __) async* {
      yield {
        'available': 0,
        'occupied': 0,
        'reserved': 0,
        'out_of_order': 0,
      };
    },
  );
});

// ==================== SELECTED TABLE ====================
final selectedTableProvider = StateProvider<CoffeeShopTable?>((ref) => null);

// ==================== EDIT TABLE FORM STATE ====================
/// Holds form state for table editing to maintain consistency across navigation
class EditTableFormState {
  final String tableNumber;
  final int? capacity;
  final String status;
  final String? location;
  final String? notes;
  final String? qrCodeUrl;
  final String? generatedTableId;
  final bool showQRCode;
  final bool isLoading;

  /// The table's code is switched off (`metadata.qr.disabled`), so guests
  /// cannot order with it. Set from `TableService.ensureTableQr`.
  final bool qrDisabled;

  const EditTableFormState({
    this.tableNumber = '',
    this.capacity,
    this.status = 'available',
    this.location,
    this.notes,
    this.qrCodeUrl,
    this.generatedTableId,
    this.showQRCode = false,
    this.isLoading = false,
    this.qrDisabled = false,
  });

  EditTableFormState copyWith({
    String? tableNumber,
    int? capacity,
    String? status,
    String? location,
    String? notes,
    String? qrCodeUrl,
    String? generatedTableId,
    bool? showQRCode,
    bool? isLoading,
    bool? qrDisabled,
  }) =>
      EditTableFormState(
        tableNumber: tableNumber ?? this.tableNumber,
        capacity: capacity ?? this.capacity,
        status: status ?? this.status,
        location: location ?? this.location,
        notes: notes ?? this.notes,
        qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
        generatedTableId: generatedTableId ?? this.generatedTableId,
        showQRCode: showQRCode ?? this.showQRCode,
        isLoading: isLoading ?? this.isLoading,
        qrDisabled: qrDisabled ?? this.qrDisabled,
      );
}

final editTableFormProvider =
    NotifierProvider<EditTableFormNotifier, EditTableFormState>(
        EditTableFormNotifier.new);

class EditTableFormNotifier extends Notifier<EditTableFormState> {
  @override
  EditTableFormState build() {
    return const EditTableFormState();
  }

  /// Initialize form with existing table data
  void initializeFromTable(CoffeeShopTable table) {
    state = EditTableFormState(
      tableNumber: table.tableNumber,
      capacity: table.capacity,
      // The editor offers no Occupied choice (café pass 2B): a table is
      // occupied because it has an open tab, which the floor reads from the
      // orders, never from this column. A row that still says `occupied`
      // opens as Available, so one chip is always lit and a save writes a
      // value the owner can see.
      status: table.status.trim().toLowerCase() == 'occupied'
          ? 'available'
          : table.status,
      location: table.location,
      notes: table.notes,
      qrCodeUrl: table.qrCodeUrl,
      showQRCode: table.qrCodeUrl != null && table.qrCodeUrl!.isNotEmpty,
    );
  }

  /// Update single form field.
  ///
  /// A null argument still means "leave it", because the status chips call
  /// this with `status:` alone. Clearing an optional field is its own flag:
  /// `copyWith` merges with `??` too, so the state is built directly here.
  void updateField({
    String? tableNumber,
    int? capacity,
    String? status,
    String? location,
    String? notes,
    bool clearCapacity = false,
    bool clearLocation = false,
    bool clearNotes = false,
  }) {
    state = EditTableFormState(
      tableNumber: tableNumber ?? state.tableNumber,
      capacity: clearCapacity ? null : (capacity ?? state.capacity),
      status: status ?? state.status,
      location: clearLocation ? null : (location ?? state.location),
      notes: clearNotes ? null : (notes ?? state.notes),
      qrCodeUrl: state.qrCodeUrl,
      generatedTableId: state.generatedTableId,
      showQRCode: state.showQRCode,
      isLoading: state.isLoading,
      qrDisabled: state.qrDisabled,
    );
  }

  /// Whether the table's code is switched off.
  void setQrDisabled(bool disabled) {
    state = state.copyWith(qrDisabled: disabled);
  }

  /// Update loading state
  void setLoading(bool isLoading) {
    state = state.copyWith(isLoading: isLoading);
  }

  /// Update QR code after generation
  void setQRCode(String url, String tableId) {
    state = state.copyWith(
      qrCodeUrl: url,
      generatedTableId: tableId,
      showQRCode: true,
      isLoading: false,
    );
  }

  /// Toggle QR code visibility
  void toggleQRCodeVisibility() {
    state = state.copyWith(showQRCode: !state.showQRCode);
  }

  /// Reset form to initial state
  void reset() {
    state = const EditTableFormState();
  }

  /// Get form as data map for saving
  Map<String, dynamic> getFormData() => {
        'tableNumber': state.tableNumber,
        'capacity': state.capacity,
        'status': state.status,
        'location': state.location,
        'notes': state.notes,
        'qrCodeUrl': state.qrCodeUrl,
      };
}

// ==================== EDIT TABLE STATE ====================
final editTableProvider = NotifierProvider<EditTableNotifier, CoffeeShopTable?>(
    EditTableNotifier.new);

class EditTableNotifier extends Notifier<CoffeeShopTable?> {
  @override
  CoffeeShopTable? build() {
    return null;
  }

  void setTable(CoffeeShopTable table) {
    state = table;
  }

  void updateField({
    String? tableNumber,
    int? capacity,
    String? status,
    String? location,
    String? notes,
  }) {
    if (state != null) {
      state = state!.copyWith(
        tableNumber: tableNumber ?? state!.tableNumber,
        capacity: capacity ?? state!.capacity,
        status: status ?? state!.status,
        location: location ?? state!.location,
        notes: notes ?? state!.notes,
        updatedAt: DateTime.now(),
      );
    }
  }

  void clear() {
    state = null;
  }
}

// Wall display mode: read-only, extra-large UI for wall-mounted displays
final wallDisplayModeProvider = StateProvider<bool>((ref) => false);

// ==================== THE STORE THE BARISTA SCREENS SHOW ====================
/// The store the wall display, its feed and the `/ManageTables` notification
/// panel work on, or null when there is none.
///
/// `currentStoreProvider` is written in exactly two places — a deep link and
/// the in-store menu behind a table QR — and NEITHER is on the owner's path to
/// these screens: the TV toggle lives on `/ManageTables`, which resolves its
/// tables from `owner_id = auth.uid()` and never touches that provider.
///
/// So this falls back to the signed-in owner's own store, resolved the same
/// way the floor grid resolves its tables. The provider is still preferred,
/// because on the customer paths it is the store the guest actually scanned
/// into, which need not be a store this account owns.
///
/// One resolution for every reader. `allActiveOrdersProvider` used to do this
/// inside itself while the wall display gated on `currentStoreProvider` alone,
/// so the feed had a store and the screen said there was none.
final posActiveStoreIdProvider =
    FutureProvider.autoDispose<String?>((ref) async {
  final fromSession = ref.watch(currentStoreProvider)?.id.trim() ?? '';
  if (fromSession.isNotEmpty) return fromSession;

  final coffeeShopService = ref.watch(coffeeShopServiceProvider);
  final owned =
      (await coffeeShopService.getCurrentUsersPrimaryStoreId())?.trim() ?? '';
  return owned.isEmpty ? null : owned;
});

// ==================== ALL ACTIVE ORDERS (FOR WALL DISPLAY) ====================
/// The wall display's feed, for the store `posActiveStoreIdProvider` resolved
/// (the scanned store, else the owner's own).
final allActiveOrdersProvider =
    StreamProvider.autoDispose<List<Order>>((ref) async* {
  final coffeeShopService = ref.watch(coffeeShopServiceProvider);
  final storeId = await ref.watch(posActiveStoreIdProvider.future) ?? '';

  if (storeId.isEmpty) {
    yield const <Order>[];
    return;
  }

  yield* coffeeShopService.getActiveOrdersStream(storeId).map((orders) {
    // Filter to only active orders (not completed or cancelled)
    return orders
        .where((o) =>
            o.status != 'completed' &&
            o.status != 'cancelled' &&
            o.status != 'delivering')
        .toList();
  });
});

// ==================== TABLE PRIORITIES ====================
class TablePriority {
  final CoffeeShopTable table;
  final DateTime? oldestOrderTime;
  final int activeOrdersCount;
  final Duration? waitingTime;
  final PriorityLevel priority;

  const TablePriority({
    required this.table,
    this.oldestOrderTime,
    required this.activeOrdersCount,
    this.waitingTime,
    required this.priority,
  });
}

enum PriorityLevel {
  low,
  medium,
  high,
  urgent,
}

final tablePrioritiesProvider =
    StreamProvider.autoDispose<List<TablePriority>>((ref) {
  final tablesAsync = ref.watch(tablesProvider);
  final coffeeShopService = ref.watch(coffeeShopServiceProvider);

  return tablesAsync.when(
    data: (tables) async* {
      final priorities = <TablePriority>[];

      for (final table in tables) {
        try {
          final orders = await coffeeShopService.getActiveOrdersForTable(
            table.storeId,
            table.id,
          );
          final effectiveTable = table.copyWith(
            status: _resolveEffectiveTableStatus(table, orders.length),
          );

          if (orders.isNotEmpty) {
            final oldestOrder = orders
                .reduce((a, b) => a.createdAt.isBefore(b.createdAt) ? a : b);
            final waitingTime =
                DateTime.now().difference(oldestOrder.createdAt);
            final priority = _calculatePriority(waitingTime, orders.length);

            priorities.add(TablePriority(
              table: effectiveTable,
              oldestOrderTime: oldestOrder.createdAt,
              activeOrdersCount: orders.length,
              waitingTime: waitingTime,
              priority: priority,
            ));
            continue;
          }

          priorities.add(TablePriority(
            table: effectiveTable,
            activeOrdersCount: 0,
            priority: PriorityLevel.low,
          ));
        } catch (e) {
          priorities.add(TablePriority(
            table: table,
            activeOrdersCount: 0,
            priority: PriorityLevel.low,
          ));
        }
      }

      // Sort by priority (urgent first, then by waiting time)
      priorities.sort((a, b) {
        if (a.priority != b.priority) {
          return b.priority.index
              .compareTo(a.priority.index); // Higher priority first
        }
        if (a.waitingTime != null && b.waitingTime != null) {
          return b.waitingTime!
              .compareTo(a.waitingTime!); // Longer waiting first
        }
        return a.table.tableNumber.compareTo(b.table.tableNumber);
      });

      yield priorities;
    },
    loading: () async* {
      yield [];
    },
    error: (error, stackTrace) async* {
      yield [];
    },
  );
});

String _resolveEffectiveTableStatus(CoffeeShopTable table, int activeOrdersCount) {
  final rawStatus = table.status.toLowerCase();

  if (rawStatus == 'out_of_order') {
    return rawStatus;
  }

  if (activeOrdersCount > 0) {
    return 'occupied';
  }

  if (rawStatus == 'reserved') {
    return 'reserved';
  }

  return 'available';
}

PriorityLevel _calculatePriority(Duration waitingTime, int orderCount) {
  final minutes = waitingTime.inMinutes;

  if (minutes >= 30 || orderCount >= 3) {
    return PriorityLevel.urgent;
  } else if (minutes >= 15 || orderCount >= 2) {
    return PriorityLevel.high;
  } else if (minutes >= 5) {
    return PriorityLevel.medium;
  } else {
    return PriorityLevel.low;
  }
}
