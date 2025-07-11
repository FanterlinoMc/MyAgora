






































// class ContentViewFeed extends ConsumerStatefulWidget {
//   const ContentViewFeed({
//     Key? key,
//     // this.uploadedVideoUrl,
//     // this.videosToPlay,
//     // this.albumID,
//     // this.galleryName,
//     // this.username,

//     required this.feed,
//     required this.videoController,
//     // required this.itemId,
//     // this.userProfilePictureUrl
//   }) : super(key: key);
//   // final String? uploadedVideoUrl;
//   // final itemId;
//   final BetterPlayerController videoController;

//   // final List<AlbumPostSetModel>? videosToPlay;
//   // final String? albumID;
//   // final String? galleryName;
//   // final String? username;
//   final FeedPostSetModel feed;

//   // final String? userProfilePictureUrl;

//   @override
//   ConsumerState<ContentViewFeed> createState() => _ContentViewFeedState();
// }

// class _ContentViewFeedState extends ConsumerState<ContentViewFeed> with TickerProviderStateMixin {
//   bool searching = false;
//   bool check = false;
//   bool isUnmute = false;
//   List likeContent = [];
//   Map nSet = {};
//   Map _likeCount = {};

//   String text = "";
//   final TextEditingController _searchController = TextEditingController();
//   final PageController _controller = PageController(keepPage: true);
//   // late VideoPlayerController widget.videoController;

//   // final List contentMockData = [];

//   // String videoLink = "assets/videos/ins2.mp4";
//   // String videoLink = videosForContentViewPage.first;

//   // playVideo(String video) {
//   // widget.videoController = VideoPlayerController.asset(video)
//   // widget.videoController = VideoPlayerController.networkUrl(Uri.parse(video))
//   //   ..initialize().then((_) {
//   //     //dev.log('[os39p] init vc');
//   //     widget.videoController.pause();
//   //     widget.videoController.setLooping(true);
//   //     isUnmute == false ? widget.videoController.setVolume(0) : widget.videoController.setVolume(1);

//   //     widget.videoController.play();
//   //     //dev.log('[os39p] setState vc content feed');
//   //     setState(() {});
//   //   });
//   // }

//   bool isLoading = VUrls.shouldLoadSomefeatures;
//   int taps = 0;
//   bool _shrinkVideo = false;
//   double _shrinkFactor = 1;
//   List<FeedPostSetModel>? newgallery = [];

//   AnimationController? controller;
//   Animation<Offset>? offset;
//   bool wasPreviouslyMuted = true;
//   double? previousControllerAspectRatio;

//   int? _duration;

//   @override
//   void initState() {
//     super.initState();

//     List<FeedPostSetModel> vids = [];
//     List<String> imgs = [];

//     if (widget.videoController.videoPlayerController!.value.volume != 0.0) {
//       setState(() => wasPreviouslyMuted = false);
//     }
//     SchedulerBinding.instance.addPostFrameCallback((_) {
//       widget.videoController.setVolume(1.0);
//       if (!widget.videoController.isPlaying()!) {
//         widget.videoController.play();
//       }

//       Future.delayed(Duration(seconds: 1)).then((_) => setState(() => animateService = true));
//     });
//     setState(() {
//       previousControllerAspectRatio = widget.videoController.getAspectRatio();
//     });

//     widget.videoController.addEventsListener((p0) => {
//           if (_duration == null)
//             {
//               setState(() {
//                 _duration = widget.videoController.videoPlayerController!.value.duration!.inSeconds;
//               }),
//             },
//         });
//     // newgallery = widget.feed;

//     // final uploadedVideoUrl = ref.read(temporalUploadedVideoUrlProvider);
//     // final uploadedVideoUrl = widget.uploadedVideoUrl;
//     // if (uploadedVideoUrl != null) {
//     //   imgs = [uploadedVideoUrl];
//     // } else {
//     // vids = [uploadedVideoUrl!];
//     // vids = widget.feed ?? [];
//     vids.shuffle();
//     // }
//     isUnmute = true;
//     // if (uploadedVideoUrl != null) {
//     //   if(!isLoading)
//     //   playVideo(imgs.first);
//     // }
//     // else {
//     // try {
//     //   var _item = vids.where((element) => element.id == widget.itemId).first;
//     //   vids.remove(_item);
//     //   vids.insert(0, _item);
//     //   setState(() {
//     //     newgallery = vids;
//     //   });
//     //   if (!isLoading) playVideo(vids.length == 0 ? '' : vids.first.photos.first.url);
//     // } catch (e) {
//     //   if (!isLoading) playVideo(vids.length == 0 ? '' : vids.first.photos.first.url);
//     // }
//     // }
//     controller = AnimationController(vsync: this, duration: Duration(seconds: 1));
//     offset = Tween<Offset>(end: Offset(0.0, 0), begin: Offset(0.0, -1)).animate(controller!);
//   }

//   bool animateService = false;

//   List savedPost = [];
//   Map dnd = {};

//   void _toggleSaveState({required bool saved, required id}) {
//     dnd[id] = id;
//     if (saved == true && savedPost.contains(id) == false) {
//       savedPost.add(id);
//     } else if ((saved == false && savedPost.contains(id) == true)) {
//       savedPost.remove(id);
//     }
//     setState(() {});
//   }

//   @override
//   void dispose() {
//     // _controller.dispose();
//     // widget.videoController.dispose();

//     super.dispose();
//   }

//   double aspectRatio(UploadAspectRatio aspectRatio, double fullScreenRatio) {
//     switch (aspectRatio) {
//       case UploadAspectRatio.wide:
//         return aspectRatio.ratio;
//       case UploadAspectRatio.portrait:
//       case UploadAspectRatio.square:
//         return fullScreenRatio;
//       default:
//         return aspectRatio.ratio;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     // final watchProvider = ref.watch(dashTabProvider.notifier);
//     // final fProvider = ref.watch(feedProvider);
//     final shuffledVideos = ref.watch(randomVideoProvider(context));
//     final currentUser = ref.watch(appUserProvider).valueOrNull;
//     final navDepth = ref.watch(feedNavigationDepthProvider);
//     final isPinchToZoom = ref.watch(isPinchToZoomProvider);

//     const Key centerKey = ValueKey('second-sliver-list');
//     ref.listen(temporalreloadNewUploadedVideoDialogProvider, (prev, next) {
//       if (next) {
//         final uploadedVideoUrl = ref.read(temporalUploadedVideoUrlProvider);

//         // playVideo(uploadedVideoUrl);
//       }
//     });
//     return VisibilityDetector(
//       key: Key(widget.feed.id.toString()),
//       onVisibilityChanged: (visibilityInfo) {
//         // var visiblePercentage = visibilityInfo.visibleFraction * 100;

//         if (visibilityInfo.visibleFraction == 0) {
//           widget.videoController.pause();
//         } else {
//           if (widget.videoController.isVideoInitialized() == true && widget.videoController.isPlaying == false) {
//             widget.videoController.play();
//           }
//         }
//       },
//       child: WillPopScope(
//           onWillPop: () async {
//             // Disable the back button press
//             // return goBackHome(context);
//             // moveAppToBackGround();
//             // return false;

//             if (wasPreviouslyMuted) {
//               widget.videoController.setVolume(0);
//             }
//             ref.read(inContentView.notifier).state = false;
//             ref.read(inContentScreen.notifier).state = false;
//             return true;
//           },
//           child:
//               // shuffledVideos.when(data: (items) {
//               //   if (items.isEmpty)
//               //     return const EmptyPage(
//               //       svgSize: 30,
//               //       svgPath: VIcons.gridIcon,
//               //       subtitle: 'No videos available',
//               //     );

//               //   return
//               GestureDetector(
//             onTap: () => dismissKeyboard(),
//             child: LayoutBuilder(builder: (context, constraints) {
//               return Scaffold(
//                 backgroundColor: VmodelColors.blackColor,
//                 resizeToAvoidBottomInset: false,
//                 body: Container(
//                   height: MediaQuery.of(context).size.height,
//                   margin: EdgeInsets.only(bottom: 01),
//                   child: Stack(
//                     children: [
//                       Stack(
//                         children: [
//                           GestureDetector(
//                               onTap: () {
//                                 setState(() {
//                                   widget.videoController.isPlaying()! ? widget.videoController.pause() : widget.videoController.play();
//                                 });
//                               },
//                               onLongPressStart: (details) {
//                                 setState(() {
//                                   widget.videoController.pause();
//                                 });
//                               },
//                               onLongPressEnd: (details) {
//                                 setState(() {
//                                   widget.videoController.play();
//                                 });
//                               },
//                               onDoubleTap: () async {
//                                 final success = await ref.read(galleryProvider(widget.feed.postedBy.username).notifier).onLikePost(galleryId: widget.feed.galleryId.toString(), postId: widget.feed.id);
//                                 if (success) {
//                                   nSet[widget.feed.id] = widget.feed.id;

//                                   if (likeContent.contains(widget.feed.id)) {
//                                     likeContent.remove(widget.feed.id);

//                                     if (_likeCount[widget.feed.id] == null) {
//                                       _likeCount[widget.feed.id] = widget.feed.likes == 0 ? widget.feed.likes : widget.feed.likes - 1;
//                                     } else {
//                                       _likeCount[widget.feed.id]--;
//                                     }
//                                   } else {
//                                     if (_likeCount[widget.feed.id] == null) {
//                                       if (widget.feed.userLiked == true) {
//                                         _likeCount[widget.feed.id] = widget.feed.likes == 0 ? widget.feed.likes : widget.feed.likes - 1;
//                                       } else {
//                                         likeContent.add(widget.feed.id);
//                                         _likeCount[widget.feed.id] = widget.feed.likes + 1;
//                                       }
//                                     } else {
//                                       likeContent.add(widget.feed.id);
//                                       _likeCount[widget.feed.id]++;
//                                     }
//                                   }
//                                 }
//                                 setState(() {});

//                                 return Future.value(success);
//                                 // setState(() {
//                                 //   // contentMockData[index % 5]['isLiked'] =
//                                 //   //     !contentMockData[index % 5]
//                                 //   //         ['isLiked'];
//                                 // });
//                               },
//                               onLongPress: () async {
//                                 // final success = await ref
//                                 //     .read(galleryProvider(
//                                 //             currentUser?.username ==
//                                 //                     widget.feed.postedBy
//                                 //                         .username
//                                 //                 ? null
//                                 //                 : widget.feed.postedBy
//                                 //                     .username)
//                                 //         .notifier)
//                                 //     .onSavePost(
//                                 //         galleryId: widget.feed.galleryId
//                                 //             .toString(),
//                                 //         postId: widget.feed.id,
//                                 //         currentValue:
//                                 //             widget.feed.userSaved);
//                                 //
//                                 // if (success) {
//                                 //   widget.feed = widget.feed.copyWith(
//                                 //       userSaved:
//                                 //           !widget.feed.userSaved);
//                                 // }
//                                 // return Future.value(success);
//                                 // setState(() {
//                                 //   // contentMockData[index % 5]['isSaved'] =
//                                 //   //     !contentMockData[index % 5]
//                                 //   //         ['isSaved'];
//                                 // });
//                               },
//                               // child: SizedBox.expand(
//                               child: Align(
//                                 alignment: Alignment.center,
//                                 child: BetterPlayer(controller: widget.videoController..setOverriddenAspectRatio(aspectRatio(widget.feed.aspectRatio, constraints.maxWidth / constraints.maxHeight))),
//                               )

//                               // VideoPlayer(widget.videoController),
//                               ),
//                           if (widget.feed.service != null)
//                             // if ((controller?.isAnimating ?? false) || (controller?.isCompleted == true))
//                             AnimatedPositioned(
//                               top: animateService ? 60 : -150,
//                               duration: Duration(milliseconds: 600),
//                               width: MediaQuery.sizeOf(context).width,
//                               child: SafeArea(
//                                 child: PostServiceBookNowBanner(
//                                   pauseVideo: () {}, //pauseVideo,
//                                   service: widget.feed.service,
//                                   ref: ref,
//                                 ),
//                               ),
//                             ),
//                           // if (!widget.videoController.isPlaying()!)
//                           //   Positioned(
//                           //       width: MediaQuery.sizeOf(context).width,
//                           //       height: MediaQuery.sizeOf(context).height - 50,
//                           //       child: Center(
//                           //         child: Container(
//                           //           width: 40,
//                           //           height: 40,
//                           //           child: InkWell(
//                           //             onTap: () {
//                           //               widget.videoController.play();
//                           //               setState(() {});
//                           //             },
//                           //             child: RenderSvg(
//                           //               svgPath: VIcons.homeLiveFilled,
//                           //               color: Colors.white,
//                           //             ),
//                           //           ),
//                           //         ),
//                           //       )),
//                           Padding(
//                             padding: const EdgeInsets.only(bottom: 24),
//                             child: Row(
//                               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                               crossAxisAlignment: CrossAxisAlignment.end,
//                               children: [
//                                 Expanded(
//                                   flex: 5,
//                                   child: ContentNoteMain(
//                                     name: widget.feed.postedBy.username,
//                                     rating: "",
//                                     // contentMockData[index % 5]
//                                     //     ['rating'],
//                                     item: widget.feed,
//                                   ),
//                                 ),

//                                 //ORIGINAL
//                                 Flexible(
//                                   child: RenderContentIconsMain(
//                                     shareContent: () async {
//                                       String url = (await createDeepLink({'a': 'true', 'p': 'post', 'i': widget.feed.id.toString()})).toString();
//                                       showModalBottomSheet(
//                                         isScrollControlled: true,
//                                         isDismissible: true,
//                                         useRootNavigator: true,
//                                         backgroundColor: Colors.transparent,
//                                         context: context,
//                                         builder: (context) => ShareWidget(
//                                           shareLabel: 'Share Content',
//                                           shareTitle: '${widget.feed.postedBy.username + "'s"} Content',
//                                           shareImage: widget.feed.photos.first.thumbnail,
//                                           shareURL: url,
//                                           isWebPicture: true,
//                                         ),
//                                       );
//                                     },
//                                     reportContent: () {
//                                       _reportUserFinalModal(context);
//                                     },
//                                     feedPostId: widget.feed.id,
//                                     commentCount: ref.watch(postCommentsProvider(widget.feed.id)).value?.length.toString() ?? "",
//                                     isShowBanner: false,
//                                     onShowCommentsTap: () {
//                                       HapticFeedback.lightImpact();
//                                       _scaleVideo();
//                                       _showCommentsBottomSheet(context, widget.feed, widget.feed.createdAt);
//                                     },
//                                     likes: "${nSet[widget.feed.id] == null ? widget.feed.likes : _likeCount[widget.feed.id]}",
//                                     // profilePicture: widget.feed.postedBy
//                                     //         .profilePictureUrl ??
//                                     //     '',
//                                     shares: "12",
//                                     isLiked: nSet[widget.feed.id] == null ? widget.feed.userLiked : likeContent.contains(widget.feed.id),
//                                     isShared: false,
//                                     isSaved: dnd[widget.feed.id] == null ? widget.feed.userSaved : savedPost.contains(widget.feed.id),
//                                     isMuteOrUnMuteSvgPath: isUnmute == true ? VIcons.unMuteIcon : VIcons.muteIcon,
//                                     muteOrUnMuteSvgPathFunc: () {
//                                       HapticFeedback.lightImpact();
//                                       setState(() {
//                                         isUnmute = !isUnmute;
//                                         if (isUnmute == false) {
//                                           widget.videoController.setVolume(0);
//                                         } else {
//                                           widget.videoController.setVolume(1);
//                                         }
//                                       });
//                                     },
//                                     likedFunc: () async {
//                                       HapticFeedback.lightImpact();
//                                       final success =
//                                           await ref.read(galleryProvider(widget.feed.postedBy.username).notifier).onLikePost(galleryId: widget.feed.galleryId.toString(), postId: widget.feed.id);
//                                       if (success) {
//                                         nSet[widget.feed.id] = widget.feed.id;

//                                         if (likeContent.contains(widget.feed.id)) {
//                                           likeContent.remove(widget.feed.id);

//                                           if (_likeCount[widget.feed.id] == null) {
//                                             _likeCount[widget.feed.id] = widget.feed.likes == 0 ? widget.feed.likes : widget.feed.likes - 1;
//                                           } else {
//                                             _likeCount[widget.feed.id]--;
//                                           }
//                                         } else {
//                                           if (_likeCount[widget.feed.id] == null) {
//                                             if (widget.feed.userLiked == true) {
//                                               _likeCount[widget.feed.id] = widget.feed.likes == 0 ? widget.feed.likes : widget.feed.likes - 1;
//                                             } else {
//                                               likeContent.add(widget.feed.id);
//                                               _likeCount[widget.feed.id] = widget.feed.likes + 1;
//                                             }
//                                           } else {
//                                             likeContent.add(widget.feed.id);
//                                             _likeCount[widget.feed.id]++;
//                                           }
//                                         }
//                                       }
//                                       setState(() {});

//                                       ref.refresh(mainFeedProvider);
//                                       return success;
//                                     },
//                                     saveFunc: () async {
//                                       HapticFeedback.lightImpact();
//                                       final connected = await checkConnection();

//                                       if (connected) {
//                                         HapticFeedback.lightImpact();
//                                         var isPostSaved = dnd[widget.feed.id] == null ? widget.feed.userSaved : savedPost.contains(widget.feed.id);
//                                         if (isPostSaved) {
//                                           final result = await ref.read(mainFeedProvider.notifier).onSavePost(postId: widget.feed.id, currentValue: isPostSaved);
//                                           if (result && context.mounted) {
//                                             // responseDialog(context,
//                                             //     "Removed from boards");
//                                             SnackBarService().showSnackBar(message: "Removed from boards", context: context);
//                                             _toggleSaveState(saved: false, id: widget.feed.id);
//                                           }
//                                         } else {
//                                           await showModalBottomSheet(
//                                             context: context,
//                                             isScrollControlled: true,
//                                             useSafeArea: true,
//                                             backgroundColor: Colors.transparent,
//                                             builder: (context) {
//                                               return AddToBoardsSheetV2(
//                                                 postId: widget.feed.id,
//                                                 currentSavedValue: isPostSaved,
//                                                 onSaveToggle: (value) {
//                                                   _toggleSaveState(saved: value, id: widget.feed.id);
//                                                 },
//                                               );
//                                             },
//                                           );
//                                         }
//                                       } else {
//                                         // responseDialog(
//                                         //     context, "No connection",
//                                         //     body: "Try again");
//                                         SnackBarService().showSnackBarError(context: context);
//                                       }

//                                       setState(() {});
//                                     },
//                                     shieldFunc: () {
//                                       HapticFeedback.lightImpact();
//                                       setState(() {
//                                         // contentMockData[index % 5]
//                                         //         ['isShared'] =
//                                         //     !contentMockData[index % 5]
//                                         //         ['isShared'];
//                                       });
//                                     },
//                                     shareFunc: () {
//                                       HapticFeedback.lightImpact();
//                                       showModalBottomSheet(
//                                         isScrollControlled: true,
//                                         isDismissible: true,
//                                         useRootNavigator: true,
//                                         backgroundColor: Colors.transparent,
//                                         context: context,
//                                         builder: (context) => const ShareWidget(
//                                           shareLabel: 'Share Post',
//                                           shareTitle: 'Samathan\'s Post',
//                                           shareImage: 'assets/images/doc/main-model.png',
//                                           shareURL: 'Vmodel.app/post/samantha-post',
//                                         ),
//                                       );
//                                     },
//                                     onLiveClassTap: () {
//                                       HapticFeedback.lightImpact();
//                                       widget.videoController.pause();
//                                       navigateToRoute(context, LiveLandingPageView());
//                                     },
//                                     sendFunc: () {
//                                       HapticFeedback.lightImpact();
//                                       showModalBottomSheet(
//                                         // useSafeArea: true
//                                         // barrierColor: Colors.white,
//                                         isScrollControlled: false,
//                                         isDismissible: true,
//                                         useRootNavigator: true,
//                                         backgroundColor: Colors.white,
//                                         context: context,
//                                         builder: (context) => Container(
//                                             padding: EdgeInsets.only(bottom: 24),
//                                             constraints: BoxConstraints(
//                                               maxHeight: MediaQuery.of(context).size.height * .85,
//                                               // minHeight: MediaQuery.of(context).size.height * .10,
//                                             ),
//                                             child: SendWidget(
//                                               item: widget.feed,
//                                             )), //FeedPostSetModel
//                                       );
//                                     },
//                                     pause: () {
//                                       widget.videoController.pause();
//                                     },
//                                     play: () {
//                                       widget.videoController.play();
//                                     },
//                                     toggleVisibilityFunc: () {
//                                       logger.d('toggleVisibilityFunc from content_screen_feed');
//                                     },
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                           check == false
//                               ? const SizedBox()
//                               : BackdropFilter(
//                                   filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
//                                   child: Container(
//                                     color: Colors.black.withOpacity(0.3),
//                                   )),
//                           _topButtons(context),

//                           //  Positioned(
//                           //   bottom: 100,
//                           //   right: 100,
//                           //   child: Text("This is FEED Video's duration ${_duration == null ? "" : "${_duration}"}")),

//                           Visibility(
//                             visible: _duration == null
//                                 ? false
//                                 : _duration! <= 29
//                                     ? false
//                                     : true,
//                             child: Positioned(
//                                 bottom: -2,
//                                 // alignment: Alignment.bottomCenter,
//                                 child:
//                                     //  (widget.videoController.isVideoInitialized() ?? false)
//                                     //     ?
//                                     Container(
//                                   height: 6,
//                                   child: SmoothVideoProgress(
//                                     controller: widget.videoController,
//                                   ),
//                                 )
//                                 //  Container(
//                                 //     height: 6,
//                                 //     child: SmoothVideoProgress(
//                                 //       controller: widget.videoController,
//                                 //       builder: (context, position, duration, child) => SliderTheme(
//                                 //         data: SliderTheme.of(context).copyWith(
//                                 //             overlayShape: SliderComponentShape.noOverlay, thumbColor: Colors.transparent, thumbShape: RoundSliderThumbShape(enabledThumbRadius: 0.0)),
//                                 //         child: Container(
//                                 //           width: MediaQuery.sizeOf(context).width,
//                                 //           child: Column(
//                                 //             children: [
//                                 //               Slider(
//                                 //                 thumbColor: Colors.white,
//                                 //                 onChanged: (value) {
//                                 //                   widget.videoController.seekTo(Duration(milliseconds: value.toInt()));
//                                 //                 },
//                                 //                 value: position.inMilliseconds.toDouble(),
//                                 //                 min: 0,
//                                 //                 max: duration.inMilliseconds.toDouble(),
//                                 //                 activeColor: Colors.transparent,
//                                 //                 inactiveColor: Colors.transparent,
//                                 //               ),
//                                 //               Container(
//                                 //                 height: 2,
//                                 //                 child: Center(
//                                 //                   child: Slider(
//                                 //                     thumbColor: Colors.white,
//                                 //                     onChanged: (value) {
//                                 //                       widget.videoController.seekTo(Duration(milliseconds: value.toInt()));
//                                 //                     },
//                                 //                     value: position.inMilliseconds.toDouble(),
//                                 //                     min: 0,
//                                 //                     max: duration.inMilliseconds.toDouble(),
//                                 //                     activeColor: Colors.white.withOpacity(0.5),
//                                 //                     inactiveColor: Colors.black,
//                                 //                   ),
//                                 //                 ),
//                                 //               ),
//                                 //             ],
//                                 //           ),
//                                 //         ),
//                                 //       ),
//                                 //     ),
//                                 //   )
//                                 // : VideoProgressIndicator(
//                                 //     widget.videoController,
//                                 //     colors: VideoProgressColors(playedColor: Colors.white.withOpacity(0.5), backgroundColor: Colors.black),
//                                 //     allowScrubbing: false,
//                                 //     padding: EdgeInsets.only(bottom: 0),
//                                 //   )
//                                 ),
//                           ),
//                         ],
//                       )
//                       // PageView.builder(
//                       //     scrollDirection: Axis.vertical,
//                       //     controller: _controller,
//                       //     physics: NeverScrollableScrollPhysics(),
//                       //     //AlwaysScrollableScrollPhysics(),
//                       //     // itemCount: contentMockData.length,       widget.videoController.setLooping(true);

//                       //     itemCount: 1,
//                       //     onPageChanged: (index) async {
//                       //       // var widget.feed = newgallery![index].photos[0];
//                       //       // await widget.videoController.dispose();
//                       //       // playVideo(contentMockData[index % 5]['videoLink']);
//                       //       // playVideo(widget.feed.url);
//                       //     },
//                       //     itemBuilder: (context, index) {
//                       //       var value = newgallery![index].photos[0].mediaType;
//                       //       var widget.feed = newgallery![index];
//                       //       final comments = ref.watch(postCommentsProvider(widget.feed.id));
//                       //       return value == "VIDEO"
//                       //           ?

//                       //           : SizedBox.shrink();
//                       //     })
//                       ,
//                       Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 56.0, horizontal: 5),
//                         child: InkWell(
//                           onTap: () {
//                             if (wasPreviouslyMuted) {
//                               widget.videoController.setVolume(0);
//                             }
//                             ref.read(inContentView.notifier).state = false;
//                             ref.read(inContentScreen.notifier).state = false;
//                             Navigator.pop(context);
//                           },
//                           child: CircleAvatar(
//                             radius: 20,
//                             backgroundColor: Colors.black38,
//                             child: VWidgetsBackButton(
//                               onTap: () {
//                                 if (wasPreviouslyMuted) {
//                                   widget.videoController.setVolume(0);
//                                 }
//                                 ref.read(inContentView.notifier).state = false;
//                                 ref.read(inContentScreen.notifier).state = false;
//                                 Navigator.pop(context);
//                               },
//                               buttonColor: VmodelColors.white,
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),




















//               );
//             }),
//           )













//           ),
//     );
//   }

//   void _scaleVideo() {
//     _shrinkVideo = !_shrinkVideo;
//     _shrinkFactor = _shrinkVideo ? 3.5 : 1;
//     setState(() {});
//   }

//   Widget _topButtons(BuildContext context) {
//     return Consumer(
//       builder: (BuildContext context, WidgetRef ref, Widget? child) {
//         return SafeArea(
//           child: Padding(
//             // padding: const EdgeInsets.fromLTRB(10, 25, 15, 20),
//             padding: const EdgeInsets.fromLTRB(0, 05, 8, 20),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [














//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     // VWidgetsBackButton(
//                     //   buttonColor: VmodelColors.white,
//                     // ),
//                     addHorizontalSpacing(16),


































































































//                   ],
//                 ),
//                 const SizedBox(
//                   height: 30,
//                 ),
//                 searching
//                     ? text.isEmpty
//                         ? const PopularSearch()
//                         : text.toLowerCase() == "content"
//                             ? const CurrentSearch()
//                             : const NoSearchResultFound()
//                     : const SizedBox()
//               ],
//             ),
//           ),
//         );
//       },
//       // child: ,
//     );
//   }




















































