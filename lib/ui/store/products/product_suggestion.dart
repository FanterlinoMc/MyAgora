import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/productdropdown.dart';
import '../../../Widgets/sizeBox.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

class ProductSuggestion extends StatelessWidget {
  const ProductSuggestion({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final products = ref.watch(getRandomProduct);
        return products.when(
          data: (snapshot) => _ProductList(snapshot: snapshot),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(child: Text("No data")),
        );
      },
    );
  }
}

class _ProductList extends StatelessWidget {
  final QuerySnapshot snapshot;

  const _ProductList({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    if (snapshot.docs.isEmpty) {
      return _buildEmptyState(size);
    }

    return AnimationLimiter(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildHeader(size),
          _buildProductsList(size),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Size size) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: SizedBox(
            width: size.width,
            height: 50,
            child: const ProductSuggestonPro(),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(Size size) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: SizedBox(
        width: size.width,
        height: 55,
        child: const ProductSuggestonPro(),
      ),
    );
  }

  Widget _buildProductsList(Size size) {
    return Flexible(
      child: SizedBox(
        width: size.width,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: snapshot.docs.length,
          itemBuilder: (context, index) =>
              _ProductCard(document: snapshot.docs[index], index: index),
        ),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final DocumentSnapshot document;
  final int index;

  const _ProductCard({
    required this.document,
    required this.index,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: () => _handleProductTap(context, ref),
      child: AnimationConfiguration.staggeredList(
        position: index,
        child: ScaleAnimation(
          delay: const Duration(milliseconds: 200),
          child: FadeInAnimation(
            delay: const Duration(milliseconds: 100),
            child: _buildCard(),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    return ListBox(
      child: Card(
        elevation: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildProductImage(),
            _buildProductInfo(),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage() {
    return ImageSizeBox(
      child: ExtendedImage.network(
        document["photoUrl"] ?? "No Info",
        shape: BoxShape.rectangle,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.circular(10),
        cache: true,
      ),
    );
  }

  Widget _buildProductInfo() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Wrap(
        clipBehavior: Clip.antiAlias,
        direction: Axis.vertical,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            document["name"],
            maxLines: 1,
            style: textStyle,
          ),
          Text(
            '${document["price"]}EGP',
            style: textStyle,
          ),
        ],
      ),
    );
  }

  void _handleProductTap(BuildContext context, WidgetRef ref) {
    final router = ref.read(cacheState);
    router.chanageCollectionName(document["storeId"]);
    router.chanageDocId(document["productId"]);
    router.routeSates();
    context.push('/DetaliPage');
  }
}
