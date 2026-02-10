// import 'package:Myagoraz/core/deep_links/application/deep_link_parser.dart';
// import 'package:Myagoraz/core/deep_links/application/providers/link_router_provider.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:mobile_scanner/mobile_scanner.dart';

// class QRCodeScannerScreen extends ConsumerStatefulWidget {
//   const QRCodeScannerScreen({super.key});

//   @override
//   ConsumerState<QRCodeScannerScreen> createState() =>
//       _QRCodeScannerScreenState();
// }

// class _QRCodeScannerScreenState extends ConsumerState<QRCodeScannerScreen> {
//   final MobileScannerController controller = MobileScannerController();

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(title: const Text('Scan QR Code')),
//       body: MobileScanner(
//         controller: controller,
//         onDetect: (capture) {
//           try {
//             // `capture` can be BarcodeCapture (with .barcodes) or a single
//             // Barcode depending on mobile_scanner version. Handle both.
//             List<dynamic> barcodes = [];
//             try {
//               // BarcodeCapture case
//               final dynamic c = capture;
//               if (c.barcodes != null) {
//                 barcodes = List<dynamic>.from(c.barcodes);
//               }
//             } catch (_) {
//               // single Barcode case
//               barcodes = [capture];
//             }

//             if (barcodes.isEmpty) return;
//             final code = barcodes.first;
//             final raw = (code?.rawValue?.toString()) ?? '';
//             if (raw.isEmpty) return;
//             final uri = Uri.tryParse(raw);
//             if (uri == null) return;

//             final parsed = DeepLinkParser.parse(uri);
//             ref.read(linkRouterProvider.notifier).navigateToDeepLink(parsed);
//             Navigator.of(context).pop();
//           } catch (e) {
//             // Handle any unexpected errors during QR scanning
//             ScaffoldMessenger.of(context).showSnackBar(
//               SnackBar(content: Text('Error processing QR code: $e')),
//             );
//           }
//         },
//       ),
//     );
//   }
// }
