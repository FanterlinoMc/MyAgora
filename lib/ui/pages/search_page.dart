import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Data/fire_store_streams.dart';
import '../../Widgets/sizeBox.dart';
import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../store/products/product_suggestion.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  Stream<QuerySnapshot>? _productStream;
  final TextEditingController _searchController = TextEditingController();

  static const _debounceDelay = Duration(milliseconds: 500);
  Timer? _debounceTimer;

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _productStream = null;
    });
  }

  void _onSearchChanged(String input) {
    _debounceTimer?.cancel();
    if (input.isEmpty) {
      setState(() => _productStream = null);
      return;
    }

    _debounceTimer = Timer(_debounceDelay, () {
      setState(() => _productStream = CloudStreams.searchProduct(input));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildSearchAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildSearchAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      leadingWidth: MediaQuery.of(context).size.width,
      toolbarHeight: 50,
      leading: _buildSearchField(),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      cursorColor: appBarColor,
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
        hintText: 'Search Products...',
        hintStyle: const TextStyle(color: appBarColor),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: appBarColor),
        ),
        border: const OutlineInputBorder(
          borderSide: BorderSide(color: appBarColor),
        ),
        prefixIcon: const Icon(Icons.search_outlined, color: appBarColor),
        suffixIcon: IconButton(
          icon: const Icon(Icons.clear, color: appBarColor),
          onPressed: _clearSearch,
        ),
        filled: true,
      ),
      onChanged: _onSearchChanged,
    );
  }

  Widget _buildBody() {
    if (_productStream == null) {
      return ListView(
        children: const [
          ListBox(child: ProductSuggestion()),
        ],
      );
    }

    return Consumer(
      builder: (context, ref, _) {
        return StreamBuilder<QuerySnapshot>(
          stream: _productStream,
          builder: (context, snapshot) =>
              _buildSearchResults(context, snapshot, ref),
        );
      },
    );
  }

  Widget _buildSearchResults(BuildContext context,
      AsyncSnapshot<QuerySnapshot> snapshot, WidgetRef ref) {
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }

    if (snapshot.data!.docs.isEmpty) {
      return const Center(child: Text('No products found!'));
    }

    return CustomScrollView(
      slivers: [
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) =>
                _buildProductCard(context, snapshot.data!.docs[index], ref),
            childCount: snapshot.data!.docs.length,
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final data = doc.data() as Map<String, dynamic>;

    return Card(
      color: Colors.white,
      shape: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.white),
      ),
      shadowColor: appBarColor,
      child: ListTile(
        onTap: () => _navigateToDetail(context, data, ref),
        title: Text(data["name"]),
        leading: _buildProductImage(data["photoUrl"]),
        subtitle: _buildProductInfo(data),
      ),
    );
  }

  Widget _buildProductImage(String url) {
    return ExtendedImage.network(
      url,
      height: 100,
      width: 100,
      fit: BoxFit.contain,
      borderRadius: BorderRadius.circular(5),
      cache: true,
      loadStateChanged: (state) {
        if (state.extendedImageLoadState == LoadState.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        return null;
      },
    );
  }

  Widget _buildProductInfo(Map<String, dynamic> data) {
    return Row(
      children: [
        Column(
          children: [
            Text(data["price"].toString()),
            Text(data["storeName"] ?? "Category not found"),
          ],
        ),
      ],
    );
  }

  void _navigateToDetail(
      BuildContext context, Map<String, dynamic> data, WidgetRef ref) {
    final router = ref.read(cacheState);
    router.chanageCollectionName(data["storeId"]);
    router.chanageDocId(data["productId"]);
    router.routeSates();
    context.push('/DetaliPage');
  }
}
