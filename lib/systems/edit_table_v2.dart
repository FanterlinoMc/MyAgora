import 'dart:io' show File;
import 'dart:ui' as ui;

import 'package:clowdstores/Data/fire_store_streams.dart';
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
import 'package:uuid/uuid.dart';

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

  String _status = 'available';
  bool _isLoading = false;
  bool _showQRCode = false;
  String? _generatedTableId;
  String? _qrCodeUrl;
  Uint8List? _qrCodeBytes;
  final GlobalKey _qrCodeKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.existingTable != null) {
      _populateForm(widget.existingTable!);
    }
  }

  void _populateForm(CoffeeShopTable table) {
    _tableNumberController.text = table.tableNumber;
    _capacityController.text = table.capacity?.toString() ?? '';
    _locationController.text = table.location ?? '';
    _notesController.text = table.notes ?? '';
    _status = table.status;
    _generatedTableId = table.id;
    _qrCodeUrl = table.qrCodeUrl;
    // Show QR code if it exists
    if (_qrCodeUrl != null && _qrCodeUrl!.isNotEmpty) {
      _showQRCode = true;
    }
  }

  @override
  void dispose() {
    _tableNumberController.dispose();
    _capacityController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveTable() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final service = ref.read(tableServiceProvider);
      final isEditing = widget.existingTable != null;

      // Use existing table ID when editing, generate new one when creating
      final tableId = isEditing
          ? widget.existingTable!.id
          : (_generatedTableId ?? const Uuid().v4());

      // Generate QR code link only for new tables
      final qrLink = isEditing
          ? widget.existingTable!.qrCodeUrl // Keep existing QR code for edits
          : await service.generateTableLink(tableId: tableId);

      if (isEditing) {
        // Update existing table
        final success = await service.updateTable(
          tableId: tableId,
          tableNumber: _tableNumberController.text.trim(),
          capacity: int.tryParse(_capacityController.text.trim()),
          status: _status,
          location: _locationController.text.trim().isNotEmpty
              ? _locationController.text.trim()
              : null,
          notes: _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : null,
          qrCodeUrl: qrLink,
        );

        if (mounted) {
          if (success) {
            setState(() {
              _qrCodeUrl = qrLink;
              _showQRCode = true;
            });
            _showSuccess('Table updated successfully!');
            // Don't pop immediately, let user see the QR code
          } else {
            _showError('Failed to update table');
          }
        }
      } else {
        // Create new table
        final newTableId = await service.createTable(
          tableNumber: _tableNumberController.text.trim(),
          capacity: int.tryParse(_capacityController.text.trim()),
          location: _locationController.text.trim().isNotEmpty
              ? _locationController.text.trim()
              : null,
          notes: _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : null,
          qrCodeUrl: qrLink,
        );

        setState(() {
          _generatedTableId = newTableId;
          _qrCodeUrl = qrLink;
          _showQRCode = true;
        });

        if (mounted) {
          _showSuccess('Table created successfully!');
        }
      }
    } catch (e) {
      _showError('Error: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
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
    if (_qrCodeUrl == null) return;

    try {
      setState(() {
        _isLoading = true;
      });

      // Capture the QR code widget as an image
      final RenderRepaintBoundary boundary = _qrCodeKey.currentContext!
          .findRenderObject() as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      final Uint8List pngBytes = byteData!.buffer.asUint8List();

      final String fileName =
          'table_${_tableNumberController.text}_qr_code_${DateTime.now().millisecondsSinceEpoch}.png';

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
        setState(() {
          _isLoading = false;
        });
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
    if (_qrCodeUrl == null) return;

    try {
      setState(() {
        _isLoading = true;
      });

      if (kIsWeb) {
        // Web platform: Share URL only (Web Share API)
        await Share.share(
          'QR Code for Table ${_tableNumberController.text}\n\nScan to view menu: $_qrCodeUrl',
          subject: 'Table ${_tableNumberController.text} QR Code',
        );
        await Clipboard.setData(ClipboardData(text: _qrCodeUrl.toString()));

        //  await Share.share(link, subject: title.isNotEmpty ? title : null);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Link copied to clipboard')),
          );
          //_showSuccess('QR code shared successfully');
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
          name: 'table_${_tableNumberController.text}_qr_code.png',
        );
        await Share.shareXFiles(
          [xFile],
          text:
              'QR Code for Table ${_tableNumberController.text}\n\nScan to view menu: $_qrCodeUrl',
          subject: 'Table ${_tableNumberController.text} QR Code',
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
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existingTable != null;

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
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_showQRCode && _qrCodeUrl != null)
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
                              'Table ${_tableNumberController.text}',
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
                              setState(() {
                                _showQRCode = false;
                              });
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
                                data: _qrCodeUrl!,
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
                          //    color: Theme.of(context).colorScheme.surfaceVariant,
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
                              _qrCodeUrl!,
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
                              onPressed: _isLoading ? null : _downloadQRCode,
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
                              onPressed: _isLoading ? null : _shareQRCode,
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
                          final tableId =
                              widget.existingTable?.id ?? _generatedTableId;
                          if (tableId != null && uid != null) {
                            return SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: () {
                                  context.pushNamed(
                                    'cloudehub_menu',
                                    extra: {
                                      'tableId': tableId,
                                      'storeId': uid!,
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
            ),
            const SizedBox(height: 16),

            // Status
            DropdownButtonFormField<String>(
              value: _status,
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
                  setState(() {
                    _status = value;
                  });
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
            ),
            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _saveTable,
                icon: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(isEditing ? Icons.save : Icons.add),
                label: Text(
                  _isLoading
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
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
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
                context.go('/ManageTables');
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Table deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  Navigator.of(context).pop(true);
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
