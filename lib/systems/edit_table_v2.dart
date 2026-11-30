// THE TABLE EDITOR — routed at `/CreateTables`, with an existing
// `CoffeeShopTable` handed through `state.extra` when the floor, the table
// detail's menu or its QR card opens one to edit. It puts a table on the floor
// and makes the code a guest scans.
//
// A CAFÉ SURFACE (redesign pass, 2026-09-21). It used to be drawn with the
//   merchant form parts on the shopper app's navy `AgoraTokens` scheme. It is
//   now wrapped in `CafeSurface` ITSELF, so it is warm whichever route opens
//   it, and is drawn the way the item panel (`cafe/cafe_item_panel.dart`) and
//   the table detail (`cafe/cafe_table_detail.dart`) are: a dark header, café
//   cards with one hairline, eyebrow labels over hairline fields, `CafeButton`s
//   and `CafeZoneChip`s. `AgoraTokens` is still used for spacing and the type
//   scale only (the suite's rule, `cafe_floor_parts.dart`).
//
//   Phones (< 900): one column — a preview tile, then the sections Table ·
//     Where it sits · Status · The table's code.
//   ≥ 900: two columns — the form on the start side, and on the end side the
//     table EXACTLY as its floor tile will look (`CafeTableTile`, fed the
//     unsaved values) above the code card.
//   A sticky bar at the bottom carries Save, the save error with the server's
//   own message, and — on edit only — Delete as a quiet destructive action.
//
//   Every dialog is opened inside its own `CafeSurface` (a dialog is not in
//   this screen's subtree, so it would otherwise draw the ambient navy), and
//   every message is a café snackbar (`_say`), not `SnackBarHelper`, whose
//   ground is the ambient scheme's.
//
// WHICH BACKEND THIS REALLY TALKS TO. **Supabase, not Firestore.**
//   `TableService` (`servicestable_service.dart`) is a `Supabase.instance.client`
//   over the `tables` table; `store_id` is resolved from `stores.owner_id =
//   auth.uid`. Ids are `Uuid().v4()` generated client-side.
//
// BEHAVIOUR PRESERVED VERBATIM (the redesign changed presentation only). Every
// save path, in order:
//   * EDIT → `updateTable` with the table's CURRENT link re-sent (the form's
//     `qrCodeUrl`, falling back to the one it was opened with; opening a table
//     or "New code" can rewrite `qr_code`), then `setQRCode(qrLink ?? '',
//     tableId)`, then `refresh(tablesProvider)` and `refresh(tableProvider(id))`.
//   * QR: opening an existing table runs `TableService.ensureTableQr` (mints a
//     missing token, keeps `qr_code` equal to it). "New code"
//     (`regenerateTableQr`, confirmed), "Turn code off" (`disableTableQr`,
//     confirmed) / "Turn code on" (`enableTableQr`), a note while the code is
//     off, and "Make a code" for a table that has none.
//   * CREATE → `createTable`, then `generateTableLink` on the returned id, then
//     a second `updateTable` that writes the chosen status and the link, then
//     back to the floor with "Show its code" on the success message.
//   * Validation: a non-blank table number, and a reason when the table goes
//     out of order; the save is abandoned before any write when either fails,
//     and the message sits under the field.
//   * Delete: refused while the table has an open tab (`_confirmDelete`), then
//     the same confirmation, `deleteTable`, `refresh(tablesProvider)` +
//     `reset()` + `context.go('/ManageTables')`.
//   * QR download: the `RepaintBoundary` capture at pixelRatio 3, the
//     `table_<n>_qr_code_<ms>.png` name, the web blob-anchor path and the
//     external-storage → documents fallback on mobile. The scroll views are
//     NOT lazy, so the boundary is always built when a download asks for it.
//   * QR share: the web text-share plus three-step clipboard fallback, and the
//     `shareXFiles` image share on mobile.
//
// CAFÉ PASS 2B (2026-09-21), kept:
//   * No Occupied chip: occupancy is an open tab, read from the orders. A row
//     that says `occupied` opens as Available (`initializeFromTable`).
//   * Out of order requires a reason and switches the code off in the SAME
//     `updateTable` (`qrDisabled: true`). Saving a table back into service
//     while its code is off asks whether to switch it on, in the same update.
//   * Reserved takes an optional note (`metadata.reserved_note`).
//   * Zone: free text with the café's zones as one-tap suggestions.
//   * `zone` / `out_of_order_reason` are columns once the café settings
//     migration is applied, and `metadata` copies until then — the fallback is
//     in `servicestable_service.dart`.
//
// THE PREVIEW NEVER INVENTS STATE. It is resolved from the form's status alone
// (`hasOpenTab: false`, `isLate: false`): occupancy is an open tab and late is
// a clock, and neither is something this form sets.
//
// WIDTHS. Phones are clamped to `AgoraTokens.mobileFrame.width` (424); at 320
// the content is 288 and the number/seats pair stacks below 336. The wide
// composition is capped at 1100: a 360 end column and the form beside it (676
// at 1100, 482 at 900 − 2 × 26 inset − 26 gap − 360). The QR symbol is
// `AgoraTokens.qrSymbolSize` (200), clamped to whatever its card hands it.

import 'dart:io' show File;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
// Platform-specific imports
import 'package:universal_html/html.dart' as html;

import '../Widgets/cafe_palette.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../helpers/search_text.dart' show latinDigits;
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import 'cafe/cafe_floor_core.dart'
    show CafeFloorTable, CafeState, resolveCafeState;
import 'cafe/cafe_floor_parts.dart';
import 'cafe/cafe_floor_providers.dart' show cafeShopSettingsProvider;
// `show`, because providers.dart has its own dead `tablesProvider` family.
import 'providers.dart' show coffeeShopServiceProvider;
import 'providerstable_providers.dart';
import 'table_models.dart';

/// The column limits of `20260920_cafe_shop_and_table_settings.sql`, kept
/// client-side too so a value typed today still fits once it is applied.
const int _zoneMaxLength = 40;
const int _outOfOrderReasonMaxLength = 120;
const int _reservedNoteMaxLength = 120;

/// The wide composition's cap, and its end column (preview + code card).
const double _wideMax = 1100;
const double _previewColumnWidth = 360;

/// The preview tile's width: about a floor-grid tile's.
const double _previewTileWidth = 200;

/// Below this the number and seats fields stack.
const double _fieldPairFloor = 336;

class EditTableV2 extends ConsumerStatefulWidget {
  final CoffeeShopTable? existingTable;

  const EditTableV2({
    super.key,
    this.existingTable,
  });

  @override
  ConsumerState<EditTableV2> createState() => _EditTableV2State();
}

class _EditTableV2State extends ConsumerState<EditTableV2> {
  final _tableNumberController = TextEditingController();
  final _capacityController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  // Café pass 2B: the zone, the out-of-order reason and the reservation note.
  final _zoneController = TextEditingController();
  final _reasonController = TextEditingController();
  final _reservedNoteController = TextEditingController();

  /// The status as last SAVED (the row's, on open). "Back in service" is a
  /// change away from this, not from whichever chip is lit.
  String? _savedStatus;

  final FocusNode _tableNumberFocus = FocusNode();
  final FocusNode _capacityFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();

  final GlobalKey _qrCodeKey = GlobalKey();

  /// True once the owner has pressed Save. A field's error is shown only
  /// after that.
  bool _submitted = false;

  /// A QR write (make, new code, off, on) is in flight. Separate from the
  /// form's `isLoading`, which belongs to Save.
  bool _qrBusy = false;

  /// The first `ensureTableQr` on open, and the owner-row read beside it.
  /// Presentation only: they draw the thin progress line and the code card's
  /// spinner.
  bool _qrPreparing = false;
  bool _loadingDetails = false;

  /// The last save's failure, shown in the save bar: a localised headline and,
  /// when there is one, the server's own reason under it.
  String? _saveError;
  String? _saveErrorDetail;

  @override
  void initState() {
    super.initState();
    // The preview tile draws the UNSAVED values, so a keystroke in any field
    // it shows has to rebuild it.
    _tableNumberController.addListener(_fieldChanged);
    _capacityController.addListener(_fieldChanged);
    _zoneController.addListener(_fieldChanged);
    _reasonController.addListener(_fieldChanged);
    // Initialize form state from widget data or provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.existingTable != null) {
        // Initialize from existing table
        ref.read(editTableFormProvider.notifier).initializeFromTable(
              widget.existingTable!,
            );
        _populateControllers(widget.existingTable!);
        // Café orders require the table's code: a table opened here with no
        // token gets one now, and the card shows the live link and whether
        // the code is switched off.
        _prepareQrOnOpen(widget.existingTable!.id);
        // The reservation note lives only in `metadata`, and a table handed
        // in from elsewhere may not carry the zone or reason fallbacks.
        _loadOwnerDetails(widget.existingTable!.id);
      } else {
        // Clear form for new table
        ref.read(editTableFormProvider.notifier).reset();
      }
    });
  }

  void _fieldChanged() {
    if (mounted) setState(() {});
  }

  void _populateControllers(CoffeeShopTable table) {
    _tableNumberController.text = table.tableNumber;
    _capacityController.text = table.capacity?.toString() ?? '';
    _locationController.text = table.location ?? '';
    _notesController.text = table.notes ?? '';
    _zoneController.text = table.zone;
    _reasonController.text = table.outOfOrderReason?.trim() ?? '';
    _savedStatus = table.status.trim().toLowerCase();
  }

  /// Fills the reservation note (and a zone or reason the handed-in table did
  /// not carry) from the owner's own read of the row. A failure leaves the
  /// fields as they are: the save still writes what the owner sees.
  Future<void> _loadOwnerDetails(String tableId) async {
    setState(() => _loadingDetails = true);
    try {
      final details =
          await ref.read(tableServiceProvider).getOwnerTable(tableId);
      if (!mounted || details == null) return;
      if (_reservedNoteController.text.trim().isEmpty) {
        _reservedNoteController.text = details.reservedNote;
      }
      if (_zoneController.text.trim().isEmpty) {
        _zoneController.text = details.table.zone;
      }
      if (_reasonController.text.trim().isEmpty) {
        _reasonController.text = details.table.outOfOrderReason?.trim() ?? '';
      }
      setState(() {});
    } catch (_) {
      // Read-only extras; the editor works without them.
    } finally {
      if (mounted) setState(() => _loadingDetails = false);
    }
  }

  /// [_prepareQr] on open, with the code card's loading state around it.
  Future<void> _prepareQrOnOpen(String tableId) async {
    setState(() => _qrPreparing = true);
    try {
      await _prepareQr(tableId);
    } finally {
      if (mounted) setState(() => _qrPreparing = false);
    }
  }

  @override
  void dispose() {
    _tableNumberController.removeListener(_fieldChanged);
    _capacityController.removeListener(_fieldChanged);
    _zoneController.removeListener(_fieldChanged);
    _reasonController.removeListener(_fieldChanged);
    _tableNumberController.dispose();
    _capacityController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    _zoneController.dispose();
    _reasonController.dispose();
    _reservedNoteController.dispose();
    _tableNumberFocus.dispose();
    _capacityFocus.dispose();
    _locationFocus.dispose();
    _notesFocus.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n =>
      AppLocalizations(ref.read(currentLanguageProvider));

  // Update form state when controllers change
  void _updateFormState() {
    final capacityText = _capacityController.text.trim();
    final location = _locationController.text.trim();
    final notes = _notesController.text.trim();
    // An emptied optional field is cleared, not left at its old value: with
    // `null` alone the notifier kept the old one, so no field could be emptied.
    ref.read(editTableFormProvider.notifier).updateField(
          tableNumber: _tableNumberController.text.trim(),
          // Folded first: an Arabic keyboard types Arabic-Indic digits, which
          // `int.tryParse` refuses, and the seat count was silently dropped.
          capacity: int.tryParse(latinDigits(capacityText)),
          clearCapacity: capacityText.isEmpty,
          status: ref.read(editTableFormProvider).status,
          location: location.isEmpty ? null : location,
          clearLocation: location.isEmpty,
          notes: notes.isEmpty ? null : notes,
          clearNotes: notes.isEmpty,
        );
  }

  Future<void> _saveTable() async {
    // The validation rules, at the moment Save is pressed.
    setState(() {
      _submitted = true;
      _saveError = null;
      _saveErrorDetail = null;
    });
    if (_tableNumberController.text.trim().isEmpty) return;

    final AppLocalizations l = _l10n;

    // Café pass 2B. Out of order needs its reason (spec §7; the migration's
    // CHECK will require it too), and switches the code off IN THE SAME
    // update. Coming back from out of order offers to switch it on again.
    final String status = ref.read(editTableFormProvider).status;
    final bool goingOut = status == 'out_of_order';
    final String reason = _reasonController.text.trim();
    if (goingOut && reason.isEmpty) return;
    bool? qrDisabled = goingOut ? true : null;
    if (!goingOut &&
        _savedStatus == 'out_of_order' &&
        ref.read(editTableFormProvider).qrDisabled) {
      final switchOn = await _askSwitchCodeBackOn(l);
      if (!mounted) return;
      if (switchOn == true) qrDisabled = false;
    }
    final String zone = _zoneController.text.trim();
    final String reservedNote =
        status == 'reserved' ? _reservedNoteController.text.trim() : '';

    // Update form state before saving
    _updateFormState();
    ref.read(editTableFormProvider.notifier).setLoading(true);

    try {
      final service = ref.read(tableServiceProvider);
      final formState = ref.read(editTableFormProvider);
      final isEditing = widget.existingTable != null;

      if (isEditing) {
        // EDIT: the row already exists in Supabase `tables`; reuse its id and
        // re-send its CURRENT QR link so the printed code keeps working. The
        // form's link, not the one this screen was opened with: opening a
        // table (`_prepareQr`) or "New code" may have rewritten `qr_code`, and
        // re-sending the stale link would put a dead token back on the row.
        final tableId = widget.existingTable!.id;
        final formLink = formState.qrCodeUrl?.trim() ?? '';
        final qrLink = formLink.isNotEmpty
            ? formLink
            : widget.existingTable!.qrCodeUrl; // Keep existing QR

        // The optional fields the owner emptied are written as null. Only on
        // edit: a new row has nothing to clear, and create keeps its defaults.
        final success = await service.updateTable(
          tableId: tableId,
          tableNumber: formState.tableNumber,
          capacity: formState.capacity,
          clearCapacity: formState.capacity == null,
          status: formState.status,
          location: formState.location,
          clearLocation: (formState.location ?? '').trim().isEmpty,
          notes: formState.notes,
          clearNotes: (formState.notes ?? '').trim().isEmpty,
          qrCodeUrl: qrLink,
          zone: zone,
          outOfOrderReason: goingOut ? reason : '',
          reservedNote: reservedNote,
          qrDisabled: qrDisabled,
        );

        if (mounted) {
          if (success) {
            // Update provider state
            ref
                .read(editTableFormProvider.notifier)
                .setQRCode(qrLink ?? '', tableId);
            if (qrDisabled != null) {
              ref
                  .read(editTableFormProvider.notifier)
                  .setQrDisabled(qrDisabled);
            }
            _savedStatus = formState.status;

            _showSuccess(l.tableUpdatedSuccess);

            // Refresh the tables list to keep it visible
            ref.refresh(tablesProvider);
            ref.refresh(tableProvider(tableId));
          } else {
            _showSaveError(l.tableUpdateFailed);
            ref.read(editTableFormProvider.notifier).setLoading(false);
          }
        }
      } else {
        // CREATE: insert the row first, then build the link from the id it was
        // given. The service writes status 'available' on insert whatever the
        // form holds; the update below is what applies the chosen status.
        final newTableId = await service.createTable(
          tableNumber: formState.tableNumber,
          capacity: formState.capacity,
          location: formState.location,
          notes: formState.notes,
          qrCodeUrl: null, // Will be set when generating QR link
        );

        final qrLink = await service.generateTableLink(tableId: newTableId);

        await service.updateTable(
          tableId: newTableId,
          tableNumber: formState.tableNumber,
          capacity: formState.capacity,
          status: formState.status,
          location: formState.location,
          notes: formState.notes,
          qrCodeUrl: qrLink,
          // Only what the owner filled in: a new row has nothing to clear.
          zone: zone.isEmpty ? null : zone,
          outOfOrderReason: goingOut ? reason : null,
          reservedNote: reservedNote.isEmpty ? null : reservedNote,
          qrDisabled: qrDisabled,
        );

        // Update provider state with new table and QR code
        ref.read(editTableFormProvider.notifier).setQRCode(qrLink, newTableId);

        if (mounted) {
          // Refresh the tables list to show new table
          ref.invalidate(tablesProvider);
          // Back to the floor, where the new tile now is, with its code one
          // tap away on the message (café pass 2B).
          _landOnFloorAfterCreate(l, newTableId);
        }
      }
    } catch (e) {
      // The reason is kept verbatim under the localised headline: the likely
      // failure is `createTable`'s "No active store found for user … Please
      // create a store first", and "could not save" alone would hide it.
      _showSaveError(l.tableEditorSaveFailed, e);
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  /// A failed save, in the save bar, where the owner's eyes already are.
  void _showSaveError(String headline, [Object? reason]) {
    if (!mounted) return;
    setState(() {
      _saveError = headline;
      _saveErrorDetail = reason?.toString();
    });
  }

  // ── Messages and dialogs, in the café's own colours ───────────────────────
  //
  // This State's `context` is ABOVE the `CafeSurface` its `build` returns, and
  // a dialog or a snackbar is not in that subtree at all, so both name the
  // warm palette themselves rather than reading the ambient (navy) scheme.

  /// One café message. [title] puts a localised headline over [message] (a
  /// thrown reason, kept verbatim); [actionLabel] adds one action.
  void _say(
    String message, {
    bool bad = false,
    String? title,
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    if (!mounted) return;
    const palette = CafePalette.warm;
    final ink = bad ? palette.onAlarm : palette.card;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: bad ? palette.alarm : palette.dark,
          duration:
              duration ?? Duration(seconds: title == null ? 3 : 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          ),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (title != null)
                Text(
                  title,
                  style: cafeProse(ref, AgoraTokens.title14)
                      .copyWith(color: ink),
                ),
              Text(
                message,
                maxLines: title == null ? null : 4,
                overflow: title == null ? null : TextOverflow.ellipsis,
                style: cafeProse(ref, CafeType.label).copyWith(
                  color: title == null ? ink : ink.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          action: actionLabel == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  // Amber is a dark-ground ink, and this ground is dark.
                  textColor: palette.amber,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  }

  void _showSuccess(String message) => _say(message);

  void _showError(String message) => _say(message, bad: true);

  /// A localised headline with the thrown reason kept under it: unreadable
  /// English alone would lose the Arabic reader, and the headline alone would
  /// throw away the one fact the owner needs.
  void _showErrorDetail(String headline, Object reason) =>
      _say(reason.toString(), bad: true, title: headline);

  /// A café confirmation. Pops true on the confirming action.
  Future<bool?> _cafeConfirm({
    required String title,
    required String body,
    required String cancelLabel,
    required String confirmLabel,
    CafeButtonTone tone = CafeButtonTone.alarm,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => CafeSurface(
        child: Builder(
          builder: (BuildContext context) =>
              _cafeDialog(context, title: title, body: body, actions: <Widget>[
            CafeButton(
              label: cancelLabel,
              compact: true,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            CafeButton(
              label: confirmLabel,
              tone: tone,
              compact: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ]),
        ),
      ),
    );
  }

  /// The one dialog shape: the item panel's and the table detail's.
  Widget _cafeDialog(
    BuildContext context, {
    required String title,
    required String body,
    required List<Widget> actions,
  }) {
    final palette = CafePalette.of(context);
    return AlertDialog(
      backgroundColor: palette.card,
      surfaceTintColor: palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
      ),
      title: Text(
        title,
        style: ref.localizedStyle(AgoraTokens.title17).copyWith(color: palette.ink),
      ),
      content: Text(
        body,
        style: cafeProse(ref, CafeType.body)
            .copyWith(color: palette.inkMuted),
      ),
      actionsPadding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s16,
        0,
        AgoraTokens.s16,
        AgoraTokens.s16,
      ),
      actions: actions,
    );
  }

  /// "Switch the code back on?" when a table comes back into service. True
  /// switches it on in the same save; false or a dismiss leaves it off, the
  /// safe default for a code the owner turned off on purpose.
  Future<bool?> _askSwitchCodeBackOn(AppLocalizations l) {
    return _cafeConfirm(
      title: l.tableBackInServiceTitle,
      body: l.tableBackInServiceBody,
      cancelLabel: l.tableBackInServiceKeepOff,
      confirmLabel: l.tableBackInServiceSwitchOn,
      tone: CafeButtonTone.primary,
    );
  }

  /// After a create: back to the floor (the new tile is there once
  /// `tablesProvider` re-reads) with the success line, whose action reopens
  /// this editor on the new table — the code card is on it.
  ///
  /// The router and the service are captured BEFORE leaving: the action runs
  /// after this State is gone. The table is re-read from `tables`, never built
  /// by hand, so the editor opens on the row as saved.
  void _landOnFloorAfterCreate(AppLocalizations l, String newTableId) {
    final router = GoRouter.of(context);
    final service = ref.read(tableServiceProvider);
    _say(
      l.tableCreatedSuccess,
      duration: const Duration(seconds: 6),
      actionLabel: l.tableCreatedShowCode,
      onAction: () async {
        try {
          final details = await service.getOwnerTable(newTableId);
          if (details == null) return;
          router.push('/CreateTables', extra: details.table);
        } catch (_) {
          // The tile on the floor still opens the same table.
        }
      },
    );
    _leave();
  }

  /// The table this editor's QR actions apply to, once one exists.
  String? get _qrTableId =>
      widget.existingTable?.id ?? ref.read(editTableFormProvider).generatedTableId;

  /// Makes sure [tableId] has a code, then shows its live link and whether it
  /// is switched off. True when the card now shows a working link.
  Future<bool> _prepareQr(String tableId) async {
    final AppLocalizations l = _l10n;
    try {
      final qr = await ref.read(tableServiceProvider).ensureTableQr(tableId);
      if (!mounted) return false;
      final notifier = ref.read(editTableFormProvider.notifier);
      if (qr.link.trim().isNotEmpty) notifier.setQRCode(qr.link, tableId);
      notifier.setQrDisabled(qr.disabled);
      // The floor's copy of `qr_code` may have just changed.
      ref.invalidate(tablesProvider);
      return qr.link.trim().isNotEmpty;
    } catch (e) {
      _showErrorDetail(l.tableQrPrepareFailed, e);
      return false;
    }
  }

  /// "Make a code", for a table that shows none.
  Future<void> _makeQr() async {
    final tableId = _qrTableId;
    if (tableId == null || _qrBusy) return;
    final AppLocalizations l = _l10n;
    setState(() => _qrBusy = true);
    try {
      if (await _prepareQr(tableId)) _showSuccess(l.tableQrReady);
    } finally {
      if (mounted) setState(() => _qrBusy = false);
    }
  }

  /// "New code": a new token and link. Every printed copy stops working, so
  /// the owner confirms first.
  Future<void> _regenerateQr(AppLocalizations l) async {
    final tableId = _qrTableId;
    if (tableId == null || _qrBusy) return;
    final confirmed = await _confirmQrChange(
      l,
      title: l.tableQrRegenerateTitle,
      body: l.tableQrRegenerateBody,
      action: l.tableQrRegenerateConfirm,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _qrBusy = true);
    try {
      await ref.read(tableServiceProvider).regenerateTableQr(tableId);
      if (!mounted) return;
      if (await _prepareQr(tableId)) _showSuccess(l.tableQrReady);
    } catch (e) {
      _showErrorDetail(l.tableQrRegenerateFailed, e);
    } finally {
      if (mounted) setState(() => _qrBusy = false);
    }
  }

  /// "Turn code off" (confirmed: guests stop ordering) or "Turn code on"
  /// (the same printed code works again; no new token).
  Future<void> _setQrEnabled(AppLocalizations l, {required bool enable}) async {
    final tableId = _qrTableId;
    if (tableId == null || _qrBusy) return;
    if (!enable) {
      final confirmed = await _confirmQrChange(
        l,
        title: l.tableQrDisableTitle,
        body: l.tableQrDisableBody,
        action: l.tableQrDisableConfirm,
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _qrBusy = true);
    try {
      final service = ref.read(tableServiceProvider);
      final ok = enable
          ? await service.enableTableQr(tableId)
          : await service.disableTableQr(tableId);
      if (!mounted) return;
      if (ok) {
        ref.read(editTableFormProvider.notifier).setQrDisabled(!enable);
        ref.invalidate(tablesProvider);
        _showSuccess(enable ? l.tableQrEnabledDone : l.tableQrDisabledDone);
      } else {
        _showError(l.tableQrToggleFailed);
      }
    } finally {
      if (mounted) setState(() => _qrBusy = false);
    }
  }

  /// The confirmation for the two QR changes that stop guests ordering. Pops
  /// true on confirm.
  Future<bool?> _confirmQrChange(
    AppLocalizations l, {
    required String title,
    required String body,
    required String action,
  }) {
    return _cafeConfirm(
      title: title,
      body: body,
      cancelLabel: l.cancel,
      confirmLabel: action,
    );
  }

  Future<void> _downloadQRCode() async {
    final formState = ref.read(editTableFormProvider);
    if (formState.qrCodeUrl == null) return;
    final AppLocalizations l = _l10n;

    try {
      ref.read(editTableFormProvider.notifier).setLoading(true);

      // Capture the QR code widget as an image
      final RenderRepaintBoundary boundary = _qrCodeKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final Uint8List pngBytes = byteData!.buffer.asUint8List();

      final String fileName =
          'table_${formState.tableNumber}_qr_code_${DateTime.now().millisecondsSinceEpoch}.png';

      if (kIsWeb) {
        // Web: Direct browser download using blob URL
        final blob = html.Blob([pngBytes], 'image/png');
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        html.Url.revokeObjectUrl(url);

        if (mounted) {
          _showSuccess(l.tableQrDownloaded);
        }
      } else {
        // Mobile: Save to device storage
        try {
          // Try to save to external storage (Downloads folder)
          final directory = await getExternalStorageDirectory();
          if (directory != null) {
            final filePath = '${directory.path}/$fileName';
            final file = File(filePath);
            await file.writeAsBytes(pngBytes);

            if (mounted) {
              _showSuccess(l.tableQrSavedTo('Downloads/$fileName'));
            }
          } else {
            // Fallback: Save to application documents
            await _saveToDocuments(pngBytes, fileName);
          }
        } catch (e) {
          // Final fallback: Save to documents directory
          await _saveToDocuments(pngBytes, fileName);
        }
      }
    } catch (e) {
      _showErrorDetail(l.tableQrDownloadFailed, e);
    } finally {
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  Future<void> _saveToDocuments(Uint8List pngBytes, String fileName) async {
    if (kIsWeb) return; // Skip on web
    final AppLocalizations l = _l10n;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      if (mounted) {
        _showSuccess(l.tableQrSavedTo('Documents/$fileName'));
      }
    } catch (e) {
      _showErrorDetail(l.tableQrSaveFailed, e);
    }
  }

  Future<void> _shareQRCode() async {
    final formState = ref.read(editTableFormProvider);
    if (formState.qrCodeUrl == null) return;
    final AppLocalizations l = _l10n;

    try {
      ref.read(editTableFormProvider.notifier).setLoading(true);

      if (kIsWeb) {
        // Web platform: Share URL only (Web Share API)
        await Share.share(
          l.tableQrShareBody(formState.tableNumber, formState.qrCodeUrl!),
          subject: l.tableQrShareSubject(formState.tableNumber),
        );

        // Try several clipboard approaches with graceful fallback.
        var copied = false;

        try {
          // Preferred: Flutter's Clipboard (may fail on some browsers/contexts)
          await Clipboard.setData(
              ClipboardData(text: formState.qrCodeUrl.toString()));
          copied = true;
        } catch (_) {
          // Ignore and try browser APIs below
        }

        if (!copied) {
          try {
            // Try Navigator.clipboard.writeText if available
            final nav = html.window.navigator;
            if (nav.clipboard != null) {
              await nav.clipboard!.writeText(formState.qrCodeUrl!);
              copied = true;
            }
          } catch (_) {}
        }

        if (!copied) {
          try {
            // Last resort: create a hidden textarea and execCommand('copy')
            final textarea = html.TextAreaElement();
            textarea.value = formState.qrCodeUrl!;
            textarea.style.position = 'fixed';
            textarea.style.left = '-9999px';
            html.document.body?.append(textarea);
            textarea.select();
            final success = html.document.execCommand('copy');
            textarea.remove();
            if (success == true) copied = true;
          } catch (_) {}
        }

        if (mounted) {
          if (copied) {
            _showSuccess(l.tableQrLinkCopied);
          } else {
            _showError(l.tableQrLinkCopyFailed);
          }
        }
      } else {
        // Mobile platform: Share image file
        // Capture the QR code widget as an image
        final RenderRepaintBoundary boundary = _qrCodeKey.currentContext!
            .findRenderObject() as RenderRepaintBoundary;
        final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
        final ByteData? byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        final Uint8List pngBytes = byteData!.buffer.asUint8List();

        // Share as data directly - works on all platforms
        final XFile xFile = XFile.fromData(
          pngBytes,
          mimeType: 'image/png',
          name: 'table_${formState.tableNumber}_qr_code.png',
        );
        await Share.shareXFiles(
          [xFile],
          text: l.tableQrShareBody(formState.tableNumber, formState.qrCodeUrl!),
          subject: l.tableQrShareSubject(formState.tableNumber),
        );

        if (mounted) {
          _showSuccess(l.tableQrShared);
        }
      }
    } catch (e) {
      _showErrorDetail(l.tableQrShareFailed, e);
    } finally {
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  /// Where the floor is. The editor is reached by `push` from the floor's
  /// "add" button and by `go` from the table detail — `go` leaves nothing to
  /// pop, so the fallback is the same destination the delete path uses.
  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/ManageTables');
    }
  }

  /// A real store id, or nothing.
  ///
  /// Taken from the table's own row when one was handed in, and otherwise
  /// parsed out of the QR link the service generated — `generateTableLink`
  /// builds it as `?storeId=…&tableId=…&qr=…`, so the id in it is the one the
  /// row actually carries.
  String? _storeIdForMenu(EditTableFormState formState) {
    final existing = widget.existingTable?.storeId;
    if (existing != null && existing.trim().isNotEmpty) return existing;

    final link = formState.qrCodeUrl;
    if (link != null && link.trim().isNotEmpty) {
      final fromLink = Uri.tryParse(link)?.queryParameters['storeId'];
      if (fromLink != null && fromLink.trim().isNotEmpty) return fromLink;
    }
    return null;
  }

  // ── The screen ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l =
        AppLocalizations(ref.watch(currentLanguageProvider));
    final bool isEditing = widget.existingTable != null;
    final EditTableFormState formState = ref.watch(editTableFormProvider);

    // The link, or nothing. `setQRCode('')` is reachable on the update path for
    // a table that has no link yet, and an empty string is not a QR code.
    final String? stored = formState.qrCodeUrl;
    final String? link =
        formState.showQRCode && stored != null && stored.trim().isNotEmpty
            ? stored
            : null;
    // An existing table with no link has no code to show, so the card offers
    // to make one: without a code no guest can order there.
    final bool needsCode =
        isEditing && (stored == null || stored.trim().isEmpty);

    // Wrapped HERE, so the editor is warm whichever route or caller opens it.
    // Everything below reads the palette through the Builder's context.
    return CafeSurface(
      child: Builder(
        builder: (BuildContext context) {
          final palette = CafePalette.of(context);
          final bool busyLine = _loadingDetails || _qrPreparing;

          return Scaffold(
            backgroundColor: palette.page,
            body: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide =
                    constraints.maxWidth >= AgoraTokens.webBreakpoint;
                final double maxWidth =
                    wide ? _wideMax : AgoraTokens.mobileFrame.width;
                final double inset = wide ? AgoraTokens.s26 : AgoraTokens.s16;

                final List<Widget> form = <Widget>[
                  _identitySection(l),
                  const SizedBox(height: AgoraTokens.s16),
                  _placementSection(l),
                  const SizedBox(height: AgoraTokens.s16),
                  _statusSection(l, formState),
                ];
                final Widget code = _codeSection(
                  l,
                  formState,
                  link: link,
                  needsCode: needsCode,
                  isEditing: isEditing,
                );
                final Widget preview = _TilePreview(
                  table: _previewTable(formState),
                  status: formState.status,
                  compact: !wide,
                );

                final Widget body = wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: form,
                            ),
                          ),
                          const SizedBox(width: AgoraTokens.s26),
                          SizedBox(
                            width: _previewColumnWidth,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                preview,
                                const SizedBox(height: AgoraTokens.s16),
                                code,
                              ],
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          preview,
                          const SizedBox(height: AgoraTokens.s16),
                          ...form,
                          const SizedBox(height: AgoraTokens.s16),
                          code,
                        ],
                      );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _EditorHeader(
                      title: isEditing
                          ? l.tableEditorEditTitle
                          : l.tableEditorCreateTitle,
                      subtitle: l.tableEditorSubtitle,
                      maxWidth: maxWidth,
                      inset: inset,
                      onBack: _leave,
                    ),
                    // The loading line, in a fixed 2 px slot so the page does
                    // not jump when it comes and goes.
                    SizedBox(
                      height: 2,
                      child: busyLine
                          ? LinearProgressIndicator(
                              minHeight: 2,
                              color: palette.accent,
                              backgroundColor: palette.fill,
                            )
                          : null,
                    ),
                    Expanded(
                      // NOT lazy: the QR plate's RepaintBoundary must be
                      // built whenever Download or Share asks for it.
                      child: SingleChildScrollView(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          inset,
                          AgoraTokens.s18,
                          inset,
                          AgoraTokens.s26,
                        ),
                        child: Align(
                          alignment: AlignmentDirectional.topCenter,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: maxWidth),
                            child: body,
                          ),
                        ),
                      ),
                    ),
                    _SaveBar(
                      label: isEditing
                          ? l.tableUpdateAction
                          : l.tableCreateAction,
                      busy: formState.isLoading,
                      onSave: _saveTable,
                      onDelete: isEditing ? () => _confirmDelete(l) : null,
                      error: _saveError,
                      errorDetail: _saveErrorDetail,
                      maxWidth: maxWidth,
                      inset: inset,
                      wide: wide,
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// The table as the floor would draw it, from the UNSAVED form.
  CafeFloorTable _previewTable(EditTableFormState formState) {
    final String status = formState.status;
    return CafeFloorTable(
      id: widget.existingTable?.id ?? formState.generatedTableId ?? '',
      storeId: widget.existingTable?.storeId ?? '',
      tableNumber: _tableNumberController.text.trim(),
      rawStatus: status,
      zone: _zoneController.text.trim(),
      seats: int.tryParse(latinDigits(_capacityController.text.trim())),
      outOfOrderReason:
          status == 'out_of_order' ? _reasonController.text.trim() : null,
    );
  }

  // ── Sections ──────────────────────────────────────────────────────────────

  /// Table: its number and its seats.
  Widget _identitySection(AppLocalizations l) {
    final Widget number = _EditorField(
      controller: _tableNumberController,
      focusNode: _tableNumberFocus,
      label: l.tableNumberLabel,
      tag: l.storeSetupRequired,
      hint: l.tableNumberHint,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => _capacityFocus.requestFocus(),
      errorText: _submitted && _tableNumberController.text.trim().isEmpty
          ? l.tableNumberRequired
          : null,
      onChanged: (_) => _updateFormState(),
    );
    final Widget seats = _EditorField(
      controller: _capacityController,
      focusNode: _capacityFocus,
      label: l.capacity,
      tag: l.storeSetupOptional,
      hint: l.tableCapacityHint,
      numeric: true,
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => _locationFocus.requestFocus(),
      onChanged: (_) => _updateFormState(),
    );

    return _EditorSection(
      title: l.tableEditorIdentitySection,
      note: l.tableEditorIdentityNote,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          if (constraints.maxWidth < _fieldPairFloor) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                number,
                const SizedBox(height: AgoraTokens.s14),
                seats,
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(flex: 3, child: number),
              const SizedBox(width: AgoraTokens.s14),
              Expanded(flex: 2, child: seats),
            ],
          );
        },
      ),
    );
  }

  /// Where it sits: the zone (with the café's zones as suggestions), the
  /// location and the floor notes.
  Widget _placementSection(AppLocalizations l) {
    return _EditorSection(
      title: l.tableEditorPlacementSection,
      note: l.tableEditorPlacementNote,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildZoneField(l),
          const SizedBox(height: AgoraTokens.s14),
          _EditorField(
            controller: _locationController,
            focusNode: _locationFocus,
            label: l.location,
            tag: l.storeSetupOptional,
            hint: l.tableLocationHint,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _notesFocus.requestFocus(),
            onChanged: (_) => _updateFormState(),
          ),
          const SizedBox(height: AgoraTokens.s14),
          _EditorField(
            controller: _notesController,
            focusNode: _notesFocus,
            label: l.notes,
            tag: l.storeSetupOptional,
            hint: l.tableNotesHint,
            maxLines: 3,
            onChanged: (_) => _updateFormState(),
          ),
        ],
      ),
    );
  }

  /// The three states an owner sets, as a single-select group, and what each
  /// one asks for.
  ///
  /// Visible targets, not a dropdown: on a counter tablet the owner is
  /// standing up with one hand free. **No Occupied chip** (café pass 2B): a
  /// table is occupied because it has an open tab. The values written are
  /// 'available', 'reserved' and 'out_of_order'. Each chip wears its state's
  /// own colour from the floor (spec §4), so the vocabulary is learned once.
  ///
  /// Out of order asks for its reason (required: the tile prints it, and the
  /// migration's CHECK will refuse the state without one) and says that the
  /// save switches the code off. Reserved takes an optional note — who and
  /// what time — kept in `metadata.reserved_note`. There is no booking flow.
  Widget _statusSection(AppLocalizations l, EditTableFormState formState) {
    final List<_TableStatusOption> options = <_TableStatusOption>[
      _TableStatusOption('available', l.available, Icons.check_circle_outline,
          CafeState.available),
      _TableStatusOption('reserved', l.reserved, Icons.event_available_rounded,
          CafeState.reserved),
      _TableStatusOption('out_of_order', l.outOfOrder,
          Icons.do_not_disturb_on_outlined, CafeState.outOfOrder),
    ];
    final bool outOfOrder = formState.status == 'out_of_order';
    final bool reserved = formState.status == 'reserved';

    return _EditorSection(
      title: l.tableStatusLabel,
      note: l.tableStatusNote,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              for (final _TableStatusOption option in options)
                _StatusChoice(
                  label: option.label,
                  icon: option.icon,
                  state: option.state,
                  selected: formState.status == option.value,
                  onTap: () => ref
                      .read(editTableFormProvider.notifier)
                      .updateField(status: option.value),
                ),
            ],
          ),
          if (outOfOrder) ...<Widget>[
            const SizedBox(height: AgoraTokens.s16),
            _EditorField(
              controller: _reasonController,
              label: l.tableOutOfOrderReasonLabel,
              tag: l.storeSetupRequired,
              hint: l.tableOutOfOrderReasonHint,
              helper: l.tableOutOfOrderQrNote,
              maxLines: 2,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(_outOfOrderReasonMaxLength),
              ],
              errorText: _submitted && _reasonController.text.trim().isEmpty
                  ? l.tableOutOfOrderReasonRequired
                  : null,
            ),
          ],
          if (reserved) ...<Widget>[
            const SizedBox(height: AgoraTokens.s16),
            _EditorField(
              controller: _reservedNoteController,
              label: l.tableReservedNoteLabel,
              tag: l.storeSetupOptional,
              hint: l.tableReservedNoteHint,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(_reservedNoteMaxLength),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// The zone field and, under it, the zones this café already uses — one tap
  /// fills the field, so "Terrace" is not typed three ways.
  ///
  /// Suggestions come from the owner's own tables (either home of the zone,
  /// see `TableService.tableFromOwnerRow`) and `stores.table_zones` once the
  /// café settings migration is applied. Free text either way: a new zone is
  /// simply typed.
  Widget _buildZoneField(AppLocalizations l) {
    final List<CoffeeShopTable> tables =
        ref.watch(tablesProvider).valueOrNull ?? const <CoffeeShopTable>[];
    final String storeId = (widget.existingTable?.storeId ?? '').trim().isNotEmpty
        ? widget.existingTable!.storeId.trim()
        : (tables.isEmpty ? '' : tables.first.storeId.trim());
    final List<String> listed = storeId.isEmpty
        ? const <String>[]
        : ref.watch(cafeShopSettingsProvider(storeId)).valueOrNull?.zones ??
            const <String>[];

    // Folded like the floor folds zones: trimmed, case-insensitive, first
    // spelling kept. The café's own ordered list first.
    final Map<String, String> byKey = <String, String>{};
    for (final String name in <String>[
      ...listed,
      for (final CoffeeShopTable table in tables) table.zone,
    ]) {
      final String trimmed = name.trim();
      if (trimmed.isEmpty) continue;
      byKey.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
    }
    final String current = _zoneController.text.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _EditorField(
          controller: _zoneController,
          label: l.tableZoneLabel,
          tag: l.storeSetupOptional,
          hint: l.tableZoneHint,
          helper: l.tableZoneHelper,
          textInputAction: TextInputAction.next,
          inputFormatters: <TextInputFormatter>[
            LengthLimitingTextInputFormatter(_zoneMaxLength),
          ],
          onSubmitted: (_) => _locationFocus.requestFocus(),
        ),
        if (byKey.isNotEmpty) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              for (final MapEntry<String, String> zone in byKey.entries)
                CafeZoneChip(
                  label: zone.value,
                  selected: current == zone.key,
                  onTap: () => setState(() {
                    _zoneController.text =
                        current == zone.key ? '' : zone.value;
                  }),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// The guest code: whether it is live, the printed plate, its link, and
  /// what can be done with both (spec §5B's QR card: live / print / switch
  /// off / replace).
  Widget _codeSection(
    AppLocalizations l,
    EditTableFormState formState, {
    required String? link,
    required bool needsCode,
    required bool isEditing,
  }) {
    final String? storeId = _storeIdForMenu(formState);
    final String? tableId =
        widget.existingTable?.id ?? formState.generatedTableId;
    final bool actionsOff = formState.isLoading || _qrBusy;

    final Widget? state = !isEditing
        ? null
        : _CodeStateWord(
            word: link == null
                ? l.cafeQrNone
                : formState.qrDisabled
                    ? l.cafeQrOff
                    : l.cafeQrLive,
            live: link != null && !formState.qrDisabled,
          );

    final String note = link != null
        ? l.tableQrNote
        : isEditing
            ? l.tableQrMissingNote
            : l.cafeQrNone;

    final List<Widget> children = <Widget>[];
    if (link == null && _qrPreparing) {
      children.add(const _CardSpinner());
    } else if (link != null) {
      if (formState.qrDisabled) {
        children
          ..add(_OffNote(text: l.tableQrOffNote))
          ..add(const SizedBox(height: AgoraTokens.s14));
      }
      children
        ..add(_buildQrPlate(l, link))
        ..add(const SizedBox(height: AgoraTokens.s14))
        ..add(_LinkLine(label: l.tableQrUrlLabel, link: link))
        ..add(const SizedBox(height: AgoraTokens.s14))
        ..add(
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              CafeButton(
                label: l.tableQrDownloadAction,
                icon: Icons.download_rounded,
                compact: true,
                onPressed: formState.isLoading ? null : _downloadQRCode,
              ),
              CafeButton(
                label: l.share,
                icon: Icons.share_rounded,
                compact: true,
                onPressed: formState.isLoading ? null : _shareQRCode,
              ),
              if (tableId != null) ...<Widget>[
                CafeButton(
                  label: l.tableQrRegenerateAction,
                  icon: Icons.autorenew_rounded,
                  compact: true,
                  onPressed: actionsOff ? null : () => _regenerateQr(l),
                ),
                CafeButton(
                  label: formState.qrDisabled
                      ? l.tableQrEnableAction
                      : l.tableQrDisableAction,
                  icon: formState.qrDisabled
                      ? Icons.qr_code_scanner_rounded
                      : Icons.block_rounded,
                  compact: true,
                  onPressed: actionsOff
                      ? null
                      : () => _setQrEnabled(l, enable: formState.qrDisabled),
                ),
              ],
              // Drawn only when there is a real store id to open it against.
              if (tableId != null && storeId != null)
                CafeButton(
                  label: l.tableGoToMenuAction,
                  icon: Icons.restaurant_menu_rounded,
                  tone: CafeButtonTone.quiet,
                  compact: true,
                  onPressed: () => context.pushNamed(
                    'cloudehub_menu',
                    extra: <String, String>{
                      'tableId': tableId,
                      'storeId': storeId,
                    },
                  ),
                ),
            ],
          ),
        );
    } else if (needsCode) {
      children.add(
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: CafeButton(
            label: l.tableQrMakeAction,
            icon: Icons.qr_code_2_rounded,
            tone: CafeButtonTone.quiet,
            onPressed: _qrBusy ? null : _makeQr,
          ),
        ),
      );
    }

    return _EditorSection(
      title: l.cafeTableCode,
      icon: Icons.qr_code_2,
      trailing: state,
      note: note,
      child: children.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
    );
  }

  /// The symbol itself, on the plate it is captured from.
  ///
  /// The plate stays WHITE on purpose, not `c-card`: this box is photographed
  /// by `RepaintBoundary`, printed and read by a camera, and a tinted or
  /// inverted ground fails to scan on a great many phones. Its caption and
  /// border are the café's darkest ink and a hairline, both scan-safe.
  Widget _buildQrPlate(AppLocalizations l, String link) {
    const palette = CafePalette.warm;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // The symbol is [AgoraTokens.qrSymbolSize] where the card has room for
        // it inside the plate's own 16 of padding, and whatever is left where
        // it does not. The floor of 96 is the point below which a version-7
        // symbol stops resolving at all.
        final double room = constraints.maxWidth.isFinite
            ? constraints.maxWidth - AgoraTokens.s16 * 2
            : AgoraTokens.qrSymbolSize;
        final double symbol =
            math.max(math.min(AgoraTokens.qrSymbolSize, room), 96.0);

        return Center(
          child: RepaintBoundary(
            key: _qrCodeKey,
            child: Container(
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
              decoration: BoxDecoration(
                // Deliberately white: a scanning requirement (see above).
                color: Colors.white,
                borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
                border: Border.all(
                  color: palette.hairline(0.12),
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  QrImageView(
                    data: link,
                    version: QrVersions.auto,
                    size: symbol,
                    // The modules stay the package's black: the symbol is
                    // printed and scanned, not themed.
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  // Bound to the symbol's own width so the caption wraps under
                  // it; an Arabic caption at a doubled text scale is wider
                  // than the plate otherwise.
                  SizedBox(
                    width: symbol,
                    child: Text(
                      l.tableQrScanCaption,
                      textAlign: TextAlign.center,
                      style: cafeProse(ref, AgoraTokens.title15)
                          .copyWith(color: palette.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Delete is refused while the table has an open tab (café pass 2B).
  ///
  /// Nothing else refuses it: `orders` names its table only inside
  /// `metadata.table_id` (no foreign key), and `table_orders.table_id` is
  /// `ON DELETE CASCADE`, so deleting a table under an open tab used to leave
  /// that tab in the till's "No table" group with no way to add a round. The
  /// check is the service's own definition of open (`getActiveOrdersForTable`),
  /// and a check that cannot run refuses too: an unknown answer is not "no".
  Future<void> _confirmDelete(AppLocalizations l) async {
    final table = widget.existingTable;
    if (table == null) return;
    try {
      if (table.storeId.trim().isEmpty) {
        throw StateError('The table names no store.');
      }
      final open = await ref
          .read(coffeeShopServiceProvider)
          .getActiveOrdersForTable(table.storeId, table.id);
      if (!mounted) return;
      if (open.isNotEmpty) {
        _showError(l.tableDeleteHasOpenTab);
        return;
      }
    } catch (e) {
      _showErrorDetail(l.tableDeleteCheckFailed, e);
      return;
    }
    _showDeleteDialog(l);
  }

  void _showDeleteDialog(AppLocalizations l) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => CafeSurface(
        child: Builder(
          builder: (BuildContext context) => _cafeDialog(
            context,
            title: l.tableDeleteTitle,
            body: l.tableDeleteBody,
            actions: <Widget>[
              CafeButton(
                label: l.cancel,
                compact: true,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
              CafeButton(
                label: l.delete,
                tone: CafeButtonTone.alarm,
                compact: true,
                onPressed: () => _deleteTable(dialogContext, l),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteTable(
    BuildContext dialogContext,
    AppLocalizations l,
  ) async {
    final service = ref.read(tableServiceProvider);
    final success = await service.deleteTable(widget.existingTable!.id);

    if (!mounted) return;
    if (dialogContext.mounted) {
      Navigator.of(dialogContext).pop();
    }

    if (success) {
      // Refresh tables list and clear form
      ref.refresh(tablesProvider);
      ref.read(editTableFormProvider.notifier).reset();

      _showSuccess(l.tableDeletedSuccess);
      context.go('/ManageTables');
    } else {
      _showError(l.tableDeleteFailed);
    }
  }
}

/// One selectable table state and how it is named and drawn.
@immutable
class _TableStatusOption {
  const _TableStatusOption(this.value, this.label, this.icon, this.state);

  /// The string written to `tables.status`. Unchanged from the dropdown this
  /// replaced.
  final String value;
  final String label;
  final IconData icon;

  /// The floor state it draws as, for its colour (spec §4).
  final CafeState state;
}

// ── Parts ───────────────────────────────────────────────────────────────────

/// The dark head of the page, the item panel's and the table detail's shape:
/// back, the title, and the one line that says what the page is for.
class _EditorHeader extends ConsumerWidget {
  const _EditorHeader({
    required this.title,
    required this.subtitle,
    required this.maxWidth,
    required this.inset,
    required this.onBack,
  });

  final String title;
  final String subtitle;
  final double maxWidth;
  final double inset;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);

    return Container(
      color: palette.dark,
      padding: EdgeInsetsDirectional.fromSTEB(
        inset - AgoraTokens.s10,
        MediaQuery.paddingOf(context).top + AgoraTokens.s10,
        inset,
        AgoraTokens.s16,
      ),
      child: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth + AgoraTokens.s10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              CafeHitArea(
                semanticLabel:
                    MaterialLocalizations.of(context).backButtonTooltip,
                onTap: onBack,
                // `arrow_back` declares `matchTextDirection`, so it points the
                // reader's way back in Arabic too.
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: AgoraTokens.icon22,
                  color: palette.card,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title20)
                          .copyWith(color: palette.card),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: cafeProse(ref, CafeType.label)
                          .copyWith(color: palette.card.withValues(alpha: 0.75)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A café card: a title (with an optional icon and trailing word), the line
/// that says what the section is for, and its fields.
class _EditorSection extends ConsumerWidget {
  const _EditorSection({
    required this.title,
    this.note,
    this.icon,
    this.trailing,
    this.child,
  });

  final String title;
  final String? note;
  final IconData? icon;
  final Widget? trailing;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final note = this.note;
    final child = this.child;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.13),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: AgoraTokens.icon19, color: palette.inkSecondary),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  title,
                  style: ref
                      .localizedStyle(AgoraTokens.title17)
                      .copyWith(color: palette.ink),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                trailing!,
              ],
            ],
          ),
          if (note != null && note.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              note,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.inkMuted),
            ),
          ],
          if (child != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            child,
          ],
        ],
      ),
    );
  }
}

/// The café's field: an eyebrow label (with its Required / Optional tag), a
/// hairline field, and under it either what the field does or what is wrong
/// with it.
class _EditorField extends ConsumerWidget {
  const _EditorField({
    required this.controller,
    required this.label,
    this.focusNode,
    this.tag,
    this.hint,
    this.helper,
    this.errorText,
    this.maxLines = 1,
    this.numeric = false,
    this.inputFormatters,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;
  final String? tag;
  final String? hint;
  final String? helper;
  final String? errorText;
  final int maxLines;

  /// A figure: Western digits, left to right, a number keyboard.
  final bool numeric;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final error = errorText;
    final hasError = error != null && error.isNotEmpty;
    final style = numeric
        ? cafeNumerals(AgoraTokens.numeral17).copyWith(color: palette.ink)
        : cafeProse(ref, CafeType.body).copyWith(color: palette.ink);

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          borderSide: BorderSide(color: color, width: width),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: cafeProse(ref, CafeType.label).copyWith(
                  color: palette.inkSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (tag != null) ...<Widget>[
              const SizedBox(width: 6),
              Text(
                tag!,
                style: cafeProse(ref, CafeType.label)
                    .copyWith(color: palette.inkDim),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          focusNode: focusNode,
          style: style,
          maxLines: maxLines,
          minLines: 1,
          textInputAction: textInputAction,
          keyboardType: numeric
              ? TextInputType.number
              : (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
          inputFormatters: inputFormatters,
          cursorColor: palette.accent,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: palette.page.withValues(alpha: 0.45),
            hintText: hint,
            hintStyle: cafeProse(ref, CafeType.body)
                .copyWith(color: palette.inkDim.withValues(alpha: 0.8)),
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
              vertical: 13,
            ),
            enabledBorder: hasError
                ? border(palette.alarm)
                : border(palette.hairline(0.16)),
            focusedBorder: border(hasError ? palette.alarm : palette.accent, 1.5),
          ),
        ),
        if (hasError) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.error_outline_rounded,
                  size: AgoraTokens.icon15, color: palette.alarm),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  error,
                  style: cafeProse(ref, CafeType.label).copyWith(
                    color: palette.alarm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ] else if (helper != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            helper!,
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.inkMuted),
          ),
        ],
      ],
    );
  }
}

/// One of the three states an owner sets, in the floor's own colour for it.
class _StatusChoice extends ConsumerWidget {
  const _StatusChoice({
    required this.label,
    required this.icon,
    required this.state,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final CafeState state;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final style = palette.styleFor(cafeTableStateOf(state));
    final ground = selected ? style.stripe : palette.card;
    final ink = selected ? palette.card : palette.inkSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
        child: Material(
          color: ground,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s14,
                vertical: AgoraTokens.s10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
                border: selected
                    ? null
                    : Border.all(
                        color: palette.hairline(0.16),
                        width: AgoraTokens.hairlineWidth,
                      ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    selected ? Icons.check_rounded : icon,
                    size: AgoraTokens.icon18,
                    color: selected ? palette.card : style.badgeInk,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, CafeType.label).copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The table as its floor tile will draw it, from the unsaved form.
///
/// The floor's own `CafeTableTile`, so the preview cannot drift from the
/// floor. Inert: it absorbs taps (its "Seat guests" is not a real button here)
/// and is hidden from screen readers, which read the form itself.
class _TilePreview extends ConsumerWidget {
  const _TilePreview({
    required this.table,
    required this.status,
    required this.compact,
  });

  final CafeFloorTable table;
  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    // Occupancy is an open tab and late is a clock; the form sets neither, so
    // the preview resolves from the status alone and never invents them.
    final state = resolveCafeState(
      rawStatus: status,
      hasOpenTab: false,
      isLate: false,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          l10n.preview,
          style: cafeProse(ref, CafeType.eyebrow)
              .copyWith(color: palette.inkDim),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: AbsorbPointer(
            child: SizedBox(
              width: _previewTileWidth,
              child: CafeTableTile(
                table: table,
                state: state,
                now: DateTime.now(),
                onOpen: () {},
                onSeat: () {},
                compact: compact,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "Live" / "Switched off" / "This table has no code yet." beside the code
/// card's title.
class _CodeStateWord extends ConsumerWidget {
  const _CodeStateWord({required this.word, required this.live});

  final String word;
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Flexible(
      child: Text(
        word,
        maxLines: 2,
        textAlign: TextAlign.end,
        overflow: TextOverflow.ellipsis,
        style: cafeProse(ref, CafeType.label).copyWith(
          color: live ? palette.availableInk : palette.inkDim,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// The note while a table's code is switched off.
class _OffNote extends ConsumerWidget {
  const _OffNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: palette.fill,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        border: Border.all(
          color: palette.hairline(0.22),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.block_rounded,
              size: AgoraTokens.icon19, color: palette.inkDim),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              text,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// The link behind the code. A URL is Latin punctuation and must not be
/// reordered by an Arabic paragraph, so it is pinned left to right.
class _LinkLine extends ConsumerWidget {
  const _LinkLine({required this.label, required this.link});

  final String label;
  final String link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: cafeProse(ref, CafeType.eyebrow)
              .copyWith(color: palette.inkDim),
        ),
        const SizedBox(height: 4),
        SelectableText(
          link,
          textDirection: TextDirection.ltr,
          style: cafeNumerals(CafeType.small)
              .copyWith(color: palette.accentDeep),
        ),
      ],
    );
  }
}

/// The code card while the table's code is being prepared.
class _CardSpinner extends StatelessWidget {
  const _CardSpinner();

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s18),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: palette.accent,
          ),
        ),
      ),
    );
  }
}

/// The sticky bar: the save error (headline and the server's own reason),
/// Delete on edit only, and Save.
class _SaveBar extends ConsumerWidget {
  const _SaveBar({
    required this.label,
    required this.busy,
    required this.onSave,
    required this.onDelete,
    required this.error,
    required this.errorDetail,
    required this.maxWidth,
    required this.inset,
    required this.wide,
  });

  final String label;
  final bool busy;
  final VoidCallback onSave;
  final VoidCallback? onDelete;
  final String? error;
  final String? errorDetail;
  final double maxWidth;
  final double inset;
  final bool wide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final error = this.error;
    final detail = errorDetail;
    final onDelete = this.onDelete;

    final Widget save = _SaveButton(label: label, busy: busy, onPressed: onSave);

    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        border: BorderDirectional(
          top: BorderSide(
            color: palette.hairline(0.12),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: inset,
            vertical: AgoraTokens.s14,
          ),
          child: Align(
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (error != null) ...<Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(Icons.error_outline_rounded,
                            size: AgoraTokens.icon19, color: palette.alarm),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                error,
                                style: cafeProse(ref, CafeType.label)
                                    .copyWith(
                                  color: palette.alarm,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (detail != null && detail.trim().isNotEmpty)
                                // The server's own words, verbatim.
                                Text(
                                  detail,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: cafeProse(ref, CafeType.label)
                                      .copyWith(color: palette.inkMuted),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AgoraTokens.s10),
                  ],
                  Row(
                    children: <Widget>[
                      if (onDelete != null) ...<Widget>[
                        _DeleteAction(onPressed: busy ? null : onDelete),
                        const SizedBox(width: AgoraTokens.s14),
                      ],
                      if (wide) ...<Widget>[
                        const Spacer(),
                        SizedBox(width: 280, child: save),
                      ] else
                        Expanded(child: save),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Save: the dark primary, with its own busy state.
class _SaveButton extends ConsumerWidget {
  const _SaveButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        // The editor's one primary action, in the café accent (redesign:
        // one primary per view). Card on accent measures 4.6:1.
        color: busy ? palette.accent.withValues(alpha: 0.6) : palette.accent,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
        child: InkWell(
          onTap: busy ? null : onPressed,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s18,
              vertical: 13,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (busy) ...<Widget>[
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.card,
                    ),
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title15)
                        .copyWith(color: palette.card),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Delete, drawn quietly: alarm ink on a hairline, never a filled red button
/// beside Save.
class _DeleteAction extends ConsumerWidget {
  const _DeleteAction({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final enabled = onPressed != null;
    final ink = palette.alarm.withValues(alpha: enabled ? 1 : 0.45);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
              border: Border.all(
                color: palette.alarm.withValues(alpha: 0.35),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.delete_outline_rounded,
                    size: AgoraTokens.icon19, color: ink),
                const SizedBox(width: 6),
                Text(
                  l10n.delete,
                  style: cafeProse(ref, CafeType.label).copyWith(
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
