import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/deep_links/application/providers/deep_link_service.dart';
import '../../../../l10n/app_localizations.dart';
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
    final l = AppLocalizations.of(context)!;

    return PopupMenuButton<ShareOption>(
      onSelected: (opt) => _handle(opt, context, ref, deep),
      itemBuilder: (c) => [
        PopupMenuItem(value: ShareOption.copyLink, child: Text(l.copyLink)),
        PopupMenuItem(
          value: ShareOption.shareNative,
          child: Text(l.shareVia),
        ),
        PopupMenuItem(value: ShareOption.qrCode, child: Text(l.showQrCode)),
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
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context)!.linkCopied)),
          );
        }
        break;
      case ShareOption.shareNative:
        await ref
            .read(qrCodeServiceProvider)
            .shareQr(url, subject: AppLocalizations.of(context)!.checkThisProduct);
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
