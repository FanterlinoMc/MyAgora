// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';

// import '../../feed/model/feed_model.dart';
// import '../widget/fast_video_scroll_physics.dart';

// /// A reusable, stateless content view UI component.
// ///
// /// This widget is decoupled from business logic and accepts all state and actions as parameters.
// ///
// /// Example Riverpod integration:
// /// ```dart
// /// final videosProvider = FutureProvider<List<FeedPostSetModel>>((ref) async { ... });
// ///
// /// ProviderWidget<List<FeedPostSetModel>>(
// ///   provider: videosProvider,
// ///   builder: (context, videos) => ContentViewMain(
// ///     videos: videos,
// ///     onFetchMore: () => ref.read(videosProvider.notifier).fetchMore(),
// ///     // ...other callbacks
// ///   ),
// /// )
// /// ```
// class ContentViewMain extends StatelessWidget {
//   final List<FeedPostSetModel> videos;
//   final Widget Function(
//     FeedPostSetModel video,
//     int index,
//     double width,
//     double height,
//   ) videoBuilder;
//   final VoidCallback? onFetchMore;
//   final Widget? loading;
//   final Widget Function(Object error)? error;
//   final ScrollPhysics? physics;
//   final Color backgroundColor;

//   const ContentViewMain({
//     super.key,
//     required this.videos,
//     required this.videoBuilder,
//     this.onFetchMore,
//     this.loading,
//     this.error,
//     this.physics,
//     this.backgroundColor = Colors.black,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final PageController controller = PageController();
//     return GestureDetector(
//       onTap: () => FocusScope.of(context).unfocus(),
//       child: Scaffold(
//         backgroundColor: backgroundColor,
//         body: LayoutBuilder(
//           builder: (context, constraints) {
//             return NotificationListener<ScrollNotification>(
//               onNotification: (notification) {
//                 if (notification.metrics.pixels >=
//                         notification.metrics.maxScrollExtent * 0.6 &&
//                     onFetchMore != null) {
//                   onFetchMore!();
//                 }
//                 return false;
//               },
//               child: PageView.builder(
//                 scrollDirection: Axis.vertical,
//                 controller: controller,
//                 physics: physics ?? const AlwaysScrollableScrollPhysics(),
//                 itemCount: videos.length,
//                 itemBuilder: (context, index) {
//                   final video = videos[index];
//                   return videoBuilder(
//                     video,
//                     index,
//                     constraints.maxWidth,
//                     constraints.maxHeight,
//                   );
//                 },
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
