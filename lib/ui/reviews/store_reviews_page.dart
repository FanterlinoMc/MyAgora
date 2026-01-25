import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/adaptive_appbar.dart';
import 'reviews_list.dart';
import 'write_review_sheet.dart';

class StoreReviewsPage extends ConsumerWidget {
  final String storeId;
  const StoreReviewsPage({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AdaptiveAppBar(
        title: const Text('Reviews'),
        centerTitle: true,
      ),
      body: ReviewsListPage(storeId: storeId),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => WriteReviewSheet(storeId: storeId));
        },
        icon: const Icon(Icons.rate_review),
        label: const Text('Write Review'),
      ),
    );
  }
}
