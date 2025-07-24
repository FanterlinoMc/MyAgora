import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/text-styles.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';

// ResponsiveCardGrid and ResponsiveCard widgets
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final double minCardWidth;
  final double cardSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.cards,
    this.minCardWidth = 220,
    this.cardSpacing = 16,
  });

  int _calculateColumnCount(double width) {
    if (width >= 1200) return 4;
    if (width >= 800) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final columns = _calculateColumnCount(size.width);
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.all(cardSpacing),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: constraints.maxWidth / columns,
                  mainAxisSpacing: cardSpacing,
                  crossAxisSpacing: cardSpacing,
                  childAspectRatio: 0.65,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => ResponsiveCard(
                    child: cards[index],
                  ),
                  childCount: cards.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ResponsiveCard extends StatefulWidget {
  final Widget child;
  const ResponsiveCard({super.key, required this.child});

  @override
  State<ResponsiveCard> createState() => _ResponsiveCardState();
}

class _ResponsiveCardState extends State<ResponsiveCard> {
  bool _hovering = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Matrix4 transformValue;
    if (_pressed) {
      transformValue = Matrix4.identity()..scale(0.98);
    } else if (_hovering) {
      transformValue = Matrix4.identity()..scale(1.02);
    } else {
      transformValue = Matrix4.identity();
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? Colors.black.withOpacity(_hovering ? 0.18 : 0.10)
                    : Colors.grey.withOpacity(_hovering ? 0.18 : 0.10),
                blurRadius: _hovering ? 18 : 8,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: _hovering
                  ? theme.colorScheme.primary.withOpacity(0.18)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          transform: transformValue,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              splashColor: theme.colorScheme.primary.withOpacity(0.08),
              highlightColor: Colors.transparent,
              onTap: () {}, // Provide your onTap logic here
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: IntrinsicHeight(
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final localizations = AppLocalizations('ar');
    final isSmall = MediaQuery.of(context).size.width <= 350;

    return Consumer(builder: (context, ref, child) {
      final getCartPro = ref.watch(getCart);
      return Scaffold(
        backgroundColor: Colors.white,
        extendBodyBehindAppBar: true,
        body: getCartPro.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Text(localizations.error, style: bodyLarge),
                );
              }

              return CustomScrollView(slivers: <Widget>[
                ClowdSliverAppBar(
                  title: Text(localizations.myCart, style: bodyLarge),
                ),
                ResponsiveCardGrid(
                  cards: List.generate(value.docs.length, (index) {
                    final doc = value.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (data['photoUrl'] != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              data['photoUrl'],
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: 120,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          data['name'] ?? 'No Name',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data['description'] ?? '',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Colors.grey[700]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data['price'] != null ? '${data['price']} EGP' : '',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                // Add your action here
                              },
                              child: const Text('Remove'),
                            ),
                          ],
                        ),
                      ],
                    );
                  }),
                ),
              ]);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, stack) {
              return Center(
                child: Text(localizations.errorOccurred),
              );
            }),
      );
    });
  }
}
