// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';

// import '../helpers/change_notifiiers.dart';

// class LikeButton extends StatelessWidget {
//   const LikeButton({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return Consumer(builder: (context, ref, child) {
//       final likeProviders = ref.watch(likeProvider.notifier);
//       final likeProviders = ref.watch(likeProvider.notifier);
//       return IconButton(
//         icon: Icon(
//           Icons.favorite,
//           color: likeProviders.isLiked ? Colors.red : Colors.grey,
//         ),
//         onPressed: () {
//           likeProviders.toggleLike();
//         },
//       );
//     });
//   }
// }
