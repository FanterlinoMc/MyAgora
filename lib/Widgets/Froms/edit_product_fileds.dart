import 'dart:async';
import 'dart:ui';
import 'package:Myagoraz/Widgets/adaptive_appbar.dart';
import 'package:Myagoraz/helpers/media_uploader.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/text_normalizer.dart';
import '../button.dart';
import '../card.dart';
import '../product_drop.dart';
import '../text_filed.dart';
import '../text_styles.dart';
import '../../core/utils/store_type_resolver.dart';

class EditProductFields extends ConsumerStatefulWidget {
  const EditProductFields({super.key});

  @override
  ConsumerState<EditProductFields> createState() => _EditProductFieldsState();
}

class _EditProductFieldsState extends ConsumerState<EditProductFields>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  DocumentSnapshot<Map<String, dynamic>>? _editingProduct;
  List<String> _categories = ['All'];
  String _searchQuery = '';
  Timer? _debounce;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _tabController?.dispose();
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      setState(() => _searchQuery = query);
    });
  }

  void _updateTabs(List<String> cats) {
    final newCategories = ['All', ...cats];
    if (newCategories.length != _categories.length ||
        !newCategories.every((element) => _categories.contains(element))) {
      setState(() {
        _categories = newCategories;
        _tabController?.dispose();
        _tabController = TabController(length: _categories.length, vsync: this);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to category changes outside of the main build flow to avoid setState during build
    ref.listen<AsyncValue<QuerySnapshot<Map<String, dynamic>>>>(
      getStoreProductCategories,
      (previous, next) {
        if (next.hasValue) {
          final snap = next.value!;
          if (snap.docs.isNotEmpty) {
            final data = snap.docs.first.data();
            final cats = data.keys
                .where((k) => k.startsWith('productType') && k != 'productType')
                .map((k) => data[k]?.toString())
                .where((v) => v != null && v.isNotEmpty)
                .cast<String>()
                .toSet()
                .toList()
              ..sort();
            _updateTabs(cats);
          }
        }
      },
    );

    if (_editingProduct != null) {
      return _ProductEditor(
        productDoc: _editingProduct!,
        onBack: () => setState(() => _editingProduct = null),
      );
    }

    final categoriesAsync = ref.watch(getStoreProductCategories);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // Premium Header with Search
          SliverAppBar(
            automaticallyImplyLeading: false,
            expandedHeight: 160.0,
            floating: false,
            pinned: true,
            backgroundColor: Theme.of(context).colorScheme.surface,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary.withOpacity(0.05),
                      Theme.of(context).colorScheme.primary.withOpacity(0.01),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 2),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceVariant
                                    .withOpacity(0.5),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .outline
                                      .withOpacity(0.1),
                                ),
                              ),
                              child: TextField(
                                controller: _searchController,
                                onChanged: _onSearchChanged,
                                decoration: InputDecoration(
                                  hintText: ref.l((l) =>
                                      l.searchHint ?? 'Search products...'),
                                  prefixIcon: const Icon(Icons.search_rounded,
                                      size: 20),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear_rounded,
                                              size: 18),
                                          onPressed: () {
                                            _searchController.clear();
                                            _onSearchChanged('');
                                          },
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          _HeaderActionButton(
                            icon: Icons.add_rounded,
                            onPressed: () => context.push('/AddProduct'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              title: Text(
                ref.l((l) => l.editProduct ?? 'Product Manager'),
                style: headingSmall.copyWith(
                    fontWeight: FontWeight.w900, fontSize: 18),
              ),
              centerTitle: true,
              titlePadding: const EdgeInsets.only(bottom: 56),
            ),
          ),

          // Dynamic Tabs based on categories
          categoriesAsync.when(
            data: (snap) {
              if (snap.docs.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              // Initial load logic for tabs (subsequent updates handled by ref.listen)
              final data = snap.docs.first.data();
              final cats = data.keys
                  .where(
                      (k) => k.startsWith('productType') && k != 'productType')
                  .map((k) => data[k]?.toString())
                  .where((v) => v != null && v.isNotEmpty)
                  .cast<String>()
                  .toSet()
                  .toList()
                ..sort();

              // We use a post-frame callback for the initial setup to avoid build errors
              if (_tabController == null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _updateTabs(cats);
                });
              }

              return SliverPersistentHeader(
                pinned: true,
                delegate: _SliverTabDelegate(
                  child: Container(
                    color: Theme.of(context).colorScheme.surface,
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: _categories.length > 3,
                      labelColor: Theme.of(context).colorScheme.primary,
                      unselectedLabelColor:
                          Theme.of(context).colorScheme.onSurfaceVariant,
                      indicatorColor: Theme.of(context).colorScheme.primary,
                      indicatorWeight: 3,
                      indicatorSize: TabBarIndicatorSize.label,
                      tabs: _categories.map((c) => Tab(text: c)).toList(),
                    ),
                  ),
                ),
              );
            },
            loading: () =>
                const SliverToBoxAdapter(child: LinearProgressIndicator()),
            error: (_, __) =>
                const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // Main Content
          SliverFillRemaining(
            child: _tabController == null
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: _categories
                        .map((cat) => _CategoryProductGrid(
                              category: cat,
                              searchQuery: _searchQuery,
                              onEdit: (doc) =>
                                  setState(() => _editingProduct = doc),
                            ))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryProductGrid extends ConsumerWidget {
  final String category;
  final String searchQuery;
  final Function(DocumentSnapshot<Map<String, dynamic>>) onEdit;

  const _CategoryProductGrid({
    required this.category,
    required this.searchQuery,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productRow);

    return productsAsync.when(
      data: (products) {
        var filtered = products.where((doc) {
          final data = doc.data();
          final matchesCategory =
              category == 'All' || data['productType'] == category;
          final content = (data['name'] ?? '').toString().toLowerCase();
          final matchesSearch = searchQuery.isEmpty ||
              content.contains(searchQuery.toLowerCase());
          return matchesCategory && matchesSearch;
        }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              builder: (context, value, child) => Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, 20 * (1 - value)),
                  child: child,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceVariant
                          .withOpacity(0.3),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.inventory_2_outlined,
                        size: 64,
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.5)),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    ref.l((l) => l.noProductsFound ?? 'No products here'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Try changing your category or search query',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 220,
            mainAxisSpacing: 16,
            crossAxisSpacing: 16,
            childAspectRatio: 0.65,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final doc = filtered[index];
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration:
                  Duration(milliseconds: 400 + (index * 50).clamp(0, 400)),
              curve: Curves.easeOutQuint,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.scale(
                    scale: 0.9 + (0.1 * value),
                    child: Transform.translate(
                      offset: Offset(0, 40 * (1 - value)),
                      child: child,
                    ),
                  ),
                );
              },
              child: PremiumProductCard(
                data: doc.data(),
                onEdit: () => onEdit(doc),
                onDelete: () => _handleDelete(context, ref, doc),
              ),
            );
          },
        );
      },
      loading: () => GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.65,
        ),
        itemCount: 6,
        itemBuilder: (context, index) => const _SkeletonCard(),
      ),
      error: (e, __) => Center(child: Text('Error: $e')),
    );
  }

  Future<void> _handleDelete(
      BuildContext context, WidgetRef ref, DocumentSnapshot doc) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ref.l((l) => l.deleteProduct) ?? 'Delete Product'),
        content: Text(ref.l((l) => l.confirmDeleteProduct) ??
            'Are you sure you want to delete this product?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(ref.l((l) => l.cancel) ?? 'Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(ref.l((l) => l.delete ?? 'Delete')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await doc.reference.delete();
        SnackBarHelper.success(context, 'Product deleted');
      } catch (e) {
        SnackBarHelper.error(context, 'Error: $e');
      }
    }
  }
}

class PremiumProductCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> data;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PremiumProductCard({
    super.key,
    required this.data,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  ConsumerState<PremiumProductCard> createState() => _PremiumProductCardState();
}

class _PremiumProductCardState extends ConsumerState<PremiumProductCard> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Product: ${widget.data['name']}',
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOutCubic,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: _isHovering
                  ? Theme.of(context).colorScheme.primary.withOpacity(0.5)
                  : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(_isHovering ? 0.2 : 0.05),
                blurRadius: _isHovering ? 25 : 12,
                offset: Offset(0, _isHovering ? 10 : 5),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 4,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: 'product_image_${widget.data['productId']}',
                        child: Image.network(
                          widget.data['photoUrl'] ?? '',
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return Container(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceVariant
                                  .withOpacity(0.3),
                              child: const Center(
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2)),
                            );
                          },
                          errorBuilder: (_, __, ___) => Container(
                            color: Theme.of(context).colorScheme.surfaceVariant,
                            child: Icon(Icons.shopping_bag_outlined,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant),
                          ),
                        ),
                      ),
                      if (widget.data['hasOffer'] == true)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.85),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                    widget.data['offerText']
                                            ?.toString()
                                            .toUpperCase() ??
                                        'OFFER',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        letterSpacing: 0.5,
                                        fontWeight: FontWeight.w900)),
                              ),
                            ),
                          ),
                        ),
                      // Hover overlay with quick actions
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: _isHovering ? 1.0 : 0.0,
                        child: Container(
                          color: Colors.black.withOpacity(0.35),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _QuickActionBtn(
                                    icon: Icons.edit_rounded,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    onTap: widget.onEdit,
                                    tooltip: 'Edit Product'),
                                const SizedBox(width: 16),
                                _QuickActionBtn(
                                    icon: Icons.delete_outline_rounded,
                                    color: Theme.of(context).colorScheme.error,
                                    onTap: widget.onDelete,
                                    tooltip: 'Delete Product'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.data['name'] ?? 'Unnamed',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: -0.2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${widget.data['price'] ?? 0}',
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18),
                            ),
                            const SizedBox(width: 4),
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(ref.l((l) => l.egp) ?? 'EGP',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(0.7))),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceVariant
                                    .withOpacity(0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Qty: ${widget.data['quantity'] ?? 0}',
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant),
                              ),
                            ),
                            Icon(Icons.inventory_2_rounded,
                                size: 16,
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary
                                    .withOpacity(0.4)),
                          ],
                        ),
                      ],
                    ),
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

class _QuickActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String tooltip;

  const _QuickActionBtn(
      {required this.icon,
      required this.color,
      required this.onTap,
      required this.tooltip});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: color.withOpacity(0.5)),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _HeaderActionButton({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: Theme.of(context).colorScheme.onPrimary),
      ),
    );
  }
}

class _SliverTabDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  _SliverTabDelegate({required this.child});

  @override
  double get minExtent => 48;
  @override
  double get maxExtent => 48;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(_SliverTabDelegate oldDelegate) {
    return oldDelegate.child != child;
  }
}

// Product Editor Widget
class _ProductEditor extends ConsumerStatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> productDoc;
  final VoidCallback onBack;

  const _ProductEditor({required this.productDoc, required this.onBack});

  @override
  ConsumerState<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends ConsumerState<_ProductEditor> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  final _offerController = TextEditingController();
  String? _cachedMediaPath;
  bool _isSaving = false;
  bool _hasOffer = false;

  @override
  void initState() {
    super.initState();
    final data = widget.productDoc.data() ?? {};
    _name.text = data['name'] ?? '';
    _description.text = data['description'] ?? '';
    _price.text = (data['price'] ?? '').toString();
    _quantity.text = (data['quantity'] ?? '').toString();
    _hasOffer = data['hasOffer'] ?? false;
    _offerController.text = data['offerText'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final product = ref.watch(productPro);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        automaticallyImplyLeading: false,
        title: Text(ref.l((l) => l.editProduct) ?? 'Edit Product'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => _handleSave(context),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text('SAVE',
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.primary)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            // Live Preview Card
            _SectionHeader(
                title: 'LIVE PREVIEW', icon: Icons.visibility_outlined),
            const SizedBox(height: 12),
            SizedBox(
              height: 320,
              width: 220,
              child: PremiumProductCard(
                data: {
                  'name': _name.text.isEmpty ? 'Product Name' : _name.text,
                  'price': double.tryParse(_price.text) ?? 0,
                  'quantity': int.tryParse(_quantity.text) ?? 0,
                  'photoUrl': widget.productDoc.data()?['photoUrl'],
                  'hasOffer': _hasOffer,
                  'offerText': _offerController.text,
                  'productId': widget.productDoc.id,
                },
                onEdit: () {},
                onDelete: () {},
              ),
            ),
            const SizedBox(height: 32),

            _SectionHeader(
                title: 'PRODUCT INFO', icon: Icons.info_outline_rounded),
            MyTextfiled(
              labelText: ref.l((l) => l.productName) ?? 'Product Name',
              hintText: ref.l((l) => l.productName) ?? 'Name',
              controller: _name,
              onChanged: (v) => setState(() {}),
            ),
            MyTextfiled(
              labelText: ref.l((l) => l.productDescription) ?? 'Description',
              hintText: ref.l((l) => l.enterDescription) ?? 'Enter description',
              controller: _description,
              maxLines: 4,
              onChanged: (v) => setState(() {}),
            ),

            _SectionHeader(
                title: 'PRICING & STOCK', icon: Icons.inventory_2_outlined),
            Row(
              children: [
                Expanded(
                  child: MyTextfiled(
                    labelText: ref.l((l) => l.price) ?? 'Price',
                    hintText: '0.00',
                    controller: _price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (v) => setState(() {}),
                  ),
                ),
                Expanded(
                  child: MyTextfiled(
                    labelText: ref.l((l) => l.quantity) ?? 'Stock',
                    hintText: '0',
                    controller: _quantity,
                    keyboardType: TextInputType.number,
                    onChanged: (v) => setState(() {}),
                  ),
                ),
              ],
            ),

            _SectionHeader(title: 'MEDIA', icon: Icons.image_outlined),
            const SizedBox(height: 8),
            MediaUploader(
              storageFolder: 'products',
              updateUpload: widget.productDoc.data()?['photoUrl'],
              onMediaSelected: (p, f, v) =>
                  setState(() => _cachedMediaPath = p),
              onUploadSuccess: (url) {
                AppLogger.debug('Media uploaded: $url');
              },
            ),

            _SectionHeader(title: 'PROMOTIONS', icon: Icons.campaign_outlined),
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Special Offer',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle:
                        const Text('Highlight this product in search results'),
                    value: _hasOffer,
                    onChanged: (v) => setState(() => _hasOffer = v),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                  ),
                  if (_hasOffer)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: MyTextfiled(
                        labelText: 'Offer Details',
                        hintText: 'e.g. 20% OFF or Buy 1 Get 1',
                        controller: _offerController,
                        onChanged: (v) => setState(() {}),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 48),

            CloudButton(
              name: 'SAVE CHANGES',
              isPrimary: true,
              state: _isSaving
                  ? CloudButtonState.processing
                  : CloudButtonState.idle,
              onPressed: () => _handleSave(context),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave(BuildContext context) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await widget.productDoc.reference.update({
        'name': _name.text,
        'description': _description.text,
        'price': double.tryParse(_price.text) ?? 0,
        'quantity': int.tryParse(_quantity.text) ?? 0,
        'hasOffer': _hasOffer,
        'offerText': _offerController.text,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        SnackBarHelper.success(context, 'Changes saved successfully');
        widget.onBack();
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarHelper.error(context, 'Failed to save changes: $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Text(title,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: Theme.of(context).colorScheme.primary)),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: theme.colorScheme.surfaceVariant.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 4,
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 18,
                    width: 60,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 10,
                    width: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
