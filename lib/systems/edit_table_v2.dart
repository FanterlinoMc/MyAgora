import 'dart:io' show File;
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

import '../Widgets/adaptive_appbar.dart';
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
  final _formKey = GlobalKey<FormState>();
  final _tableNumberController = TextEditingController();
  final _capacityController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  final GlobalKey _qrCodeKey = GlobalKey();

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
    super.dispose();
  }

  // Update form state when controllers change
  void _updateFormState() {
    ref.read(editTableFormProvider.notifier).updateField(
          tableNumber: _tableNumberController.text.trim(),
          capacity: int.tryParse(_capacityController.text.trim()),
          status: ref.read(editTableFormProvider).status,
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
  }

  Future<void> _saveTable() async {
    if (!_formKey.currentState!.validate()) return;

    // Update form state before saving
    _updateFormState();
    ref.read(editTableFormProvider.notifier).setLoading(true);

    try {
      final service = ref.read(tableServiceProvider);
      final formState = ref.read(editTableFormProvider);
      final isEditing = widget.existingTable != null;

      if (isEditing) {
        // ✅ EDIT: Use existing table ID, Firestore doc already exists
        final tableId = widget.existingTable!.id;
        final qrLink = widget.existingTable!.qrCodeUrl; // Keep existing QR

        final success = await service.updateTable(
          tableId: tableId,
          tableNumber: formState.tableNumber,
          capacity: formState.capacity,
          status: formState.status,
          location: formState.location,
          notes: formState.notes,
          qrCodeUrl: qrLink,
        );

        if (mounted) {
          if (success) {
            // Update provider state
            ref
                .read(editTableFormProvider.notifier)
                .setQRCode(qrLink ?? '', tableId);

            _showSuccess('Table updated successfully!');

            // Refresh the tables list to keep it visible
            ref.refresh(tablesProvider);
            ref.refresh(tableProvider(tableId));
          } else {
            _showError('Failed to update table');
            ref.read(editTableFormProvider.notifier).setLoading(false);
          }
        }
      } else {
        // ✅ CREATE: Create table FIRST, then use Firestore-generated ID
        final newTableId = await service.createTable(
          tableNumber: formState.tableNumber,
          capacity: formState.capacity,
          location: formState.location,
          notes: formState.notes,
          qrCodeUrl: null, // Will be set when generating QR link
        );

        final qrLink = await service.generateTableLink(tableId: newTableId);
        // ✅ NOW generate QR link using the Firestore-generated ID

        // ✅ UPDATE table with the generated QR code URL in Firestore
        await service.updateTable(
          tableId: newTableId,
          tableNumber: formState.tableNumber,
          capacity: formState.capacity,
          status: formState.status,
          location: formState.location,
          notes: formState.notes,
          qrCodeUrl: qrLink, // ✅ Now set with generated URL
        );

        // Update provider state with new table and QR code
        ref.read(editTableFormProvider.notifier).setQRCode(qrLink, newTableId);

        if (mounted) {
          _showSuccess('Table created successfully!');

          // Refresh the tables list to show new table
          ref.refresh(tablesProvider);
        }
      }
    } catch (e) {
      _showError('Error: ${e.toString()}');
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _downloadQRCode() async {
    final formState = ref.read(editTableFormProvider);
    if (formState.qrCodeUrl == null) return;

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
          _showSuccess('QR code downloaded successfully');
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
              _showSuccess('QR code saved to Downloads/$fileName');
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
      if (mounted) {
        _showError('Failed to download QR code: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  Future<void> _saveToDocuments(Uint8List pngBytes, String fileName) async {
    if (kIsWeb) return; // Skip on web

    try {
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      if (mounted) {
        _showSuccess('QR code saved to Documents/$fileName');
      }
    } catch (e) {
      if (mounted) {
        _showError('Failed to save QR code: ${e.toString()}');
      }
    }
  }

  Future<void> _shareQRCode() async {
    final formState = ref.read(editTableFormProvider);
    if (formState.qrCodeUrl == null) return;

    try {
      ref.read(editTableFormProvider.notifier).setLoading(true);

      if (kIsWeb) {
        // Web platform: Share URL only (Web Share API)
        await Share.share(
          'QR Code for Table ${formState.tableNumber}\n\nScan to view menu: ${formState.qrCodeUrl}',
          subject: 'Table ${formState.tableNumber} QR Code',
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
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Link copied to clipboard')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not copy link to clipboard')),
            );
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
          text:
              'QR Code for Table ${formState.tableNumber}\n\nScan to view menu: ${formState.qrCodeUrl}',
          subject: 'Table ${formState.tableNumber} QR Code',
        );

        if (mounted) {
          _showSuccess('QR code shared successfully');
        }
      }
    } catch (e) {
      if (mounted) {
        _showError('Failed to share QR code: ${e.toString()}');
      }
    } finally {
      if (mounted) {
        ref.read(editTableFormProvider.notifier).setLoading(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existingTable != null;
    final formState = ref.watch(editTableFormProvider);

    return Scaffold(
      appBar: AdaptiveAppBar(
        title: Text(isEditing ? 'Edit Table' : 'Create New Table'),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _showDeleteDialog(context),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          curve: Curves.easeOut,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
            if (formState.showQRCode && formState.qrCodeUrl != null)
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Table ${formState.tableNumber}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              ref
                                  .read(editTableFormProvider.notifier)
                                  .toggleQRCodeVisibility();
                            },
                            tooltip: 'Hide QR Code',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // QR Code Display with RepaintBoundary for capture
                      RepaintBoundary(
                        key: _qrCodeKey,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.grey.shade300,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            children: [
                              QrImageView(
                                data: formState.qrCodeUrl!,
                                version: QrVersions.auto,
                                size: 200.0,
                                backgroundColor: Colors.white,
                                errorCorrectionLevel: QrErrorCorrectLevel.M,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Scan to view menu',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Colors.black,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // QR Code URL
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'QR Code URL:',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            SelectableText(
                              formState.qrCodeUrl!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    decoration: TextDecoration.underline,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  formState.isLoading ? null : _downloadQRCode,
                              icon: const Icon(Icons.download),
                              label: const Text('Download QR'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  formState.isLoading ? null : _shareQRCode,
                              icon: const Icon(Icons.share),
                              label: const Text('Share'),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Button to go to menu page
                      Builder(
                        builder: (context) {
                          final tableId = widget.existingTable?.id ??
                              formState.generatedTableId;
                          final service = ref.read(tableServiceProvider);
                          final storeId = service.currentUserId;
                          if (tableId != null && storeId != null) {
                            return SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  context.pushNamed(
                                    'cloudehub_menu',
                                    extra: {
                                      'tableId': tableId,
                                      'storeId': storeId,
                                    },
                                  );
                                },
                                icon: const Icon(Icons.restaurant_menu),
                                label: const Text('Go to Menu'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            // Table Number
            TextFormField(
              controller: _tableNumberController,
              decoration: const InputDecoration(
                labelText: 'Table Number *',
                hintText: 'e.g., 1, 2, A1, B2',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.numbers),
              ),
              onChanged: (_) => _updateFormState(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a table number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Capacity
            TextFormField(
              controller: _capacityController,
              decoration: const InputDecoration(
                labelText: 'Capacity (optional)',
                hintText: 'Number of seats',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.people),
              ),
              keyboardType: TextInputType.number,
              onChanged: (_) => _updateFormState(),
            ),
            const SizedBox(height: 16),

            // Status
            DropdownButtonFormField<String>(
              value: formState.status,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.info),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'available',
                  child: Text('Available'),
                ),
                DropdownMenuItem(
                  value: 'occupied',
                  child: Text('Occupied'),
                ),
                DropdownMenuItem(
                  value: 'reserved',
                  child: Text('Reserved'),
                ),
                DropdownMenuItem(
                  value: 'out_of_order',
                  child: Text('Out of Order'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  ref.read(editTableFormProvider.notifier).updateField(
                        status: value,
                      );
                }
              },
            ),
            const SizedBox(height: 16),

            // Location
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                labelText: 'Location (optional)',
                hintText: 'e.g., Indoor, Outdoor, Window',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.location_on),
              ),
              onChanged: (_) => _updateFormState(),
            ),
            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Additional information',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.notes),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
              onChanged: (_) => _updateFormState(),
            ),
            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: formState.isLoading ? null : _saveTable,
                icon: formState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(isEditing ? Icons.save : Icons.add),
                label: Text(
                  formState.isLoading
                      ? 'Saving...'
                      : isEditing
                          ? 'Update Table'
                          : 'Create Table',
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
        context: context,
          builder: (context) => AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: MediaQuery.of(context).viewInsets,
            child: AlertDialog(
                title: const Text('Delete Table'),
                content: const Text(
                    'Are you sure you want to delete this table? This action cannot be undone.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      final service = ref.read(tableServiceProvider);
                      final success = await service.deleteTable(
                        widget.existingTable!.id,
                      );

                      if (mounted) {
                        Navigator.of(context).pop();
                        if (success) {
                          // Refresh tables list and clear form
                          ref.refresh(tablesProvider);
                          ref.read(editTableFormProvider.notifier).reset();

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Table deleted successfully'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          context.go('/ManageTables');
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Failed to delete table'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    style:
                        ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ));
  }
}
