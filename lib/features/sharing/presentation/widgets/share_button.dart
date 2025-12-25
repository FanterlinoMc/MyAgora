import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import '../../../../core/deep_links/application/providers/deep_link_service.dart';
import '../../application/qr_code_service.dart';

enum ShareOption { copyLink, shareNative, qrCode }

class ShareButton extends ConsumerWidget {
  final String productId;
  final String storeId;

  const ShareButton(
      {super.key, required this.productId, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deep = ref.read(deepLinkServiceProvider.notifier);

    return PopupMenuButton<ShareOption>(
      onSelected: (opt) => _handle(opt, context, ref, deep),
      itemBuilder: (c) => const [
        PopupMenuItem(value: ShareOption.copyLink, child: Text('Copy Link')),
        PopupMenuItem(
            value: ShareOption.shareNative, child: Text('Share via...')),
        PopupMenuItem(value: ShareOption.qrCode, child: Text('Show QR Code')),
      ],
      icon: const Icon(Icons.share),
    );
  }

  Future<void> _handle(ShareOption option, BuildContext context, WidgetRef ref,
      DeepLinkService service) async {
    final url = await service.generateProductLink(
        productId: productId, storeId: storeId);
    switch (option) {
      case ShareOption.copyLink:
        await Clipboard.setData(ClipboardData(text: url));
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Link copied')));
        break;
      case ShareOption.shareNative:
        await ref
            .read(qrCodeServiceProvider)
            .shareQr(url, subject: 'Check this product');
        break;
      case ShareOption.qrCode:
        _showQrDialog(context, ref, url);
        break;
    }
  }

  void _showQrDialog(BuildContext context, WidgetRef ref, String url) async {
    final bytes = await ref
        .read(qrCodeServiceProvider)
        .generateQrPngBytes(url, size: 600);
    showDialog(
      context: context,
      builder: (c) =>
          Dialog(child: Image.memory(bytes, width: 300, height: 300)),
    );
  }
}
