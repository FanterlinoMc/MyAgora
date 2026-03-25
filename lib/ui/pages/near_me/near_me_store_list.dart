import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../helpers/media_url_resolver.dart';
import '../../../l10n/app_localizations.dart';
import '../../../Models/store.dart';

class NearMeStoreList extends StatelessWidget {
  // Accept dynamic store items (QueryDocumentSnapshot or Map)
  final List<dynamic> stores;
  final String? selectedStoreId;
  final ValueChanged<dynamic> onTapStore;
  final ValueChanged<dynamic> onViewProfile;

  const NearMeStoreList({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.onTapStore,
    required this.onViewProfile,
  });

  dynamic _field(dynamic doc, String key) {
    try {
      if (doc is StoreModel) {
        switch (key) {
          case 'id':
            return doc.id;
          case 'photoUrl':
          case 'photo_url':
            return doc.photoUrl;
          case 'businessName':
          case 'business_name':
            return doc.businessName;
          case 'address':
          case 'businesaddress':
            return doc.address;
          case 'categories':
          case 'category':
            return doc.categories;
          case 'latitude':
            return doc.latitude;
          case 'longitude':
            return doc.longitude;
          case 'rating':
            return doc.rating;
        }
      }
      if (doc is QueryDocumentSnapshot || doc is DocumentSnapshot) {
        return (doc as dynamic)[key];
      }
      if (doc is Map<String, dynamic>) return doc[key];
      if (doc is Map) return doc[key];
    } catch (_) {}
    return null;
  }

  String _id(dynamic doc) {
    try {
      if (doc is StoreModel) return doc.id;
      if (doc is QueryDocumentSnapshot || doc is DocumentSnapshot) {
        return (doc as dynamic).id?.toString() ?? '';
      }
      if (doc is Map) return (doc['id']?.toString() ?? '');
    } catch (_) {}
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: stores.length,
      itemBuilder: (context, index) {
        final doc = stores[index];
        final docId = _id(doc);
        final isSelected = selectedStoreId == docId;
        final photo = resolveMediaUrl(
          _field(doc, 'photoUrl') ?? _field(doc, 'photo_url') ?? '',
          bucketCandidates: storeImageBuckets,
        );
        final name = _field(doc, 'businessName') ?? '';
        final address =
            _field(doc, 'address') ?? _field(doc, 'businesaddress') ?? '';
        final category =
            _field(doc, 'categories') ?? _field(doc, 'category') ?? '';

        return Card(
          elevation: isSelected ? 2 : 0,
          child: ListTile(
            onTap: () => onTapStore(doc),
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
              child: CachedNetworkImage(
                imageUrl: photo.toString(),
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                imageBuilder: (context, imageProvider) => Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: DecorationImage(
                        image: imageProvider, fit: BoxFit.cover),
                  ),
                ),
                placeholder: (context, url) =>
                    const CircularProgressIndicator(strokeWidth: 2),
                errorWidget: (context, url, error) =>
                    const Icon(Icons.error_outline, size: 20),
              ),
            ),
            title: Text(name.toString()),
            subtitle: Text(
              [category.toString(), address.toString()]
                  .where((value) => value.trim().isNotEmpty)
                  .join(' • '),
            ),
            trailing: Wrap(
              spacing: 4,
              children: [
                IconButton(
                  tooltip: l.storeProfile,
                  icon: const Icon(Icons.store),
                  onPressed: () => onViewProfile(doc),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
