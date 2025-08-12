// // filepath: f:\Projects\GitHub\clowdstores\lib\ui\pages\profile\profile_page.dart
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import '../../helpers/app_logger.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';
// import 'package:responsive_framework/responsive_framework.dart';
// import 'package:url_launcher/url_launcher.dart';

// import '../../../../Widgets/Froms/add_business_from.dart';
// import '../../../../Widgets/adaptive_appbar.dart';
// import '../../../../Widgets/button.dart';
// import '../../../../Widgets/text_styles.dart';
// import '../../../../helpers/change_notifiiers.dart';
// import '../../../../helpers/streams_providers.dart';
// import '../../../../providers/cache_provider.dart';
// import '../../../../providers/deep_link.dart';
// import '../product_row.dart';
// import '../profile_textrow.dart';
// import '../widgets/profile_image.dart';

// class ProfileState extends StatelessWidget {
//   const ProfileState({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return LayoutBuilder(
//       builder: (context, constraints) {
//         final size = MediaQuery.of(context).size;

//         return Scaffold(
//           backgroundColor: Colors.white,
//           body: Consumer(
//             builder: (context, ref, child) {
//               final store = ref.watch(getStore);

//               return store.when(
//                 data: (QuerySnapshot value) {
//                   if (value.docs.isEmpty) {
//                     return const AddBusiness();
//                   }

//                   final storeData = value.docs[0];
//                   return CustomScrollView(
//                     //  physics: const AlwaysScrollingScrollPhysics(),
//                     slivers: [
//                       AdaptiveSliverAppBar(
//                         title: Text(storeData['businessName'] ?? ''),
//                       ),
//                       SliverToBoxAdapter(
//                         child: Padding(
//                           padding: EdgeInsets.symmetric(
//                             horizontal: ResponsiveValue(
//                               context,
//                               defaultValue: 20.0,
//                               conditionalValues: [
//                                 const Condition.largerThan(
//                                   name: TABLET,
//                                   value: 40.0,
//                                 ),
//                               ],
//                             ).value,
//                           ),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               ProfileImage(
//                                 imageUrl: storeData['photoUrl'] ?? '',
//                                 screenSize: size,
//                               ),
//                               const SizedBox(height: 13),
//                               TextProRow(searchInfo: storeData),
//                               const SizedBox(height: 10),
//                               ProductRow(),
//                               _buildAboutSection(context, storeData, ref),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   );
//                 },
//                 loading: () => const Center(child: CircularProgressIndicator()),
//                 error: (error, stackTrace) => _buildErrorWidget(ref),
//               );
//             },
//           ),
//         );
//       },
//     );
//   }

//   Widget _buildAboutSection(
//     BuildContext context,
//     DocumentSnapshot storeData,
//     WidgetRef ref,
//   ) {
//     final cacheRoute = ref.read(cacheState);
//     final clowdLinks = ref.read(clowdLink);

//     return Padding(
//       padding: const EdgeInsets.all(10.0),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text('About', style: headingLarge),
//           const SizedBox(height: 5),
//           Text(storeData['categories'] ?? '', style: textStyle),
//           const SizedBox(height: 5),
//           Text(storeData['city'] ?? '', style: textStyle),
//           const SizedBox(height: 5),
//           _buildWebLink(storeData['webAddress'] ?? ''),
//           const SizedBox(height: 10),
//           _buildActionButtons(context, storeData, cacheRoute, clowdLinks),
//         ],
//       ),
//     );
//   }

//   Widget _buildWebLink(String webAddress) {
//     if (webAddress.isEmpty) return const SizedBox.shrink();

//     return InkWell(
//       focusColor: Colors.blue,
//       child: Text(webAddress, style: bodyLarge),
//       onTap: () => launchUrl(Uri.parse('https://$webAddress')),
//     );
//   }

//   Widget _buildActionButtons(
//     BuildContext context,
//     DocumentSnapshot storeData,
//     CacheProvider cacheRoute,
//     ClowdLink clowdLinks,
//   ) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.center,
//       children: [
//         CloudButton(
//             name: 'Dashboard',
//             onPressed: () {
//               _handleDashboardNavigation(context, storeData, cacheRoute);
//               AppLogger.debug(
//                   ';;;;;;;;;;;;;;;;;;;;;;;;;Dashboard pressed with store data;;;;;;;;;;;;;;;;;;;;;: $storeData');
//             }),
//         if (!kIsWeb) ...[
//           const SizedBox(width: 10),
//           FloatingActionButton(
//             onPressed: () => _handleSharePress(storeData, clowdLinks),
//             child: const Icon(Icons.share_sharp),
//           ),
//         ],
//       ],
//     );
//   }

//   Widget _buildErrorWidget(WidgetRef ref) {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
//           const SizedBox(height: 16),
//           Text('Error loading profile', style: headingMedium),
//           TextButton(
//             onPressed: () => ref.refresh(getStore),
//             child: const Text('Try Again'),
//           ),
//         ],
//       ),
//     );
//   }

//   void _handleDashboardNavigation(
//     BuildContext context,
//     DocumentSnapshot storeData,
//     CacheProvider cacheRoute,
//   ) {
//     cacheRoute
//       ..chanagePhotoUrl(storeData['photoUrl'] ?? '')
//       ..chanagecity(storeData['city'] ?? '')
//       ..chanageRouterId(storeData['categories'] ?? '')
//       ..chanageName(storeData['businessName'] ?? '')
//       ..chanageLat(storeData['latitude'] ?? 0.0)
//       ..chanageLng(storeData['longitude'] ?? 0.0)
//       ..routeSates();

//     if (context.mounted) {
       // context.push('/dashboard', extra: storeData);
    // }
//     AppLogger.debug('Navigating to dashboard with store data: $storeData');
//   }

//   void _handleSharePress(DocumentSnapshot storeData, ClowdLink clowdLink) {
//     clowdLink
//       ..changeUserId(storeData['userId'] ?? '')
//       ..changeDescription(storeData['categories'] ?? '')
//       ..changeImage(storeData['photoUrl'] ?? '')
//       ..changeTitle(storeData['businessName'] ?? '')
//       ..createStoreLink();
//   }
// }








