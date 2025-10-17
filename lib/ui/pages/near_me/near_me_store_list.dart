import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';

class NearMeStoreList extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> stores;
  final String? selectedStoreId;
  final ValueChanged<QueryDocumentSnapshot<Map<String, dynamic>>> onTapStore;
  final ValueChanged<QueryDocumentSnapshot<Map<String, dynamic>>> onViewProfile;

  const NearMeStoreList({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.onTapStore,
    required this.onViewProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: stores.length,
      itemBuilder: (context, index) {
        final doc = stores[index];
        final isSelected = selectedStoreId == doc.id;
        return Card(
          elevation: isSelected ? 2 : 0,
          child: ListTile(
            onTap: () => onTapStore(doc),
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: ExtendedImage.network(
                doc['photoUrl'] ?? '',
                shape: BoxShape.circle,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                cache: true,
              ),
            ),
            title: Text(doc['businessName'] ?? ''),
            subtitle: Text(doc['businesaddress'] ?? ''),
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
