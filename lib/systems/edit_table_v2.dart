// DIRECTION CONTRACT — the table editor. Routed at `/CreateTables`, with an
// existing `CoffeeShopTable` handed through `state.extra` when the floor grid
// opens it to edit one. It is the screen that puts a table on the floor and
// prints the code a guest scans.
//
// THERE IS NO SPEC SCREEN FOR THIS. The specification is 29 pages and exactly
//   26 screens (1a–1f, 2a–2i, 3a–3c, 4a–4h), every one of them a marketplace
//   surface; there is no point-of-sale screen anywhere in it. So this extends
//   the system rather than transcribing a frame.
//
// IT IS A MERCHANT FORM, SO IT IS BUILT FROM THE MERCHANT FORM PARTS.
//   `merchant_form_parts.dart` already owns the frame, the section, the field,
//   the field pair, the panel, the chip, the panel action and the primary
//   button that the add-product, edit-product, compose and categories screens
//   are drawn with. This screen reuses all of them rather than inventing a
//   fifth field style: an owner who has listed a product should recognise this
//   page as the same tool. Nothing in that shared file was edited.
//
// WHICH BACKEND THIS REALLY TALKS TO. **Supabase, not Firestore.**
//   `TableService` (`servicestable_service.dart`) is a `SupabaseDBService` and
//   a `Supabase.instance.client` over the `tables` table; `store_id` is
//   resolved from `stores.owner_id = auth.uid`. The comments this file used to
//   carry — "Firestore doc already exists", "use Firestore-generated ID" —
//   were left over from `firestore_structure_v2.dart` and were simply wrong
//   about where the writes go. They are corrected rather than restyled. The
//   ids are `Uuid().v4()` generated client-side, not by any server.
//
// BEHAVIOUR PRESERVED VERBATIM. Every save path, in order:
//   * EDIT → `updateTable` with the table's CURRENT link re-sent (the form's
//     `qrCodeUrl`, falling back to the one it was opened with; since
//     2026-09-15 opening a table or "New code" can rewrite `qr_code`),
//     then `setQRCode(qrLink ?? '', tableId)`, then `refresh(tablesProvider)`
//     and `refresh(tableProvider(tableId))`. Failure clears loading.
//   * QR (2026-09-15, café orders require the table's code): opening an
//     existing table runs `TableService.ensureTableQr` (mints a missing token,
//     keeps `qr_code` equal to it). The panel adds "New code"
//     (`regenerateTableQr`, confirmed) and "Turn code off"
//     (`disableTableQr`, confirmed) / "Turn code on" (`enableTableQr`), plus
//     a note while the code is off. A table with no link gets "Make a code"
//     outside the panel.
//   * CREATE → `createTable` first (the service writes status 'available' and
//     `capacity ?? 4` regardless of what the form holds), then
//     `generateTableLink` on the returned id, then a second `updateTable` that
//     writes the chosen status and the generated link, then `setQRCode` and
//     `refresh(tablesProvider)`.
//   * Validation: exactly one rule, a non-blank table number, and the save is
//     abandoned before any write when it fails. The old `Form`/`TextFormField`
//     machinery is replaced by the `_submitted` + `errorText` pattern the
//     other merchant forms use, because `MerchantTextField` is a `TextField`;
//     the rule and the moment it fires are unchanged.
//   * Delete: the same confirmation, the same `deleteTable`, the same
//     `refresh(tablesProvider)` + `reset()` + `context.go('/ManageTables')`.
//   * QR download: the same `RepaintBoundary` capture at pixelRatio 3, the
//     same `table_<n>_qr_code_<ms>.png` name, the same web blob-anchor path
//     and the same external-storage → documents fallback on mobile.
//   * QR share: the same web text-share plus three-step clipboard fallback
//     (Flutter `Clipboard` → `navigator.clipboard` → hidden textarea and
//     `execCommand`), and the same `shareXFiles` image share on mobile.
//
// TWO REPAIRS, FLAGGED RATHER THAN SMUGGLED.
//   1. "Go to Menu" passed `service.currentUserId` as the `storeId`. That is
//      the *owner's auth uid*, not a store id — the menu would open against a
//      store that does not exist. The store id is now taken from the table's
//      own row when editing, and otherwise parsed out of the generated QR
//      link, which carries `?storeId=` by construction. When neither is
//      available the action is not drawn at all, rather than drawn pointing
//      at nothing.
//   2. The QR panel is shown only for a link that is a non-empty string. The
//      update path can call `setQRCode('')` for a table that has no link yet,
//      which previously rendered `QrImageView(data: '')`.
//
// KNOWN AND NOT FIXED HERE — these need a service change, not a screen one:
//   * A field cannot be *cleared*. `EditTableFormNotifier.updateField` merges
//     with `??`, and `TableService.updateTable` writes each column only
//     `if (x != null)`, so blanking capacity, location or notes leaves the old
//     value in the row. The optional fields therefore promise "Optional" and
//     do not promise "leave blank to remove".
//   * `createTable` ignores the chosen status and the chosen capacity default
//     (`capacity ?? 4`); the follow-up `updateTable` is what actually applies
//     the status. A create that fails between the two leaves a table that is
//     always 'available' with no link.
//
// WIDTHS THIS WAS REASONED AGAINST. `MerchantFormFrame` owns the page inset
//   and the column cap and branches on its **own `LayoutBuilder`
//   constraints**; nothing below it reads `MediaQuery`.
//   1440: 1440 − 2×32 = 1376 → column 700 ([AgoraTokens.webFormColumnMax]).
//   1280×800 landscape: 1216 → 700.   1024×768 landscape: 960 → 700.
//   900: 836 → 700.  A counter tablet in landscape is the first-class case and
//        both tablet widths land on the desktop composition with room to
//        spare; the 46-high field and the 17px section title come with it.
//   899: mobile, inset 18 → 863 available, capped at the 424 mobile frame.
//   424: 388 content.   320: 284 content.
//   The number-and-capacity row is the only pair sharing a line: at 700 each
//   half is 342 (318 of text measure), at 388 each is 186 (162), and at 284 it
//   is below [AgoraTokens.formFieldPairFloor] (336) so [MerchantFieldPair]
//   stacks it — which is what keeps a floating Arabic "عدد المقاعد" label on
//   one line at a raised text scale.
//   The QR panel's inner width is 664 / 352 / 248 at those three; the symbol is
//   [AgoraTokens.qrSymbolSize] (200) and is additionally clamped to whatever
//   the panel hands it, so it cannot overflow even at 320.
//   The four status chips sit in a `Wrap`; the longest, "Out of Order", is
//   about 102 painted, so 248 takes two per line and 664 takes all four.
//   The header row is a 38 back box, a 38 delete box and two 10 gaps — 96
//   fixed — leaving 188 for the title at 320, where "Edit table" at 22/900
//   measures about 110 and about 143 at a 1.3 text scale.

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

import '../Widgets/Froms/merchant_form_parts.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../helpers/snackbar_helper.dart';
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import 'providerstable_providers.dart';
import 'table_models.dart';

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

  final FocusNode _tableNumberFocus = FocusNode();
  final FocusNode _capacityFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _notesFocus = FocusNode();

  final GlobalKey _qrCodeKey = GlobalKey();

  /// True once the owner has pressed Save. The one field error is shown only
  /// after that, the way the other merchant forms do it — the original's
  /// `Form.validate()` fired at exactly the same moment.
  bool _submitted = false;

  /// A QR write (make, new code, off, on) is in flight. Separate from the
  /// form's `isLoading`, which belongs to Save.
  bool _qrBusy = false;

  @override
  void initState() {
    super.initState();
    // Initialize form state from widget data or provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.existingTable != null) {
        // Initialize from existing table
        ref.read(editTableFormProvider.notifier).initializeFromTable(
              widget.existingTable!,
            );
        _populateControllers(widget.existingTable!);
        // Café orders require the table's code: a table opened here with no
        // token gets one now, and the panel shows the live link and whether
        // the code is switched off.
        _prepareQr(widget.existingTable!.id);
      } else {
        // Clear form for new table
        ref.read(editTableFormProvider.notifier).reset();
      }
    });
  }

  void _populateControllers(CoffeeShopTable table) {
    _tableNumberController.text = table.tableNumber;
    _capacityController.text = table.capacity?.toString() ?? '';
    _locationController.text = table.location ?? '';
    _notesController.text = table.notes ?? '';
  }

  @override
  void dispose() {
    _tableNumberController.dispose();
    _capacityController.dispose();
    _locationController.dispose();
    _notesController.dispose();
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
          capacity: int.tryParse(capacityText),
          clearCapacity: capacityText.isEmpty,
          status: ref.read(editTableFormProvider).status,
          location: location.isEmpty ? null : location,
          clearLocation: location.isEmpty,
          notes: notes.isEmpty ? null : notes,
          clearNotes: notes.isEmpty,
        );
  }

  Future<void> _saveTable() async {
    // The one validation rule the `Form` carried, at the same moment.
    setState(() => _submitted = true);
    if (_tableNumberController.text.trim().isEmpty) return;

    final AppLocalizations l = _l10n;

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
        );

        if (mounted) {
          if (success) {
            // Update provider state
            ref
                .read(editTableFormProvider.notifier)
                .setQRCode(qrLink ?? '', tableId);

            _showSuccess(l.tableUpdatedSuccess);

            // Refresh the tables list to keep it visible
            ref.refresh(tablesProvider);
            ref.refresh(tableProvider(tableId));
          } else {
            _showError(l.tableUpdateFailed);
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
        );

        // Update provider state with new table and QR code
        ref.read(editTableFormProvider.notifier).setQRCode(qrLink, newTableId);

        if (mounted) {
          _showSuccess(l.tableCreatedSuccess);

          // Refresh the tables list to show new table
          ref.refresh(tablesProvider);
        }
      }
    } catch (e) {
      _showErrorDetail(l.tableEditorSaveFailed, e);
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    SnackBarHelper.success(context, message);
  }

  /// The table this editor's QR actions apply to, once one exists.
  String? get _qrTableId =>
      widget.existingTable?.id ?? ref.read(editTableFormProvider).generatedTableId;

  /// Makes sure [tableId] has a code, then shows its live link and whether it
  /// is switched off. True when the panel now shows a working link.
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

  /// The delete dialog's shape, for the two QR changes that stop guests
  /// ordering. Pops true on confirm.
  Future<bool?> _confirmQrChange(
    AppLocalizations l, {
    required String title,
    required String body,
    required String action,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r18),
          ),
          title: Text(
            title,
            style: ref
                .localizedStyle(AgoraTokens.title17)
                .copyWith(color: colorScheme.onSurface),
          ),
          content: Text(
            body,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          actionsPadding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s16,
            0,
            AgoraTokens.s16,
            AgoraTokens.s16,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l.cancel,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
            SizedBox(
              height: AgoraTokens.secondaryButtonMax,
              child: ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.error,
                  foregroundColor: colorScheme.onError,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                  ),
                ),
                child: Text(
                  action,
                  style: ref.localizedStyle(AgoraTokens.title15),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    SnackBarHelper.error(context, message);
  }

  /// A localised headline with the thrown reason kept under it.
  ///
  /// The original printed `'Error: $e'` and nothing else, which is unreadable
  /// to an Arabic reader — but throwing the reason away would be worse: the
  /// most likely failure here is `TableService.createTable`'s "No active store
  /// found for user … Please create a store first", and an owner who is told
  /// only "could not save" has no way to learn that. So the sentence is
  /// localised and the reason is kept verbatim beneath it.
  void _showErrorDetail(String headline, Object reason) {
    if (!mounted) return;
    SnackBarHelper.error(context, reason.toString(), title: headline);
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

  /// Where the floor grid is. The editor is reached by `push` from the grid's
  /// "add" button and by `go` from a card's edit action — `go` leaves nothing
  /// to pop, so the fallback is the same destination the delete path uses.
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
    // An existing table with no link has no QR panel, so the way to make a
    // code has to live outside it: without a code no guest can order there.
    final bool needsCode =
        isEditing && (stored == null || stored.trim().isEmpty);

    return MerchantFormFrame(
      title: isEditing ? l.tableEditorEditTitle : l.tableEditorCreateTitle,
      subtitle: l.tableEditorSubtitle,
      onBack: _leave,
      trailing: isEditing
          ? MerchantIconButton(
              icon: Icons.delete_outline_rounded,
              tooltip: l.delete,
              onPressed: () => _showDeleteDialog(l),
            )
          : null,
      footer: MerchantPrimaryButton(
        label: isEditing ? l.tableUpdateAction : l.tableCreateAction,
        isBusy: formState.isLoading,
        onPressed: _saveTable,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // The code stays at the top of the page, where it lands in view the
          // moment a create succeeds. Moving it below the fields would put the
          // one thing the owner came for behind a scroll.
          if (link != null)
            MerchantSection(
              title: l.tableQrSection,
              note: l.tableQrNote,
              showRule: false,
              children: <Widget>[_buildQrPanel(l, formState, link)],
            ),
          if (link == null && needsCode)
            MerchantSection(
              title: l.tableQrSection,
              note: l.tableQrMissingNote,
              showRule: false,
              children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: MerchantPanelAction(
                    label: l.tableQrMakeAction,
                    icon: Icons.qr_code_2_rounded,
                    isPrimary: true,
                    onPressed: _qrBusy ? null : _makeQr,
                  ),
                ),
              ],
            ),
          MerchantSection(
            title: l.tableEditorIdentitySection,
            note: l.tableEditorIdentityNote,
            showRule: link != null || needsCode,
            children: <Widget>[
              MerchantFieldPair(
                first: MerchantTextField(
                  controller: _tableNumberController,
                  focusNode: _tableNumberFocus,
                  label: l.tableNumberLabel,
                  hint: l.tableNumberHint,
                  helper: l.storeSetupRequired,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _capacityFocus.requestFocus(),
                  errorText: _submitted &&
                          _tableNumberController.text.trim().isEmpty
                      ? l.tableNumberRequired
                      : null,
                  onChanged: (_) {
                    _updateFormState();
                    if (_submitted) setState(() {});
                  },
                ),
                second: MerchantTextField(
                  controller: _capacityController,
                  focusNode: _capacityFocus,
                  label: l.capacity,
                  hint: l.tableCapacityHint,
                  helper: l.storeSetupOptional,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  // Deliberately NOT pinned to `TextDirection.ltr`. Digits are
                  // strong-LTR under the bidi algorithm and already render
                  // correctly inside an Arabic paragraph, and
                  // `TextField.textDirection` also reaches the decoration —
                  // pinning it would left-align this field's floating label
                  // beside a right-aligned one on the table number, in the one
                  // row where the two sit side by side.
                  onSubmitted: (_) => _locationFocus.requestFocus(),
                  onChanged: (_) => _updateFormState(),
                ),
              ),
            ],
          ),
          MerchantSection(
            title: l.tableStatusLabel,
            note: l.tableStatusNote,
            children: <Widget>[_buildStatusChips(l, formState)],
          ),
          MerchantSection(
            title: l.tableEditorPlacementSection,
            note: l.tableEditorPlacementNote,
            children: <Widget>[
              MerchantTextField(
                controller: _locationController,
                focusNode: _locationFocus,
                label: l.location,
                hint: l.tableLocationHint,
                helper: l.storeSetupOptional,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _notesFocus.requestFocus(),
                onChanged: (_) => _updateFormState(),
              ),
              MerchantTextField(
                controller: _notesController,
                focusNode: _notesFocus,
                label: l.notes,
                hint: l.tableNotesHint,
                helper: l.storeSetupOptional,
                maxLines: 3,
                onChanged: (_) => _updateFormState(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The four states a table can be set to, as a single-select group.
  ///
  /// A `Wrap` and not a dropdown: on a counter tablet the owner is standing up
  /// with one hand free, and four visible targets beat a menu that has to be
  /// opened to learn what is in it. The values written are unchanged —
  /// 'available', 'occupied', 'reserved', 'out_of_order'.
  Widget _buildStatusChips(AppLocalizations l, EditTableFormState formState) {
    final List<_TableStatusOption> options = <_TableStatusOption>[
      _TableStatusOption('available', l.available, Icons.check_circle_outline),
      _TableStatusOption('occupied', l.occupied, Icons.person_outline_rounded),
      _TableStatusOption('reserved', l.reserved, Icons.event_available_rounded),
      _TableStatusOption(
          'out_of_order', l.outOfOrder, Icons.do_not_disturb_on_outlined),
    ];

    return Wrap(
      spacing: kMerchantControlGap,
      runSpacing: kMerchantControlGap,
      children: <Widget>[
        for (final _TableStatusOption option in options)
          MerchantChoiceChip(
            label: option.label,
            icon: option.icon,
            isSelected: formState.status == option.value,
            onTap: () => ref
                .read(editTableFormProvider.notifier)
                .updateField(status: option.value),
          ),
      ],
    );
  }

  /// The printed code, its link, and what can be done with both.
  Widget _buildQrPanel(
    AppLocalizations l,
    EditTableFormState formState,
    String link,
  ) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String? storeId = _storeIdForMenu(formState);
    final String? tableId =
        widget.existingTable?.id ?? formState.generatedTableId;

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // `MerchantPanelHeader` carries a text marker but no trailing
          // control, so the row is composed here from the same pieces. (If it
          // ever gains a `trailing`, this should collapse back onto it.)
          Row(
            children: <Widget>[
              Icon(
                Icons.qr_code_2_rounded,
                size: AgoraTokens.icon20,
                color: AgoraTokens.accentOn(context),
              ),
              const SizedBox(width: kMerchantControlGap),
              Expanded(
                child: Text(
                  l.tableWithNumber(formState.tableNumber),
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              const SizedBox(width: kMerchantControlGap),
              MerchantIconButton(
                icon: Icons.close_rounded,
                tooltip: l.tableQrHideAction,
                onPressed: () => ref
                    .read(editTableFormProvider.notifier)
                    .toggleQRCodeVisibility(),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s16),
          if (formState.qrDisabled) ...<Widget>[
            Container(
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withOpacity(0.45),
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
                border: Border.all(color: colorScheme.error.withOpacity(0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.block_rounded,
                    size: AgoraTokens.icon20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: kMerchantControlGap),
                  Expanded(
                    child: Text(
                      l.tableQrOffNote,
                      style: ref
                          .localizedStyle(AgoraTokens.label125)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AgoraTokens.s16),
          ],
          _buildQrPlate(l, link),
          const SizedBox(height: AgoraTokens.s16),
          Text(
            l.tableQrUrlLabel,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          // A URL is Latin punctuation and must not be reordered by an Arabic
          // paragraph direction, so it is pinned left-to-right.
          SelectableText(
            link,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            style: AgoraTokens.numerals(AgoraTokens.body125)
                .copyWith(color: AgoraTokens.accentOn(context)),
          ),
          const SizedBox(height: AgoraTokens.s16),
          Wrap(
            spacing: kMerchantControlGap,
            runSpacing: kMerchantControlGap,
            children: <Widget>[
              MerchantPanelAction(
                label: l.tableQrDownloadAction,
                icon: Icons.download_rounded,
                onPressed: formState.isLoading ? null : _downloadQRCode,
              ),
              MerchantPanelAction(
                label: l.share,
                icon: Icons.share_rounded,
                onPressed: formState.isLoading ? null : _shareQRCode,
              ),
              if (tableId != null) ...<Widget>[
                MerchantPanelAction(
                  label: l.tableQrRegenerateAction,
                  icon: Icons.autorenew_rounded,
                  onPressed: formState.isLoading || _qrBusy
                      ? null
                      : () => _regenerateQr(l),
                ),
                MerchantPanelAction(
                  label: formState.qrDisabled
                      ? l.tableQrEnableAction
                      : l.tableQrDisableAction,
                  icon: formState.qrDisabled
                      ? Icons.qr_code_scanner_rounded
                      : Icons.block_rounded,
                  onPressed: formState.isLoading || _qrBusy
                      ? null
                      : () => _setQrEnabled(l, enable: formState.qrDisabled),
                ),
              ],
              // Drawn only when there is a real store id to open it against.
              if (tableId != null && storeId != null)
                MerchantPanelAction(
                  label: l.tableGoToMenuAction,
                  icon: Icons.restaurant_menu_rounded,
                  isPrimary: true,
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
        ],
      ),
    );
  }

  /// The symbol itself, on the white plate it is captured from.
  ///
  /// The plate stays white and its caption navy in **both** themes: this box is
  /// photographed by `RepaintBoundary` and read by a camera, and an inverted QR
  /// code fails to scan on a great many phones. It is the one surface on these
  /// two screens that does not follow the theme, and that is a scanning
  /// requirement rather than an oversight.
  Widget _buildQrPlate(AppLocalizations l, String link) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // The symbol is [AgoraTokens.qrSymbolSize] where the panel has room for
        // it inside the plate's own 16 of padding, and whatever is left where
        // it does not. The floor of 96 is the point below which a version-7
        // symbol stops resolving at all; the panel is 248 wide at the narrowest
        // viewport this app supports, so it is never reached in practice.
        final double room = constraints.maxWidth.isFinite
            ? constraints.maxWidth - AgoraTokens.s16 * 2
            : AgoraTokens.qrSymbolSize;
        final double symbol =
            math.max(math.min(AgoraTokens.qrSymbolSize, room), 96.0);

        return Center(
          child: RepaintBoundary(
            key: _qrCodeKey,
            child: Container(
              padding: const EdgeInsets.all(AgoraTokens.s16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                border: Border.all(
                  color: AgoraTokens.navy.withOpacity(0.12),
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
                    backgroundColor: Colors.white,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  // Bound to the symbol's own width so the caption wraps under
                  // it. Without this the `Column` is as wide as its widest
                  // child, and an Arabic caption at a doubled text scale runs
                  // about 260 against a 216 plate — a horizontal overflow that
                  // no analyzer can see.
                  SizedBox(
                    width: symbol,
                    child: Text(
                      l.tableQrScanCaption,
                      textAlign: TextAlign.center,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: AgoraTokens.navy),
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

  void _showDeleteDialog(AppLocalizations l) {
    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ColorScheme colorScheme = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          backgroundColor: colorScheme.surface,
          surfaceTintColor: colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r18),
          ),
          title: Text(
            l.tableDeleteTitle,
            style: ref
                .localizedStyle(AgoraTokens.title17)
                .copyWith(color: colorScheme.onSurface),
          ),
          content: Text(
            l.tableDeleteBody,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          actionsPadding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s16,
            0,
            AgoraTokens.s16,
            AgoraTokens.s16,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                l.cancel,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
            SizedBox(
              height: AgoraTokens.secondaryButtonMax,
              child: ElevatedButton(
                onPressed: () => _deleteTable(dialogContext, l),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.error,
                  foregroundColor: colorScheme.onError,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                  ),
                ),
                child: Text(
                  l.delete,
                  style: ref.localizedStyle(AgoraTokens.title15),
                ),
              ),
            ),
          ],
        );
      },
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
  const _TableStatusOption(this.value, this.label, this.icon);

  /// The string written to `tables.status`. Unchanged from the dropdown this
  /// replaced.
  final String value;
  final String label;
  final IconData icon;
}
