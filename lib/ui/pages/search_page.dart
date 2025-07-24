import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/card.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Data/fire_store_streams.dart';
import '../../Widgets/shimmer_loading.dart';
import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../store/products/product_suggestion.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  Stream<QuerySnapshot>? _productStream;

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
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // Collapsible AppBar with Hero Banner and Search Bar
          SliverAppBar(
            centerTitle: true,
            // backgroundColor: Colors.red,
            expandedHeight: 50,
            floating: true,
            snap: true,
            pinned: false,
            elevation: 0,
            flexibleSpace: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Center(
                child: Material(
                  elevation: 2,
                  borderRadius: BorderRadius.circular(16),
                  child: _buildSearchField(),
                ),
              ),
            ),
            // flexibleSpace: FlexibleSpaceBar(
            // background: Padding(
            // padding:
            // const EdgeInsets.symmetric(horizontal: 30, vertical: 0),
            // child: ClipRRect(
            // borderRadius: BorderRadius.circular(24),
            // child: Stack(
            // children: [
            // Container(
            // height: 120,
            // decoration: const BoxDecoration(
            // gradient: LinearGradient(
            // colors: [lightGreenBackground, Colors.white],
            // begin: Alignment.topLeft,
            // end: Alignment.bottomRight,
            // ),
            // ),
            // ),
            // Positioned.fill(
            // child: Align(
            // alignment: Alignment.center,
            // child: Padding(
            // padding: const EdgeInsets.symmetric(horizontal: 32),
            // child: Column(
            // mainAxisAlignment: MainAxisAlignment.start,
            // crossAxisAlignment: CrossAxisAlignment.center,
            // children: [
            // Text(
            // textAlign: TextAlign.center,
            // 'كل مشاويرك في مكان واحد من غير تعب البحث',
            // style:
            // theme.textTheme.headlineSmall?.copyWith(
            // color: Colors.black,
            // fontWeight: FontWeight.bold,
            // ),
            // ),
            // const SizedBox(height: 8),
            // Text(
            // textAlign: TextAlign.center,
            // 'وفر وقتك وفلوسك - قارن الأسعار في دقائق',
            // style: theme.textTheme.titleMedium?.copyWith(
            // color: Colors.black,
            // ),
            // ),
            // ],
            // ),
            // ),
            // ),
            // ),
            // ],
            // ),
            // ),
            // ),
            // ),
            //  bottom:
          ),
          // If searching, show search results only
          if (_productStream != null)
            SliverFillRemaining(
              child: _buildBody(),
            )
          else ...[
            // Featured Products Section
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Text(
                  'Featured Products',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 400,
                child: ProductSuggestion(
                  girdCount: 1,
                  scrollDirection: Axis.horizontal,
                ),
              ),
            ),
            // Featured Stores Section
            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Text(
                  'Featured Stores',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 190,
                child: StoreSuggestionRow(),
              ),
            ),
            // More Product Suggestions

            SliverToBoxAdapter(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                child: Text(
                  'You Might Also Like',
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 400,
                child: ProductSuggestion(
                  girdCount: 1,
                  scrollDirection: Axis.horizontal,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    final localizations = AppLocalizations("en"); //
    return TextField(
      controller: _searchController,
      cursorColor: appBarColor,
      style: bodyMedium,
      decoration: InputDecoration(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        hintText: localizations.searcProducthHint,
        hintStyle: bodyMedium.copyWith(color: priceCardColor),
        prefixIcon: const Icon(Icons.search_outlined, color: appBarColor),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: appBarColor),
                onPressed: _clearSearch,
              )
            : null,
        // filled: true,
        // fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightGreenBackground),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightGreenBackground),
        ),
      ),
      onChanged: _onSearchChanged,
    );
  }

  Widget _buildBody() {
    if (_productStream == null) {
      final localizations = AppLocalizations("en");
      final size = MediaQuery.of(context).size;
      return Column(
        children: [
          Text(
            localizations.favouredProducts,
            style: headingMedium,
          ),
          const ProductSuggestion(
            girdCount: 1,
            scrollDirection: Axis.horizontal,
          ),
          Text(
            localizations.favouredStores,
            style: headingMedium,
          ),
          const SizedBox(height: 8),
          const SizedBox(
            height: 220,
            child: StoreSuggestionRow(),
          ),
          const SizedBox(height: 8),
          const Center(
            child: ProductSuggestion(
              girdCount: 1,
              scrollDirection: Axis.horizontal,
            ),
          ),
        ],
      );
    }

    return Consumer(
      builder: (context, ref, _) {
        final localizations = AppLocalizations("en"); //

        return StreamBuilder<QuerySnapshot>(
          stream: _productStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _buildErrorState(localizations.errorOccurred);
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState();
            }

            return _buildSearchResults(context, snapshot, ref);
          },
        );
      },
    );
  }

  Widget _buildSearchResults(BuildContext context,
      AsyncSnapshot<QuerySnapshot> snapshot, WidgetRef ref) {
    if (!snapshot.hasData) {
      return const Center(child: CircularProgressIndicator());
    }
    final size = MediaQuery.of(context).size;
    double asPectratio;
    int cardCount;
    if (size.width > 1200) {
      asPectratio = 0.85;
      cardCount = 6;
    } else if (size.width > 900) {
      asPectratio = 0.6;
      cardCount = 4;
    } else if (size.width > 600) {
      asPectratio = 0.7;
      cardCount = 3;
    } else {
      asPectratio = 0.7;
      cardCount = 2;
    }

    if (snapshot.data!.docs.isEmpty) {
      final localizations = AppLocalizations("en"); //

      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              localizations.noProductFound,
              style: headingMedium.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent:
                  MediaQuery.of(context).size.width < 400 ? 220 : 227.0,
              mainAxisSpacing:
                  MediaQuery.of(context).size.width < 400 ? 4 : 10.0,
              crossAxisSpacing:
                  MediaQuery.of(context).size.width < 400 ? 4 : 10.0,
              childAspectRatio:
                  MediaQuery.of(context).size.width < 400 ? 0.58 : 0.74,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) =>
                  _buildGridItem(context, snapshot.data!.docs[index], ref),
              childCount: snapshot.data!.docs.length,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGridItem(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final localizations = AppLocalizations("en"); //

    final data = doc.data() as Map<String, dynamic>;

    return CloudCard(
      child: InkWell(
        onTap: () {
          final router = ref.read(cacheState);
          router.chanageCollectionName(data["storeId"]);
          router.chanageDocId(data["productId"]);
          router.routeSates();
          context.push('/DetaliPage');
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Hero(
              tag: data["photoUrl"],
              child: ExtendedImage.network(
                data["photoUrl"],
                fit: BoxFit.cover,
                height: 200,
                width: 160,
                cache: true,
              ),
              // Container(
              // decoration: BoxDecoration(
              // borderRadius:
              // const BorderRadius.vertical(top: Radius.circular(12)),
              // image: DecorationImage(
              // image: ExtendedNetworkImageProvider(
              // data["photoUrl"],
              // cache: true,
              // ),
              // fit: BoxFit.cover,
              // ),
              //),
            ),
            //  ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(15.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data["name"],
                      style: cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.store_outlined,
                          size: 14,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            data["storeName"] ?? localizations.noStores,
                            style: bodySmall.copyWith(color: Colors.blue),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      "${data["price"]} EGP",
                      style: bodyLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        color: appBarColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // void _navigateToDetail(
  // BuildContext context, Map<String, dynamic> data, WidgetRef ref) {
  // final router = ref.read(cacheState);
  // router.chanageCollectionName(data["storeId"]);
  // router.chanageDocId(data["productId"]);
  // router.routeSates();
  // context.push('/DetaliPage');
  // }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: headingMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final localizations = AppLocalizations("en"); //

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            localizations.noProductFound,
            style: headingMedium.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search',
            style: bodyMedium.copyWith(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}

class StoreSuggestionRow extends ConsumerWidget {
  const StoreSuggestionRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations("en"); //

    final storesAsync = ref.watch(getStores);
    return storesAsync.when(
      data: (snapshot) {
        if (snapshot.docs.isEmpty) {
          return Center(child: Text(localizations.noStoresFound));
        }
        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: snapshot.docs.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final store = snapshot.docs[index].data();
            return StoreCardMini(store: store, ref: ref);
          },
        );
      },
      loading: () => const ShimmerProductGrid(
        scrollDirection: Axis.vertical,
        width: 120,
        height: 150,
      ),
      error: (_, __) => Center(child: Text(localizations.errorOccurred)),
    );
  }
}

class StoreCardMini extends StatelessWidget {
  final Map<String, dynamic> store;
  final WidgetRef ref;
  const StoreCardMini({super.key, required this.store, required this.ref});

  @override
  Widget build(BuildContext context) {
    return CloudCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          final router = ref.read(cacheState.notifier);
          router.chanageRandomString(store["userId"]);
          router.routeSates();
          context.push('/ProfileView');
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: ExtendedImage.network(
                store["photoUrl"] ?? '',
                height: MediaQuery.of(context).size.width < 400 ? 150 : 150,
                width: MediaQuery.of(context).size.width < 400 ? 120 : 140,
                fit: BoxFit.cover,
                cache: true,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              store["businessName"] ?? '',
              style: bodyMedium,
              // maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
