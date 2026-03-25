import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/helpers/snackbar_helper.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:myagoraz/ui/Notification/commerce_ui.dart';

import '../../../Widgets/card.dart';
import '../../../Widgets/spacing.dart';
import '../../../Widgets/text_styles.dart';

class CartProductWidget extends ConsumerWidget {
  const CartProductWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartItems = ref.watch(cartCheckoutProvider);

    if (cartItems.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.shopping_bag_outlined,
        title: 'Checkout is empty',
        message: 'Add something to your cart to continue with checkout.',
      );
    }

    return AnimatedSwitcher(
      duration: AppDuration.slow,
      child: ListView.separated(
        key: ValueKey<int>(cartItems.length),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: cartItems.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.base),
        itemBuilder: (context, index) {
          final item = cartItems[index];
          final price = double.tryParse(item['productPrice']?.toString() ??
                  item['price']?.toString() ??
                  '0') ??
              0.0;
          final quantity =
              int.tryParse(item['quantity']?.toString() ?? '1') ?? 1;
          final total = price * quantity;

          return CloudCard(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.base),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final vertical = constraints.maxWidth < 460;

                  final image = SizedBox(
                    width: vertical ? double.infinity : 108,
                    height: 140,
                    child: AdaptiveRemoteImage(
                      imageUrl: item['productPhotoUrl']?.toString() ??
                          item['photoUrl']?.toString() ??
                          '',
                      placeholderIcon: Icons.shopping_bag_outlined,
                      errorIcon: Icons.shopping_bag_outlined,
                    ),
                  );

                  final details = Padding(
                    padding: EdgeInsets.only(
                      left: vertical ? 0 : AppSpacing.base,
                      top: vertical ? AppSpacing.base : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    CommerceFallbacks.productName(
                                      item['productName']?.toString() ??
                                          item['name']?.toString(),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: headingSmall.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.tiny),
                                  Text(
                                    CommerceFallbacks.storeName(
                                      item['storeName']?.toString(),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: bodyMedium.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(0.66),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () {
                                if (item['cartDocId'] != null) {
                                  ref
                                      .read(cartCheckoutProvider.notifier)
                                      .removeCartItem(item['cartDocId']);
                                  SnackBarHelper.info(
                                    context,
                                    'Updated successfully',
                                  );
                                }
                              },
                              icon: const Icon(Icons.delete_outline_rounded),
                              tooltip: 'Remove from checkout',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Wrap(
                          spacing: AppSpacing.small,
                          runSpacing: AppSpacing.small,
                          children: [
                            _MetaChip(
                              icon: Icons.layers_outlined,
                              label: 'Qty $quantity',
                            ),
                            _MetaChip(
                              icon: Icons.payments_outlined,
                              label: '${price.toStringAsFixed(2)} EGP each',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.base),
                        Text(
                          '${total.toStringAsFixed(2)} EGP',
                          style: headingMedium.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  );

                  return vertical
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [image, details],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            image,
                            Expanded(child: details),
                          ],
                        );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: AppSpacing.tiny,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme
.onSurface),
          const SizedBox(width: AppSpacing.micro),
          Text(
            label,
            style: bodySmall.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.76),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
