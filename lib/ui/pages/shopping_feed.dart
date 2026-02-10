import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/shopping_feed_model.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';
import '../categroise/views/enhanced_feed.dart';

import '../../Widgets/state_builders.dart';
import '../../Widgets/empty_states.dart';
import '../../helpers/error_mapper.dart';
import '../../helpers/localization_helper.dart';
import '../../Widgets/guidance_bar.dart';

class ShoppingFeed extends ConsumerWidget {
  const ShoppingFeed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final postsState = ref.watch(getPosts);
    final size = MediaQuery.of(context).size;
    final isScreenWide = size.width >= 1200;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: AsyncValueBuilder<QuerySnapshot>(
        value: postsState,
        data: (value) {
          final posts = value.docs
              .map((doc) =>
                  ShoppingFeedModel.fromMap(doc.data() as Map<String, dynamic>))
              .toList();

          if (posts.isEmpty) {
            return Center(
              child: EmptyStates.noFeedPosts(context),
            );
          }

          return Center(
            child: SizedBox(
              width: isScreenWide ? 400 : size.width,
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    automaticallyImplyLeading: false,
                    surfaceTintColor: theme.colorScheme.surface,
                    backgroundColor: theme.colorScheme.surface,
                    foregroundColor: theme.colorScheme.onSurface,
                    floating: true,
                    snap: true,
                    pinned: false,
                    elevation: 0,
                    centerTitle: true,
                    title: Text(
                      ref.l((localizations) =>
                          localizations.shoppingFeed ?? 'Agora Market'),
                      style: headingSmall,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: GuidanceBar(
                      message:
                          'Your personal shopping feed. Follow stores to see their latest posts and exclusive deals!',
                      icon: Icons.auto_awesome_outlined,
                      actionLabel: 'Explore',
                      onAction: () => context.push('/Categories'),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => EnhancedFeedPost(
                        post: posts[index],
                        allPosts: posts,
                        currentIndex: index,
                      ),
                      childCount: posts.length,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        error: (error, stack) => EmptyStates.noFeedPosts(
          context,
          onRetry: () => ref.refresh(getPosts),
        ),
      ),
    );
  }
}
//
// class _FeedContent extends StatelessWidget {
  // final QuerySnapshot posts;
  // final LikeProvider likeProviders;
//
  // const _FeedContent({
    // required this.posts,
    // required this.likeProviders,
  // });
//
  // @override
  // Widget build(BuildContext context) {
    // final size = MediaQuery.of(context).size;
    // final isScreenWide = size.width >= 1200;
//
    // return Center(
      // child: SizedBox(
        // width: isScreenWide ? 600 : size.width,
        // child: CustomScrollView(
          // physics: const BouncingScrollPhysics(),
          // slivers: [
            // const SliverAppBar(
              // backgroundColor: kIsWeb ? Colors.white : appBarColor,
              // flexibleSpace: Padding(
                // padding: EdgeInsets.only(top: kIsWeb ? 0 : 25),
                // child: HomeColumnView(),
              // ),
              // expandedHeight: 100,
              // collapsedHeight: 120,
              // floating: true,
              // elevation: 2,
            // ),
            // SliverList(
              // delegate: SliverChildBuilderDelegate(
                // (context, index) => _PostCard(
                  // post: posts.docs[index],
                  // likeProviders: likeProviders,
                // ),
                // childCount: posts.docs.length,
              // ),
            // ),
          // ],
        // ),
      // ),
    // );
  // }
// }
//
// class _PostCard extends StatelessWidget {
  // final DocumentSnapshot post;
  // final LikeProvider likeProviders;
//
  // const _PostCard({
    // required this.post,
    // required this.likeProviders,
  // });
//
  // @override
  // Widget build(BuildContext context) {
    // return CloudCard(
      // width: 500,
      // height: 720,
      // outlined: true,
      // margin: const EdgeInsets.symmetric(
        // horizontal: 12,
        // vertical: 6,
      // ),
      // elevation: 2,
      // shape: RoundedRectangleBorder(
      // borderRadius: BorderRadius.circular(12),
      // ),
      // child: Column(
        // crossAxisAlignment: CrossAxisAlignment.start,
        // children: [
          // _PostHeader(post: post),
          // _PostContent(post: post),
          // FeedPost(
              // post: ShoppingFeedModel.fromMap(
                  // post.data() as Map<String, dynamic>)),
          // _PostActions(
            // post: post,
            // likeProviders: likeProviders,
          // ),
        // ],
      // ),
    // );
  // }
// }
//
// class _PostHeader extends StatelessWidget {
  // final DocumentSnapshot post;
//
  // const _PostHeader({required this.post});
//
  // @override
  // Widget build(BuildContext context) {
    // return ListTile(
      // contentPadding: const EdgeInsets.all(12),
      // leading: Hero(
        // tag: 'profile-${post.id}', // Use post.id for uniqueness
        // child: CircleAvatar(
          // radius: 24,
          // backgroundImage: ExtendedNetworkImageProvider(
            // post['storeProfile'],
            // cache: true,
          // ),
        // ),
      // ),
      // title: Text(
        // post['storeName'],
        // style: textStyle.copyWith(
          // fontWeight: FontWeight.bold,
        // ),
      // ),
      // subtitle: Text(
        // post['postCategory'],
        // style: const TextStyle(
          // color: appBarColor,
          // fontSize: 13,
        // ),
      // ),
      // trailing: IconButton(
        // icon: const Icon(Icons.more_horiz),
        // onPressed: () => _showPostOptions(context),
      // ),
    // );
  // }
//
  // void _showPostOptions(BuildContext context) {
    // showModalBottomSheet(
      // context: context,
      // builder: (context) => const _PostOptionsSheet(),
    // );
  // }
// }
//
// class _PostActions extends ConsumerWidget {
  // final DocumentSnapshot post;
  // final LikeProvider likeProviders;
//
  // const _PostActions({
    // required this.post,
    // required this.likeProviders,
  // });
//
  // @override
  // Widget build(BuildContext context, WidgetRef ref) {
    // final postId = post.id;
    // final isLiked = ref.watch(likeProvider).currentPostId == postId;
    // final likeCount = ref.watch(getLikes).when(
          // data: (value) => value.docs.length,
          // loading: () => 0,
          // error: (_, __) => 0,
        // );
//
    // return Padding(
      // padding: const EdgeInsets.all(12),
      // child: Row(
        // mainAxisAlignment: MainAxisAlignment.spaceBetween,
        // children: [
          // _LikeButton(
            // isLiked: isLiked,
            // likeCount: likeCount,
            // onPressed: () => _handleLike(ref, postId),
          // ),
          // _ShareButton(post: post),
        // ],
      // ),
    // );
  // }
//
  // Future<void> _handleLike(WidgetRef ref, String postId) async {
    // final router = ref.read(cacheState.notifier);
    // final isLiked = ref.read(likeProvider).currentPostId == postId;
    // router.chanageRandomMap(post['userpostId']);
    // likeProviders.setCurrentUser(post['userpostId']);
    // likeProviders.setCurrentPost(postId);
//
    // if (!isLiked) {
      // await likeProviders.addLike();
    // } else {
      // await likeProviders.removeLike();
    // }
  // }
// }
//
// class _LoadingFeed extends StatelessWidget {
  // const _LoadingFeed();
//
  // @override
  // Widget build(BuildContext context) {
    // return const Center(
      // child: CircularProgressIndicator(),
    // );
  // }
// }
//
// class _ErrorView extends StatelessWidget {
  // const _ErrorView();
//
  // @override
  // Widget build(BuildContext context) {
    // return const Center(
      // child: Text('An error occurred. Please try again.'),
    // );
  // }
// }
//
// class _PostOptionsSheet extends StatelessWidget {
  // const _PostOptionsSheet();
//
  // @override
  // Widget build(BuildContext context) {
    // return Container(
      // padding: const EdgeInsets.all(0),
      // child: Column(
        // mainAxisSize: MainAxisSize.min,
        // children: [
          // _OptionTile(
            // icon: Icons.edit,
            // text: 'Edit Post',
            // onTap: () {
            //  Handle edit post action
            // },
          // ),
          // _OptionTile(
            // icon: Icons.delete,
            // text: 'Delete Post',
            // onTap: () {
            //  Handle delete post action
            // },
          // ),
          // _OptionTile(
            // icon: Icons.report,
            // text: 'Report Post',
            // onTap: () {
            //  Handle report post action
            // },
          // ),
        // ],
      // ),
    // );
  // }
// }
//
// class _OptionTile extends StatelessWidget {
  // final IconData icon;
  // final String text;
  // final VoidCallback onTap;
//
  // const _OptionTile({
    // required this.icon,
    // required this.text,
    // required this.onTap,
  // });
//
  // @override
  // Widget build(BuildContext context) {
    // return ListTile(
      // leading: Icon(icon, color: Theme.of(context).primaryColor),
      // title: Text(text),
      // onTap: onTap,
    // );
  // }
// }
//
// class _PostImage extends StatelessWidget {
  // final String imageUrl;
//
  // const _PostImage({required this.imageUrl});
//
  // @override
  // Widget build(BuildContext context) {
    //Check if the URL is actually a video file
    // final isVideoFile = imageUrl.toLowerCase().contains('.mp4') ||
        // imageUrl.toLowerCase().contains('.mov') ||
        // imageUrl.toLowerCase().contains('.avi') ||
        // imageUrl.toLowerCase().contains('.mkv') ||
        // imageUrl.toLowerCase().contains('.webm');
//
    // if (isVideoFile) {
      //Get all posts from the feed
      // final feedContent = context.findAncestorWidgetOfExactType<_FeedContent>();
      // final allPosts = feedContent?.posts.docs ?? [];
//
    //  Find current post index
      // final currentIndex =
          // allPosts.indexWhere((p) => p.get('postVideo') == imageUrl);
//
      // return _FeedVideoPreview(
    // videoUrl: imageUrl,
        // onTap: () {
          // Navigator.of(context).push(
            // MaterialPageRoute(
              // builder: (_) => ReelsFeedScreen(
              //   initialIndex: currentIndex >= 0 ? currentIndex : 0,
                // allPosts: allPosts,
              // ),
            // ),
          // );
        // },
        // heroTag: 'video-preview-$currentIndex', // For Hero animation
      // );
    // }
//
  ///  If it's an actual image, show image placeholder
    // return Container(
      // height: 400,
      // width: double.infinity,
      // color: Colors.grey[200],
      // child: const Center(
        // child: Column(
          // mainAxisAlignment: MainAxisAlignment.center,
          // children: [
            // Icon(Icons.image, size: 64, color: Colors.grey),
            // SizedBox(height: 16),
            // Text(
              // 'Image Content',
              // style: TextStyle(
                // color: Colors.grey,
                // fontSize: 18,
                // fontWeight: FontWeight.bold,
              // ),
            // ),
          // ],
        // ),
      // ),
    // );
  // }
// }
//
// class _PostContent extends StatelessWidget {
  // final DocumentSnapshot post;
//
  // const _PostContent({required this.post});
//
  // @override
  // Widget build(BuildContext context) {
    // return Padding(
      // padding: const EdgeInsets.all(12),
      // child: Text(
        // post['postContent'],
        // style: textStyle,
      // ),
    // );
  // }
// }
//
// class _LikeButton extends StatelessWidget {
  // final bool isLiked;
  // final int likeCount;
  // final VoidCallback onPressed;
//
  // const _LikeButton({
    // required this.isLiked,
    // required this.likeCount,
    // required this.onPressed,
  // });
//
  // @override
  // Widget build(BuildContext context) {
    // return Row(
      // children: [
        // IconButton(
          // icon: Icon(
            // isLiked ? Icons.favorite : Icons.favorite_border,
            // color: isLiked ? Colors.red : null,
          // ),
          // onPressed: onPressed,
        // ),
        // Text(
          // '$likeCount',
          // style: textStyle,
        // ),
      // ],
    // );
  // }
// }
//
// class _ShareButton extends StatelessWidget {
  // final DocumentSnapshot post;
//
  // const _ShareButton({required this.post});
//
  // @override
  // Widget build(BuildContext context) {
    // return Row(
      // children: [
        // Text('Share', style: subTextStyle),
        // IconButton(
          // icon: const Icon(Icons.share_outlined, size: 25),
          // onPressed: () {
            //Handle share action
          // },
        // ),
      // ],
    // );
  // }
// }
//
// class _FeedVideoPreview extends StatefulWidget {
  // final String videoUrl;
  // final VoidCallback onTap;
  // final String heroTag;
  // const _FeedVideoPreview(
      // {required this.videoUrl, required this.onTap, required this.heroTag});
//
  // @override
  // State<_FeedVideoPreview> createState() => _FeedVideoPreviewState();
// }
//
// class _FeedVideoPreviewState extends State<_FeedVideoPreview> {
  // late VideoPlayerController _controller;
  // bool _isInitialized = false;
//
  // @override
  // void initState() {
    // super.initState();
    // _controller = VideoPlayerController.network(widget.videoUrl)
      // ..setLooping(true)
      // ..setVolume(0.0)
      // ..initialize().then((_) {
        // setState(() {
          // _isInitialized = true;
          // _controller.play();
        // });
      // });
  // }
//
  // @override
  // void dispose() {
    // _controller.dispose();
    // super.dispose();
  // }
//
  // void _togglePlayPause() {
    // if (_controller.value.isPlaying) {
      // _controller.pause();
    // } else {
      // _controller.play();
    // }
    // setState(() {});
  // }
//
  // @override
  // Widget build(BuildContext context) {
    // return Hero(
      // tag: widget.heroTag,
      // child: Stack(
        // alignment: Alignment.center,
        // children: [
          // GestureDetector(
            // onTap: _togglePlayPause,
            // child: Container(
              // height: 400,
              // width: double.infinity,
              // color: Colors.black12,
              // child: _isInitialized
                  // ? AspectRatio(
                      // aspectRatio: _controller.value.aspectRatio,
                      // child: VideoPlayer(_controller),
                    // )
                  // : const Center(child: CircularProgressIndicator()),
            // ),
          // ),
        //  Play icon overlay for navigation
          // if (!_controller.value.isPlaying)
            // GestureDetector(
              // onTap: widget.onTap,
              // child: Container(
                // decoration: const BoxDecoration(
                  // color: Colors.black45,
                  // shape: BoxShape.circle,
                // ),
                // child:
                    // const Icon(Icons.play_arrow, color: Colors.white, size: 48),
              // ),
            // ),
        // ],
      // ),
    // );
  // }
// }
//







