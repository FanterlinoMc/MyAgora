import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Widgets/adaptive_appbar.dart';
import 'package:myagoraz/helpers/media_uploader.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/repository_providers.dart';
import '../button.dart';
import '../text_filed.dart';
import '../text_styles.dart';

class EditProductFields extends ConsumerStatefulWidget {
  const EditProductFields({super.key});

  @override
  ConsumerState<EditProductFields> createState() => _EditProductFieldsState();
}

class _EditProductFieldsState extends ConsumerState<EditProductFields>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  ProductModel? _editingProduct;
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
    if (_editingProduct != null) {
      return _ProductEditor(
        product: _editingProduct!,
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
                              onEdit: (product) =>
                                  setState(() => _editingProduct = product),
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
  final Function(ProductModel) onEdit;

  const _CategoryProductGrid({
    required this.category,
    required this.searchQuery,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productRow);

    return productsAsync.when(
      data: (List<ProductModel> products) {
        var filtered = products.where((product) {
          final matchesCategory =
              category == 'All' || product.productType == category;
          final content = product.name.toLowerCase();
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
            final product = filtered[index];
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
                product: product,
                onEdit: () => onEdit(product),
                onDelete: () => _handleDelete(context, ref, product),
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
      BuildContext context, WidgetRef ref, ProductModel product) async {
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
        final productRepo = ref.read(productRepositoryProvider);
        await productRepo.deleteProduct(product.id);
        if (context.mounted) {
          SnackBarHelper.success(context, 'Product deleted');
        }
      } catch (e) {
        if (context.mounted) {
          SnackBarHelper.error(context, 'Error: $e');
        }
      }
    }
  }
}

class PremiumProductCard extends ConsumerStatefulWidget {
  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PremiumProductCard({
    super.key,
    required this.product,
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
      label: 'Product: ${widget.product.name}',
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
                        tag: 'product_image_${widget.product.id}',
                        child: Image.network(
                          widget.product.photoUrl ?? '',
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
                      if (widget.product.hasOffer == true)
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
                                    widget.product.offerText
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
                          widget.product.name,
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
                              '${widget.product.price}',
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
                                'Qty: ${widget.product.quantity}',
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
  final ProductModel product;
  final VoidCallback onBack;

  const _ProductEditor({required this.product, required this.onBack});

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
  String? _cachedFileName;
  bool _isVideo = false;
  double _uploadProgress = 0.0;
  bool _isSaving = false;
  bool _hasOffer = false;
  String? _selectedCategory;
  String _selectedProductType = 'DELIVERY';

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name.text = p.name;
    _description.text = p.description;
    _price.text = p.price.toString();
    _quantity.text = p.quantity.toString();
    _hasOffer = p.hasOffer;
    _offerController.text = p.offerText ?? '';
    _selectedCategory = p.category;
    _selectedProductType = p.productType;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        automaticallyImplyLeading: false,
        title: Text(ref.l((l) => l.editProduct) ?? 'Edit Product'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => _handleSave(context, ref),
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
                product: widget.product.copyWith(
                  name: _name.text.isEmpty ? 'Product Name' : _name.text,
                  price: double.tryParse(_price.text) ?? 0,
                  quantity: int.tryParse(_quantity.text) ?? 0,
                  hasOffer: _hasOffer,
                  offerText: _offerController.text,
                ),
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

            _SectionHeader(
                title: 'CATEGORY & TYPE', icon: Icons.category_outlined),
            Consumer(builder: (context, ref, child) {
              final storeAsync =
                  ref.watch(selectedStoreStream(widget.product.storeId));
              return storeAsync.when(
                data: (store) {
                  final cats = [
                    if (store?.productType0.isNotEmpty ?? false)
                      store!.productType0,
                    if (store?.productType1.isNotEmpty ?? false)
                      store!.productType1,
                    if (store?.productType2.isNotEmpty ?? false)
                      store!.productType2,
                    if (store?.productType3.isNotEmpty ?? false)
                      store!.productType3,
                  ];

                  // Fallback if no specific categories are defined for the store
                  if (cats.isEmpty && _selectedCategory != null) {
                    cats.add(_selectedCategory!);
                  }
                  if (_selectedCategory != null &&
                      _selectedCategory!.isNotEmpty &&
                      !cats.contains(_selectedCategory)) {
                    cats.add(_selectedCategory!);
                  }

                  return Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: cats.contains(_selectedCategory)
                            ? _selectedCategory
                            : (cats.isNotEmpty ? cats.first : null),
                        decoration: InputDecoration(
                          labelText: 'Product Category',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceVariant.withOpacity(0.3),
                        ),
                        items: cats
                            .toSet()
                            .map((c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedCategory = v),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: _selectedProductType,
                        decoration: InputDecoration(
                          labelText: 'Fulfillment Type',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          filled: true,
                          fillColor:
                              theme.colorScheme.surfaceVariant.withOpacity(0.3),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'DELIVERY', child: Text('Delivery')),
                          DropdownMenuItem(
                              value: 'IN_STORE', child: Text('In-Store Only')),
                        ],
                        onChanged: (v) =>
                            setState(() => _selectedProductType = v!),
                      ),
                    ],
                  );
                },
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Error loading categories: $e'),
              );
            }),

            _SectionHeader(title: 'MEDIA', icon: Icons.image_outlined),
            const SizedBox(height: 8),
            MediaUploader(
              storageFolder: 'product-images',
              updateUpload: widget.product.photoUrl,
              onMediaSelected: (p, f, v) {
                setState(() {
                  _cachedMediaPath = p;
                  _cachedFileName = f;
                  _isVideo = v;
                });
              },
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
              progress: _isSaving ? _uploadProgress : null,
              onPressed: () => _handleSave(context, ref),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave(BuildContext context, WidgetRef ref) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      String? photoUrl = widget.product.photoUrl;

      // Upload new media if selected
      if (_cachedMediaPath != null && _cachedFileName != null) {
        try {
          photoUrl = await MediaUploaderHelper.uploadToSupabaseStorage(
            localPath: _cachedMediaPath!,
            fileName: _cachedFileName!,
            bucketName: 'product-images',
            onProgress: (progress) {
              if (mounted) {
                setState(() {
                  _uploadProgress = progress / 100;
                });
              }
            },
          );
        } catch (e) {
          AppLogger.error('Media upload failed in EditProduct: $e');
          if (context.mounted) {
            SnackBarHelper.error(context, 'Media upload failed: $e');
          }
          setState(() => _isSaving = false);
          return;
        }
      }

      // Update product using Supabase repository
      final productRepo = ref.read(productRepositoryProvider);
      final updatedProduct = widget.product.copyWith(
        name: _name.text,
        description: _description.text,
        price: double.tryParse(_price.text) ?? 0,
        quantity: int.tryParse(_quantity.text) ?? 0,
        hasOffer: _hasOffer,
        offerText: _offerController.text,
        category: _selectedCategory ?? widget.product.category,
        productType: _selectedProductType,
        photoUrl: photoUrl,
        updatedAt: DateTime.now(),
      );

      await productRepo.updateProduct(updatedProduct);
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
