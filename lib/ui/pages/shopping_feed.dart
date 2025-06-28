import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart'; // Add this package for loading effects

import '../../Widgets/card.dart';
import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/like_provider.dart';
import 'home_page.dart';

class ShoppingFeed extends StatelessWidget {
  const ShoppingFeed({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          final store = ref.watch(getPost);
          final likeProviders = ref.watch(likeProvider.notifier);

          return store.when(
            data: (value) => _FeedContent(
              posts: value,
              likeProviders: likeProviders,
            ),
            loading: () => const _LoadingFeed(),
            error: (_, __) => const _ErrorView(),
          );
        },
      ),
    );
  }
}

class _FeedContent extends StatelessWidget {
  final QuerySnapshot posts;
  final LikeProvider likeProviders;

  const _FeedContent({
    required this.posts,
    required this.likeProviders,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isScreenWide = size.width >= 1200;

    return Center(
      child: SizedBox(
        width: isScreenWide ? 600 : size.width,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            const SliverAppBar(
              backgroundColor: kIsWeb ? Colors.white : appBarColor,
              flexibleSpace: Padding(
                padding: EdgeInsets.only(top: kIsWeb ? 0 : 25),
                child: HomeColumnView(),
              ),
              expandedHeight: 100,
              collapsedHeight: 120,
              floating: true,
              elevation: 2,
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _PostCard(
                  post: posts.docs[index],
                  likeProviders: likeProviders,
                ),
                childCount: posts.docs.length,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final DocumentSnapshot post;
  final LikeProvider likeProviders;

  const _PostCard({
    required this.post,
    required this.likeProviders,
  });

  @override
  Widget build(BuildContext context) {
    return CloudCard(
      width: 500,
      height: 620,
      outlined: true,
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      // elevation: 2,
      // shape: RoundedRectangleBorder(
      // borderRadius: BorderRadius.circular(12),
      // ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PostHeader(post: post),
          _PostContent(post: post),
          _PostImage(imageUrl: post["postImage"]),
          _PostActions(
            post: post,
            likeProviders: likeProviders,
          ),
        ],
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  final DocumentSnapshot post;

  const _PostHeader({required this.post});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.all(12),
      leading: Hero(
        tag: 'profile-${post["storeProfile"]}',
        child: CircleAvatar(
          radius: 24,
          backgroundImage: ExtendedNetworkImageProvider(
            post["storeProfile"],
            cache: true,
          ),
        ),
      ),
      title: Text(
        post["storeName"],
        style: textStyle.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(
        post["postCategory"],
        style: const TextStyle(
          color: appBarColor,
          fontSize: 13,
        ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.more_horiz),
        onPressed: () => _showPostOptions(context),
      ),
    );
  }

  void _showPostOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => const _PostOptionsSheet(),
    );
  }
}

class _PostActions extends ConsumerWidget {
  final DocumentSnapshot post;
  final LikeProvider likeProviders;

  const _PostActions({
    required this.post,
    required this.likeProviders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postId = post.id;
    final isLiked = ref.watch(likeProvider).currentPostId == postId;
    final likeCount = ref.watch(getLikes).when(
          data: (value) => value.docs.length,
          loading: () => 0,
          error: (_, __) => 0,
        );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _LikeButton(
            isLiked: isLiked,
            likeCount: likeCount,
            onPressed: () => _handleLike(ref, postId),
          ),
          _ShareButton(post: post),
        ],
      ),
    );
  }

  Future<void> _handleLike(WidgetRef ref, String postId) async {
    final router = ref.read(cacheState.notifier);
    final isLiked = ref.read(likeProvider).currentPostId == postId;
    router.chanageRandomMap(post["userpostId"]);
    likeProviders.setCurrentUser(post["userpostId"]);
    likeProviders.setCurrentPost(postId);

    if (!isLiked) {
      await likeProviders.addLike();
    } else {
      await likeProviders.removeLike();
    }
  }
}

class _LoadingFeed extends StatelessWidget {
  const _LoadingFeed();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text("An error occurred. Please try again."),
    );
  }
}

class _PostOptionsSheet extends StatelessWidget {
  const _PostOptionsSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _OptionTile(
            icon: Icons.edit,
            text: "Edit Post",
            onTap: () {
              // Handle edit post action
            },
          ),
          _OptionTile(
            icon: Icons.delete,
            text: "Delete Post",
            onTap: () {
              // Handle delete post action
            },
          ),
          _OptionTile(
            icon: Icons.report,
            text: "Report Post",
            onTap: () {
              // Handle report post action
            },
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final IconData icon;
  final String text;
  final VoidCallback onTap;

  const _OptionTile({
    required this.icon,
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).primaryColor),
      title: Text(text),
      onTap: onTap,
    );
  }
}

class _PostImage extends StatelessWidget {
  final String imageUrl;

  const _PostImage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ExtendedImage.network(
      imageUrl,
      fit: BoxFit.cover,
      width: double.maxFinite,
      height: 400,
      cache: true,
      loadStateChanged: (state) {
        if (state.extendedImageLoadState == LoadState.loading) {
          return Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              color: Colors.white,
              width: double.infinity,
              height: 200,
            ),
          );
        }
        return null;
      },
    );
  }
}

class _PostContent extends StatelessWidget {
  final DocumentSnapshot post;

  const _PostContent({required this.post});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        post["postContent"],
        style: textStyle,
      ),
    );
  }
}

class _LikeButton extends StatelessWidget {
  final bool isLiked;
  final int likeCount;
  final VoidCallback onPressed;

  const _LikeButton({
    required this.isLiked,
    required this.likeCount,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: Icon(
            isLiked ? Icons.favorite : Icons.favorite_border,
            color: isLiked ? Colors.red : null,
          ),
          onPressed: onPressed,
        ),
        Text(
          '$likeCount',
          style: textStyle,
        ),
      ],
    );
  }
}

class _ShareButton extends StatelessWidget {
  final DocumentSnapshot post;

  const _ShareButton({required this.post});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text("Share", style: subTextStyle),
        IconButton(
          icon: const Icon(Icons.share_outlined, size: 25),
          onPressed: () {
            // Handle share action
          },
        ),
      ],
    );
  }
}
