import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/card.dart';
import '../../../../Widgets/text_styles.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';

class StoreCarousel extends ConsumerWidget {
  const StoreCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storesAsync = ref.watch(getStores);

    return storesAsync.when(
      data: (snapshot) {
        if (snapshot.docs.isEmpty) {
          return Center(
              child: Text(ref.l((localizations) =>
                  localizations.noStoresFound ?? 'No stores found')));
        }

        return ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: snapshot.docs.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final store = snapshot.docs[index].data();
            return StoreCard(store: store, ref: ref);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
          child: Text(
        ref.l(
            (localizations) => localizations.errorOccurred ?? 'Error occurred'),
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      )),
    );
  }
}

class StoreCard extends ConsumerWidget {
  final Map<String, dynamic> store;
  final WidgetRef ref;

  const StoreCard({
    super.key,
    required this.store,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CloudCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          final router = ref.read(cacheState.notifier);
          router.chanageRandomString(store['userId']);
          router.routeSates();
          if (context.mounted) {
            context.push('/ProfileView');
          }
        },
        child: Container(
          width: 160,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Store Logo
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ExtendedImage.network(
                  store['photoUrl'] ?? '',
                  height: 80,
                  width: 80,
                  fit: BoxFit.cover,
                  cache: true,
                ),
              ),
              const SizedBox(height: 12),

              // Store Name
              Text(
                store['businessName'] ?? '',
                style: cardTitle.copyWith(fontSize: 14),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),

              // Store Tagline
              Text(
                store['description'] ??
                    ref.l((localizations) =>
                        localizations.noDescription ??
                        'Quality products at great prices'),
                style: bodySmall.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                  fontSize: 11,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),

              // Visit Store Button
              ElevatedButton(
                onPressed: () {
                  final router = ref.read(cacheState.notifier);
                  router.chanageRandomString(store['userId']);
                  router.routeSates();
                  if (context.mounted) {
                    context.push('/ProfileView');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: const Size(0, 28),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(
                  'Visit Store',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
