// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
//import 'package:flutter_meedu_videoplayer/meedu_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/router.dart';
import '../../../helpers/streams_providers.dart';
import '../../../services/optimized_video_player.dart';

import '../../../Models/shopping_feed_model.dart';

class Post extends StatefulWidget {
  const Post({super.key});

  @override
  State<Post> createState() => _PostState();
}

class _PostState extends State<Post> {
  /// Build post media (image or video) with optimized handling
  Widget _buildPostMedia(ShoppingFeedModel post) {
    // If there's a video, show optimized video player
    if (post.videoUrl != null && post.videoUrl!.isNotEmpty) {
      return SizedBox(
        height: 300,
        child: OptimizedVideoPlayer(
          videoUrl: post.videoUrl!,
          autoPlay: false,
          showControls: true,
          onError: (error) {
            // Fallback to image if video fails
            if (post.postImage.isNotEmpty) {
              return CachedNetworkImage(imageUrl: post.postImage);
            }
            return Container(
              height: 200,
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.error, size: 50),
              ),
            );
          },
        ),
      );
    }

    // Show image if no video or video is empty
    if (post.postImage.isNotEmpty) {
      return CachedNetworkImage(imageUrl: post.postImage);
    }

    // Fallback if no media
    return Container(
      height: 200,
      color: Colors.grey[300],
      child: const Center(
        child: Icon(Icons.image_not_supported, size: 50),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Consumer(
      builder: (context, ref, child) {
        final postListAsync = ref.watch(getUserPost);
        return postListAsync.when(
          data: (List<ShoppingFeedModel> posts) {
            if (posts.isEmpty) {
              return const Center(child: Text('No posts yet'));
            }
            return Padding(
              padding: const EdgeInsets.all(8.0),
              child: SizedBox(
                height: size.height,
                width: 500,
                child: ListView.builder(
                  itemCount: posts.length,
                  itemBuilder: (BuildContext context, int index) {
                    final post = posts[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Card(
                        elevation: 10,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ListTile(
                              leading: CircleAvatar(
                                backgroundImage:
                                    NetworkImage(post.storeProfile),
                              ),
                              title: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    post.storeName,
                                    style:
                                        cardTitle.copyWith(color: appBarColor),
                                  ),
                                  Text(
                                    post.category,
                                    style:
                                        bodyMedium.copyWith(color: appBarColor),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                onPressed: () {},
                                icon: const Icon(Icons.more_horiz_outlined),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(post.content),
                            ),
                            _buildPostMedia(post),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      IconButton(
                                          onPressed: () {
                                            context.push(
                                              profileLocation(post.storeId),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.add_shopping_cart_outlined,
                                            size: 25,
                                          )),
                                      const Text('Add to Cart'),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Text('share'),
                                      IconButton(
                                          onPressed: () {},
                                          icon: const Icon(
                                            Icons.share_outlined,
                                            size: 25,
                                          )),
                                    ],
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(child: Text('Error: $error')),
        );
      },
    );
  }
}
