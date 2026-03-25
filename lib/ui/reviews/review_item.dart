import 'package:myagoraz/Models/review.dart';
import 'package:myagoraz/providers/review_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:myagoraz/providers/auth_provider.dart';
import 'package:myagoraz/providers/repository_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/app_logger.dart';
import '../../l10n/app_localizations.dart';

class ReviewItem extends ConsumerWidget {
  final Review review;
  final String storeId;
  final bool isStoreOwner;
  const ReviewItem(
      {required this.review,
      required this.storeId,
      this.isStoreOwner = false,
      super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);
    final created = DateFormat.yMMMd().add_jm().format(review.createdAt);
    final l = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStars(review.rating),
              const SizedBox(width: 8),
              if (review.isVerified)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(l.verifiedPurchase,
                      style: const TextStyle(fontSize: 12, color: Colors.green)),
                ),
              const Spacer(),
              Text(created,
                  style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          if (review.title != null) ...[
            const SizedBox(height: 6),
            Text(review.title!,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
          const SizedBox(height: 6),
          Text(review.text),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.thumb_up_alt_outlined),
                onPressed: userId == null
                    ? null
                    : () async {
                        await ref
                            .read(reviewActionProvider.notifier)
                            .likeReview(storeId, review.id, userId);
                      },
              ),
              const SizedBox(width: 8),
              // Edit button for author within 15 minutes
              if (userId != null &&
                  userId == review.userId &&
                  DateTime.now().difference(review.createdAt).inMinutes <= 15)
                TextButton(
                  child: Text(l.edit),
                  onPressed: () async {
                    final updated = await showDialog<Map<String, dynamic>>(
                      context: context,
                      builder: (c) {
                        final titleCtl =
                            TextEditingController(text: review.title ?? '');
                        final textCtl =
                            TextEditingController(text: review.text);
                        int rating = review.rating;
                        return AlertDialog(
                          title: Text(l.editReview),
                          content: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropdownButton<int>(
                                  value: rating,
                                  items: List.generate(5, (i) => i + 1)
                                      .map((v) => DropdownMenuItem(
                                          value: v, child: Text('$v')))
                                      .toList(),
                                  onChanged: (v) => rating = v ?? rating,
                                ),
                                TextField(
                                    controller: titleCtl,
                                    decoration: InputDecoration(
                                        labelText: l.reviewTitleOptional)),
                                TextField(
                                    controller: textCtl,
                                    decoration: InputDecoration(
                                        labelText: l.reviewTextLabel),
                                    minLines: 2,
                                    maxLines: 6),
                              ],
                            ),
                          ),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.of(c).pop(),
                                child: Text(l.cancel)),
                            TextButton(
                                onPressed: () {
                                  Navigator.of(c).pop({
                                    'rating': rating,
                                    'title': titleCtl.text,
                                    'text': textCtl.text
                                  });
                                },
                                child: Text(l.save)),
                          ],
                        );
                      },
                    );
                    if (updated != null) {
                      final updateMap = <String, dynamic>{
                        'rating': updated['rating'],
                        'title': (updated['title'] as String).isEmpty
                            ? null
                            : updated['title'],
                        'text': updated['text'],
                        'updatedAt': DateTime.now(),
                      };
                      await ref
                          .read(reviewActionProvider.notifier)
                          .editReview(storeId, review.id, updateMap);
                    }
                  },
                ),
            ],
          ),
          // Replies list
          const SizedBox(height: 8),
          FutureBuilder(
            future: _loadReplies(storeId, review.id),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final replies = snapshot.data as List<Map<String, dynamic>>;
              if (replies.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: replies.map((r) => _buildReply(context, r)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReply(BuildContext context, Map<String, dynamic> r) {
    final dynamic raw = r['created_at'] ?? r['createdAt'];
    final created = raw is DateTime
        ? raw
        : DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
          color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(AppLocalizations.of(context)!.responseFromStoreOwner,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 6),
        Text(r['text'] ?? ''),
        const SizedBox(height: 6),
        Text(DateFormat.yMMMd().add_jm().format(created),
            style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
    );
  }

  Future<List<Map<String, dynamic>>> _loadReplies(
      String storeId, String reviewId) async {
    try {
      final response = await Supabase.instance.client
          .from('review_replies')
          .select()
          .eq('review_id', reviewId)
          .order('created_at');
      return List<Map<String, dynamic>>.from(response as List);
    } catch (error) {
      AppLogger.debug('No review replies available for $reviewId: $error');
      return [];
    }
  }

  Widget _buildStars(int rating) {
    return Row(
        children: List.generate(
            5,
            (i) => Icon(i < rating ? Icons.star : Icons.star_border,
                size: 16, color: Colors.amber)));
  }
}
