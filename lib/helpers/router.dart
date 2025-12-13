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
import '../systems/coffee_shops/create_tables.dart';
import '../systems/coffee_shops/manage_tables.dart';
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

final GoRouter clowdRouter = GoRouter(
    observers: [SeoNavigatorObserver()],
    initialLocation: '/',
    routes: <GoRoute>[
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            child: AddProduct(storeInfo: state.extra),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
              storeInfo: state.error,
            ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
        path: '/ProductType',
        name: 'ProductType',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            // transitionDuration: Duration(milliseconds: 100),
            child: const ProductType(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
          return CustomTransitionPage(
            key: state.pageKey,
            child: const CreateTables(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
            child: const ManageTables(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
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
    ]);
