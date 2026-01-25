import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';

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
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: stores.length,
      itemBuilder: (context, index) {
        final doc = stores[index];
        final docId = _id(doc);
        final isSelected = selectedStoreId == docId;
        final photo = _field(doc, 'photoUrl') ?? '';
        final name = _field(doc, 'businessName') ?? '';
        final address = _field(doc, 'businesaddress') ?? '';

        return Card(
          elevation: isSelected ? 2 : 0,
          child: ListTile(
            onTap: () => onTapStore(doc),
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
              child: ExtendedImage.network(
                photo.toString(),
                shape: BoxShape.circle,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                cache: true,
              ),
            ),
            title: Text(name.toString()),
            subtitle: Text(address.toString()),
            trailing: Wrap(
              spacing: 4,
              children: [
                IconButton(
                  tooltip: 'Store Profile',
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
