import 'package:clowdstores/Widgets/Froms/post_from.dart';
import 'package:clowdstores/ui/store/dash_bord.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/Froms/add_business_from.dart';
import '../Widgets/Froms/edit_product_fileds.dart';
import '../Widgets/Froms/edit_store.dart';
import '../Widgets/Froms/product.dart';
import '../Widgets/Froms/product_type.dart';
import '../Widgets/Froms/sign_in_page.dart';
import '../Widgets/Froms/user_from.dart';
import '../Widgets/navigation_bar.dart';
import '../Widgets/tab.dart';
import '../helpers/change_notifiiers.dart';
import '../systems/analytics_dashboard.dart';
import '../systems/cart_screen_v2.dart';
import '../systems/edit_table_v2.dart';
import '../systems/menue_screens.dart';
import '../systems/table_management_grid.dart';
import '../systems/table_models.dart';
import '../systems/table_page_v2.dart';
import '../ui/categroise/categroise.dart';
import '../ui/checkout/checkout.dart';
import '../ui/pages/StoerViews/peowfile_view.dart';
import '../ui/pages/User/cart.dart';
import '../ui/pages/User/favorite.dart';
import '../ui/pages/User/orders.dart';
import '../ui/pages/User/settings_page.dart';
import '../ui/pages/User/user_profile.dart';
import '../ui/pages/chat_list.dart';
import '../ui/pages/chat_screen.dart';
import '../ui/pages/more.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/pages/notification_test_page.dart';
import '../ui/pages/notifications_page.dart';
import '../ui/pages/profile/profile_page.dart';
import '../ui/pages/review_page.dart';
import '../ui/pages/search_page.dart';
import '../ui/pages/welcome_page.dart';
import '../ui/store/order_detail.dart';
import '../ui/store/orders.dart';
import '../ui/store/products/detail_page.dart';
import '../ui/store/products/edit_product.dart';
import '../ui/store/products/product_view.dart';
import 'privacy_policy.dart';
import 'seo_meta.dart';
import 'splash_screen.dart';
import 'streams_providers.dart';

// Optimized transition builder to reduce performance overhead
Widget _buildOptimizedTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  // Use simpler transitions for mobile to improve performance
  if (!kIsWeb) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }

  // Use more complex transitions for web
  return ScaleTransition(
    alignment: Alignment.bottomCenter,
    scale: animation,
    child: FadeTransition(
      opacity: animation,
      child: child,
    ),
  );
}

class SeoNavigatorObserver extends NavigatorObserver {
  void _updateForUri(Uri uri) {
    // Only run SEO updates on web platform
    if (!kIsWeb) return;

    final path = uri.path;
    final isHome = path == '/' || path.isEmpty;
    final title = isHome
        ? 'CloudeStores – قارن أسعار الأزياء المحلية في مصر'
        : 'CloudeStores – ${path.replaceAll('/', ' ').trim()}';

    // Batch SEO updates to reduce DOM manipulation
    SeoMetaHelper.setTitle(title);
    SeoMetaHelper.setMeta(
      name: 'description',
      content:
          'اكتشف أفضل العروض من العلامات والمتاجر المصرية. قارن الأسعار بسهولة في القاهرة والإسكندرية وباقي المحافظات.',
    );
    SeoMetaHelper.setProperty(property: 'og:title', content: title);
    SeoMetaHelper.setProperty(property: 'og:url', content: uri.toString());
    SeoMetaHelper.setCanonical(uri.toString());

    if (isHome) {
      SeoMetaHelper.setJsonLd('website', {
        '@context': 'https://schema.org',
        '@type': 'WebSite',
        'name': 'CloudeStores',
        'url': uri.origin,
        'potentialAction': {
          '@type': 'SearchAction',
          'target': '${uri.origin}/SearchScreen?q={search_term_string}',
          'query-input': 'required name=search_term_string'
        }
      });
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _updateForUri(Uri.base);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _updateForUri(Uri.base);
  }
}

final GoRouter clowdRouter = GoRouter(observers: [
  SeoNavigatorObserver()
], routes: <GoRoute>[
  GoRoute(
    path: '/',
    builder: (BuildContext context, GoRouterState state) {
      return kIsWeb ? const MyTab() : const MyCustomSplashScreen();
    },
  ),
  GoRoute(
    path: '/chatPage',
    name: 'chatPage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey('chatPage_${state.uri}'),
        child: ChatPage(messages: state.extra as String),
        transitionsBuilder: _buildOptimizedTransition,
      );
    },
  ),
  GoRoute(
    path: '/Profile',
    name: 'Profile',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey('Profile_${state.uri}'),
        child: Consumer(
          builder: (context, ref, _) {
            final storeData = ref.watch(getStore);
            return storeData.when(
              data: (data) => StoreProfile(
                  // storeData: data as QuerySnapshot<Map<String, dynamic>>),
                  ),
              loading: () => const Scaffold(
                  body: Center(child: CircularProgressIndicator())),
              error: (_, __) => const Scaffold(
                  body: Center(child: Text('Error loading profile'))),
            );
          },
        ),
        transitionsBuilder: _buildOptimizedTransition,
      );
    },
  ),
  GoRoute(
    path: '/CartPage',
    name: 'CartPage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const CartPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/FreeUser',
    name: 'FreeUser',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const UserProfile(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/ChatList',
    name: 'ChatList',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: ChatList(senderInfo: state.extra),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
    builder: (BuildContext context, GoRouterState state) {
      return ChatList(
        senderInfo: state.extra,
      );
    },
  ),
  // GoRoute(
  // path: '/Home',
  // name: 'Home',
  // pageBuilder: (context, state) {
  // return CustomTransitionPage(
  // key: state.pageKey,
  //  transitionDuration: Duration(milliseconds: 100),
  // child: const ReelsFeedScreen(),
  // transitionsBuilder: (context, animation, secondaryAnimation, child) {
  // Change the opacity of the screen using a Curve based on the the animation's
  // value
  // return ScaleTransition(
  // alignment: Alignment.bottomCenter,
  // scale: animation,
  // child: FadeTransition(
  // opacity: animation,
  // child: child,
  // ),
  // );
  // },
  // );
  // },
  // ),
  GoRoute(
    path: '/Moer',
    name: 'Moer',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const More(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/NearMe',
    name: 'NearMe',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const NearMePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/ReviewPage',
    name: 'ReviewPage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: ReviewPage(
          storeInfo: state.extra,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/SearchScreen',
    name: 'SearchScreen',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const SearchScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/OpeningView',
    name: 'OpeningView',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const WelcomePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/DetaliPage',
    name: 'DetaliPage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const DetailPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  // Direct product deep-link route so browser/shared URLs can open details
  GoRoute(
    path: '/product/:productId',
    name: 'product_direct',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: Consumer(builder: (context, ref, _) {
          // Pass parameters directly from route state instead of using cache
          final productId = state.pathParameters['productId'] ?? '';
          final storeId = state.uri.queryParameters['storeId'];
          // Return DetailPage with parameters passed directly
          return DetailPage(
            productId: productId,
            storeId: storeId,
          );
        }),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  // GoRoute(
  //   path: '/UserState',
  //   name: 'UserState',
  //   pageBuilder: (context, state) {
  //     return CustomTransitionPage(
  //       key: state.pageKey,
  // transitionDuration: Duration(milliseconds: 100),
  //       child: UserState(),
  //       transitionsBuilder: (context, animation, secondaryAnimation, child) {
  //         // Change the opacity of the screen using a Curve based on the the animation's
  //         // value
  //         return ScaleTransition(
  //           alignment: Alignment.bottomCenter,
  //           scale: animation,
  //           child: FadeTransition(
  //             opacity: animation,
  //             child: child,
  //           ),
  //         );
  //       },
  //     );
  //   },
  // ),
  GoRoute(
    path: '/SignInPage',
    name: 'SgingInPage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const SignInPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/UserLogIn',
    name: 'UserLogIn',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const UserLogIn(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/AddBusiness',
    name: 'AddBusiness',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const AddBusiness(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/NaviBar',
    name: 'NaviBar',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const NaviBar(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/Categories',
    name: 'Categories',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const Categories(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/OrderPage',
    name: 'OrderPage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const OrderPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/OrderDetail',
    name: 'OrderDetail',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: OrderDetailPage(orderId: state.extra as String?),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/AddProduct',
    name: 'AddProduct',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: AddProduct(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/EditProductFields',
    name: 'EditProductFields',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const EditProductFields(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/ProductView',
    name: 'ProductView',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const ProductView(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/DashBrod',
    name: 'DashBrod',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: DashBrod(
          storeInfo: state.extra,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/ProfileView',
    name: 'ProfileView',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: ProfileView(
            // storeIdProfile: state.name,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  // Direct profile deep-link route so browser/shared URLs can open profiles
  GoRoute(
    path: '/profile/:userId',
    name: 'profile_direct',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: Consumer(builder: (context, ref, _) {
          final cache = ref.read(cacheState);
          final userId = state.pathParameters['userId'] ?? '';
          if (userId.isNotEmpty) {
            cache.chanageRandomString(userId);
            cache.chanageUserId(userId);
          }
          return ProfileView();
        }),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/ProductType',
    name: 'ProductType',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const ProductType(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/Privacy',
    name: 'Privacy',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const Privacy(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/AddPost',
    name: 'AddPost',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const AddPost(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/CheckOut',
    name: 'CheckOut',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const CheckOut(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/UserOrders',
    name: 'UserOrders',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const UserOrders(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/EditProduct',
    name: 'EditProduct',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: const EditProduct(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/EditStore',
    name: 'EditStore',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: EditStore(
          storeInfo: state.extra,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/Notifications',
    name: 'Notifications',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        // transitionDuration: Duration(milliseconds: 100),
        child: NotificationsPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Change the opacity of the screen using a Curve based on the the animation's
          // value
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/NotificationTest',
    name: 'NotificationTest',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: const NotificationTestPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/FavoritePage',
    name: 'FavoritePage',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: const FavoritePage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/Settings',
    name: 'Settings',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: const SettingsPage(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/CreateTables',
    name: 'CreateTables',
    pageBuilder: (context, state) {
      // Extract table from extra if editing
      final table = state.extra is CoffeeShopTable
          ? state.extra as CoffeeShopTable
          : null;
      return CustomTransitionPage(
        key: state.pageKey,
        child: EditTableV2(existingTable: table),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/ManageTables',
    name: 'ManageTables',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: state.pageKey,
        child: const ManageTablesV2(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/table/:tableId',
    name: 'table',
    pageBuilder: (context, state) {
      final tableId = state.pathParameters['tableId'] ?? '';
      final storeId = state.uri.queryParameters['storeId'] ?? '';
      return CustomTransitionPage(
        key: state.pageKey,
        child: TablePageV2(
          tableId: tableId,
          storeId: storeId,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/cloudehub/menu',
    name: 'cloudehub_menu',
    pageBuilder: (context, state) {
      // Get parameters from URL query params first, then from extra
      final tableId = state.uri.queryParameters['tableId'] ??
          (state.extra as Map<String, dynamic>?)?['tableId'] as String? ??
          '';
      final storeId = state.uri.queryParameters['storeId'] ??
          (state.extra as Map<String, dynamic>?)?['storeId'] as String? ??
          '';
      final orderId =
          (state.extra as Map<String, dynamic>?)?['orderId'] as String?;
      final qrToken = state.uri.queryParameters['qr'] ??
          (state.extra as Map<String, dynamic>?)?['qr'] as String?;
      return CustomTransitionPage(
        key: state.pageKey,
        child: MenuScreenV2(
          tableId: tableId,
          storeId: storeId,
          orderId: orderId,
          qrToken: qrToken,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  // TODO: Implement CashierDashboard when available
  GoRoute(
    path: '/AnalyticsDashboard',
    name: 'AnalyticsDashboard',
    pageBuilder: (context, state) {
      final storeId = state.extra is String
          ? state.extra as String
          : state.uri.queryParameters['storeId'] ?? '';
      if (storeId.isEmpty) {
        return CustomTransitionPage(
          key: state.pageKey,
          child: Scaffold(
            appBar: AppBar(title: const Text('Analytics Dashboard')),
            body: const Center(
              child: Text('Store ID not found. Please log in again.'),
            ),
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return ScaleTransition(
              alignment: Alignment.bottomCenter,
              scale: animation,
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
        );
      }
      return CustomTransitionPage(
        key: state.pageKey,
        child: AnalyticsDashboard(storeId: storeId),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  GoRoute(
    path: '/cloudehub/cart',
    name: 'cloudehub_cart',
    pageBuilder: (context, state) {
      // Get parameters from URL query params first, then from extra
      final tableId = state.uri.queryParameters['tableId'] ??
          (state.extra as Map<String, dynamic>?)?['tableId'] as String? ??
          '';
      final storeId = state.uri.queryParameters['storeId'] ??
          (state.extra as Map<String, dynamic>?)?['storeId'] as String? ??
          '';
      return CustomTransitionPage(
        key: state.pageKey,
        child: CartScreenV2(
          tableId: tableId,
          storeId: storeId,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return ScaleTransition(
            alignment: Alignment.bottomCenter,
            scale: animation,
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
      );
    },
  ),
  // TODO: Implement MenuManagementScreen when available
  // GoRoute(
  //   path: '/cloudehub/admin/menu',
  //   name: 'cloudehub_admin_menu',
  //   pageBuilder: (context, state) {
  //     final storeId = state.uri.queryParameters['storeId'] ?? '';
  //     return CustomTransitionPage(
  //       key: state.pageKey,
  //       child: MenuManagementScreen(storeId: storeId),
  //       transitionsBuilder: (context, animation, secondaryAnimation, child) {
  //         return ScaleTransition(
  //           alignment: Alignment.bottomCenter,
  //           scale: animation,
  //           child: FadeTransition(
  //             opacity: animation,
  //             child: child,
  //           ),
  //         );
  //       },
  //     );
  //   },
  // ),
]);

// Normalize a location string and navigate using the app's main router.
// Accepts either a path (e.g. `/product/123`) or a full absolute URL
// (`https://cloudestores.com/product/123?storeId=...`). If an absolute
// URL is provided it is converted to a path+query form before calling
// `clowdRouter.go(...)` so GoRouter will match the existing app routes.
String normalizeLocation(String location) {
  try {
    final uri = Uri.parse(location);
    // If the parsed URI has a scheme (http/https) treat it as absolute.
    if (uri.scheme.isNotEmpty) {
      final normalized = Uri(
          path: uri.path,
          queryParameters:
              uri.queryParameters.isEmpty ? null : uri.queryParameters);
      return normalized.toString();
    }
  } catch (_) {
    // ignore parse errors and fall back to original string
  }
  return location;
}

void clowdGo(String location) => clowdRouter.go(normalizeLocation(location));
