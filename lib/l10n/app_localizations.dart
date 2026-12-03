// Generated localization file
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class AppLocalizations {
  static const delegate = _AppLocalizationsDelegate();
  String deviceLanguage = ui.PlatformDispatcher.instance.locale.languageCode;

  AppLocalizations(this.deviceLanguage);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static final _localizedValues = {
    'en': {
      'welcomeTitle': 'Welcome to MyAgora',
      'welcomeSubtitle1': 'Discover. Compare. Order smarter.',
      'welcomeSubtitle2':
          'Find useful products faster, explore nearby stores, and shop with less friction.',
      'signInIntroBody':
          'Sign in to unlock discovery feeds, favorites, order history, and a profile that makes the app more useful every time you return.',
      'signInFeatureDiscover': 'Discover local finds',
      'signInFeatureSave': 'Save what matters',
      'signInFeatureCheckout': 'Checkout with less friction',
      'signInFooter':
          'One sign-in gives you your profile, orders, and personalized discovery across MyAgora.',
      // Sign-in, rebuilt on the shared onboarding frame (no spec screen; it
      // extends 2i/4h). Authentication is Google OAuth and nothing else, so
      // nothing here offers or implies a second way in. Each line names a
      // surface that ships: 2f's order ladder, 2c/2d's reviews, 2a's
      // Following tab. No line claims a review moves the ranking — nothing
      // writes ranking scores in production, which is the same reason 4h's
      // `roleValueHeadline` does not say "live".
      'signInWhyBody':
          'Sign in to place orders and write reviews.',
      'signInCanOrder':
          'Place an order and follow it from confirmed to delivered.',
      'signInCanReview':
          "Write a review that sits on the store's page under your name.",
      'signInCanFollow': 'Follow a store and its posts arrive in your feed.',
      'signInGoogleOnlyNote':
          'Google is the only way in, so there is no password to create or remember.',
      'privacyPolicy': 'Privacy Policy',
      'openingGoogleSignIn': 'Opening Google sign-in...',
      'googleSignInOpenFailed':
          'Could not open Google sign-in. Please check your connection and try again.',
      'customer': 'Customer',
      'customerDesc': 'Shop, explore offers, and checkout faster.',
      'storeOwner': 'Store Owner',
      'storeOwnerDesc':
          'List products, manage orders, and reach more customers.',
      'choose': 'Choose',
      'welcomeSignUp': 'Welcome to MyAgora',
      'loginAsCustomer': 'Logging in as customer...',
      'loginAsStore': 'Logging in as store owner...',
      'customerButton': 'Customer',
      'storeOwnerButton': 'Store Owner',
      'shopSmart': 'Shop Smart, Shop Local',
      'signUpWithGoogle': 'Sign up with Google',
      'addProduct': 'Add Product',
      'editProduct': 'Edit Product',
      'productName': 'Product Name',
      'productDescription': 'Product Description',
      'enterDescription': 'Enter Description',
      'price': 'Price',
      'enterPrice': 'Enter Price',
      'quantity': 'Quantity',
      'enterQuantity': 'Enter Quantity',
      'createOffer': 'Create Offer',
      'offerDetails': 'Offer Details',
      'describeOfferHint': 'Describe your offer (e.g., 20% off)',
      'remove': 'Remove',
      'productSavedSuccessfully': 'Product saved successfully!',
      'visitStore': 'Visit Store',
      'addToCart': 'Add to Cart',
      'checkout': 'Checkout',
      'savingProduct': 'Saving Product...',
      'fillFields': 'Please fill in all fields',
      'businessPhone': 'Business Phone',
      'businessName': 'Business Name',
      'enterbusinessdetails': 'Enter your business details',
      'enterPhone': 'Enter Phone',
      'businessAddress': 'Business Address',
      'enterAddress': 'Enter Address',
      'city': 'City',
      'enterCity': 'Enter City',
      'workingHours': 'Working Hours',
      'enterHours': 'Example: 9:00 AM - 5:00 PM',
      'webAddress': 'Web Address',
      'enterWeb': 'Enter Web',
      'more': 'More',
      'categories': 'Categories',
      'activeLife': 'Active Life',
      'artEntertainment': 'Art & Entertainment',
      'beautySpas': 'Beauty & Spas',
      'fashion': 'Fashion',
      'techStores': 'Tech Stores',
      'pets': 'Pets',
      'cinema': 'Cinema',
      'hotAndNew': 'Hot & New',
      'healthMedical': 'Health & Medical',
      'homeRepair': 'Home & Repair',
      'hotelTravel': 'Hotel & Travel',
      'localFlavor': 'Local Flavor',
      'restaurant': 'Restaurant',
      'eventPlanning': 'Event Planning',
      'orders': 'Orders',
      'myOrder': 'My Order',
      'cart': 'Cart',
      'favorite': 'Favorite',
      'chats': 'Chats',
      'chatList': 'Chat List',
      'typeMessage': 'Type a message...',
      'noMessages': 'No messages yet',
      'recentActivity': 'Recent Activity',
      'about': 'About',
      'review': 'Review',
      'location': 'Location',
      'trackOrder': 'Track Order',
      'details': 'Details',
      'noStores': 'No stores found',
      'refresh': 'Refresh',
      'dismiss': 'Dismiss',
      'totalAmountTotalAmount':
          'Total Amount: {amount} EGP', // Duplicate but keeping for compatibility
      'welcome': 'Welcome',
      'joinCommunityAndExplore':
          'Join the community and explore the marketplace',
      'continueWithGoogle': 'Continue with Google',
      'defineYourJourney': 'Define Your Journey',
      'selectRoleDescription':
          'Select the role that best describes your goals in MyAgora',
      'becomeAShopper': 'Become a Shopper',
      'igniteYourBusiness': 'Ignite Your Business',
      'shopperDescription':
          'Unlock a world of local products and exclusive deals tailor-made for you.',
      'businessDescription':
          'Take your physical store to the digital frontlines and scale your presence.',
      'personalFeed': 'Personalized Shopping Feed',
      'directChat': 'Direct Chat with Store Owners',
      'nearMeDeals': 'Exclusive "Near Me" Local Deals',
      'secureCheckout': 'Secure & Fast Digital Checkout',
      'zeroCommission': 'Zero-Commission Marketplace',
      'businessAnalytics': 'Advanced Business Analytics',
      'inventoryManagement': 'Inventory & Order Management',
      'instantStoreUrl': 'Instant Store URL (myagoraz.com/you)',
      'continueToProfileSetup': 'Continue to Profile Setup',
      'step1of2': 'Step 1 of 2',
      'step2of2': 'Step 2 of 2',
      'step3of3': 'Step 3 of 3',
      'addPhoto': 'Add Photo',
      'completeProfile': 'Complete Your Profile',
      'skipForNow': 'Skip for Now',
      'saveAndContinue': 'Save & Continue',
      'profileSavedSuccessfully': 'Profile saved successfully!',
      'errorSavingProfile': 'Error Saving Profile',
      'appTitle': 'Agroa',
      'searchHint': 'Search for products, brands, categories...',
      // near_me page specific
      'searchStoresHint': 'Search stores, categories, locations',
      'discoverStores': 'MyAgora Explore',
      'storesAvailableCount': '{count} stores available',
      'loadingStores': 'Loading stores...',
      'errorLoadingStores': 'Error loading stores',
      'open': 'Open',
      'closed': 'Closed',

      'list': 'List',
      'map': 'Map',
      'storesLabel': 'Stores',
      'noStoresShort': 'No stores',
      'noStoresMatchYourSearch': 'No stores match your search',
      'locateMe': 'Locate me',
      'storeProfile': 'Store Profile',
      // enhanced_feed specific
      'commentsComingSoon': 'Comments coming soon',
      'shareComingSoon': 'Share coming soon',
      'liked': 'Liked!',
      'moreOptionsComingSoon': 'More options coming soon',
      'youAreOffline': 'You are offline',
      'offlineConnectMessage': 'Connect to the internet to view videos',
      'retryConnection': 'Retry Connection',
      'backToFeed': 'Back to Feed',
      'loadingOptimizedVideo': 'Loading optimized video...',
      'videoFailedToPlay': 'Video failed to play',
      'originalAudio': 'Original Audio',
      'follow': 'Follow',
      'nearbyStores': 'Nearby Stores',
      'storeDetails': 'Store Details',
      'retry': 'Retry',
      'noNotificationsDescription':
          'You\'ll see notifications here when you receive new orders or messages',
      'noFavoritesYet': 'No favorites yet',
      'allCaughtUp': 'You\'re all caught up!',
      'noNewNotifications': 'No new notifications at the moment',
      'noResultsFound': 'No results found',
      'tryDifferentKeywords': 'Try different keywords or browse all stores',
      'noConversationsYet': 'No conversations yet',
      'startConversationMessage':
          'Start a conversation with a store to ask about their products!',
      'findStores': 'Find Stores',
      'noFeedPostsMessage':
          'Stay tuned! New products and updates will appear here soon.',
      'couldNotLoadPostsMessage': "We couldn't load this store's posts. "
          'Check your connection and try again.',
      'markAllAsRead': 'Mark All as Read',
      'unreadNotification': '1 unread notification',
      'unreadNotifications': '{count} unread notifications',
      'addSomeProductsToGetStarted': 'Add some products to get started!',
      'unreadNotificationCount':
          '{count} unread notifications',
      'date': 'Date: {date}',
      'totalOrders': 'Total Orders: {count}',
      'totalMessages': 'Total Messages: {count}',
      'newOrders': 'New Orders',
      'newMessages': 'New Messages',
      'orderStatusUpdates': 'Order Status Updates',
      'dailySummaries': 'Daily Summaries',
      'readNotifications': 'Read Notifications',
      'addressNotFound': 'Address not found',
      'selectedLocation': 'Selected Location',
      'storeLocation': 'Store Location',
      'noName': 'No Name',
      'noPrice': 'No Price',
      'noDescription': 'No Description',
      'noInfo': 'No Info',
      // ---------------------------------------------------------------------
      // Bilingual sweep, 2026-09-12. Everything below this marker down to the
      // 'egp' key is an English entry for a key that shipped with an Arabic
      // entry, a getter, and no English one — so `_translate` has been handing
      // every English reader '' at these call sites. The `?? 'fallback'` many
      // of those call sites carry never fires: the getter returns a
      // non-nullable String, and '' is not null.
      //
      // Only keys something in lib/ actually renders are filled in here. The
      // unreferenced Arabic-only keys are left exactly as they were; deleting
      // them is a separate decision.
      'error': 'Error',
      'comingSoon': 'Coming soon',
      'editPost': 'Edit post',
      'savePost': 'Save post',
      'deletePost': 'Delete post',
      'done': 'Done',
      'noDataAvailable': 'No data available',
      'signedOutSuccessfully': 'Signed out',
      'noPostsFound': 'No posts found.',
      'noData': 'No data',
      'delete': 'Delete',
      'view': 'View',
      'noAboutInfoAvailable': 'This store has not written an About yet',
      // Cart. `totalItems`/`totalPrice` keep the trailing colon their Arabic
      // side carries, because the call sites put the value in a second Text.
      'productAlreadyInCart': 'This product is already in your cart.',
      'itemRemovedFromCart': 'Item removed from the cart',
      'cartEmpty': 'Your cart is empty',
      'totalItems': 'Total items:',
      'totalPrice': 'Total price:',
      // The notification test page and its buttons. A developer surface, but a
      // reachable one, and it was unreadable in English.
      'notificationTest': 'Notification test',
      // Not the same key as 'notificationTest'. This one is the button label
      // on ui/Notification/test_notification_button.dart; that one titles the
      // page. Both shipped Arabic-only.
      'testNotification': 'Test notification',
      'pleaseLogInToTestNotifications': 'Sign in to test notifications',
      'testNotificationSent': 'Notification sent. Check your device.',
      // {error} is substituted by the call site, not by the getter. Keep it.
      'errorSendingTestNotification':
          'Could not send the notification: {error}',
      'testFCMNotification': 'Test FCM notification',
      'instructions': 'Instructions:',
      'tapAnyTestButton': '1. Tap any test button to send a notification',
      'checkDeviceForNotification': '2. Check your device for the notification',
      'tapNotificationToTestNavigation':
          '3. Tap the notification to test navigation',
      'notificationsSavedToFirestore':
          '4. Notifications are saved to Firestore so they persist',
      'newOrderNotificationSent': 'New order notification sent',
      'newMessageNotificationSent': 'New message notification sent',
      'orderStatusUpdateNotificationSent':
          'Order status update notification sent',
      // ---------------------------------------------------------------------
      // Category display names, English side.
      //
      // Store and product categories are a fixed set — `deliverableCategories`
      // and `inStoreCategories` in lib/core/constants/store_categories.dart,
      // which is also what the store-owner dropdown offers — so the stored
      // value is a known token, not free text, and can carry a translated
      // label safely. `AppLocalizations.categoryLabel` does that lookup; the
      // stored English value is never rewritten, only the label.
      //
      // Every English string here is copied verbatim from the matching
      // `CategoryTheme.title` in lib/ui/pages/explore/category_theme.dart, so
      // wiring a render site through `categoryLabel` leaves English output
      // byte-identical to what ships today.
      //
      // The older categories block near the top of this map ('fashion',
      // 'techStores', 'localFlavor', …) is NOT this block. Its English labels
      // disagree with the CategoryTheme titles ('Home & Repair' vs 'Home
      // Services', 'Local Flavor' vs 'Local & Flavor'), so it cannot be reused
      // without silently changing English rendering. Its Arabic is good and is
      // reused below; the keys themselves are left alone.
      //
      // 'Hotels & Travel' was stored as 'Hoteles & Travel' until
      // 20260918_hotels_travel_and_descriptions.sql; both spellings map here.
      'categoryNameAll': 'All Categories',
      'categoryNameShopping': 'Shopping',
      'categoryNameFashion': 'Fashion',
      'categoryNameTechStores': 'Tech Stores',
      'categoryNameCoffeeShops': 'Coffee Shops',
      'categoryNameLocalFlavor': 'Local & Flavor',
      'categoryNameCinema': 'Cinema',
      'categoryNameArtEntertainment': 'Art & Entertainment',
      'categoryNameEventPlanning': 'Event Planning & Services',
      'categoryNameBeautySpa': 'Beauty & Spa',
      'categoryNameHealthMedical': 'Health & Medical',
      'categoryNameActiveLife': 'Active Life',
      'categoryNameHomeServices': 'Home Services',
      'categoryNameHotelsTravel': 'Hotels & Travel',
      'categoryNamePets': 'Pets',
      // These four are in store_categories.dart but not in
      // `discoverCategoryOrder`, so they have no CategoryTheme to copy from.
      // The English is the stored token itself, which is what renders today.
      'categoryNameGeneral': 'General',
      'categoryNameElectronic': 'Electronic',
      'categoryNameGrocery': 'Grocery',
      'categoryNameRestaurants': 'Restaurants',
      // ---------------------------------------------------------------------
      'egp': 'EGP',
      'missingRequiredChatData': 'Missing required chat data',
      'user': 'User',
      'localNotificationSystemTest': 'Local Notification System Test',
      'loggedInAs': 'Logged in as: {email}',
      'testNewOrderNotification': 'Test New Order Notification',
      'testNewMessageNotification': 'Test New Message Notification',
      'testOrderStatusUpdate': 'Test Order Status Update',
      'testDailySummaryNotification': 'Test Daily Summary Notification',
      'newOrder': 'New Order',
      'orderStatus': 'Order Status',
      'newMessage': 'New Message',
      'dailySummary': 'Daily Summary',
      'welcomeToAgroa': 'Welcome to MyAgora',
      'shopWorldsBestBrands': 'Shop the world\'s best brands',
      'searchForProductsBrandsCategories':
          'Search for products, brands, categories...',
      'enterYourName': 'Enter your name',
      'nameIsRequired': 'Name is required',
      'name': 'Name',
      'pleaseEnterYourName': 'Please enter your name',
      'enterYourPhoneNumber': 'Enter your phone number',
      'enterYourDeliveryAddress': 'Enter your delivery address',
      'enterYourCompleteAddress': 'Enter your complete address',
      'defaultCity': 'Default City',
      'clearAddress': 'Clear Address',
      'useCurrentLocation': 'Use Current Location',
      'pleaseEnterYourAddress': 'Please enter your address',
      'distance': 'Distance',
      'confirmOrder': 'Confirm Order',
      'feed': 'Feed',
      'products': 'Products',
      'dashboard': 'Dashboard',
      'share': 'Share',
      'phoneNumber': 'Phone Number',
      'checkOut': 'CheckOut',
      'confirm': 'Confirm',
      'featured': 'Featured',
      'featuredProduct': 'Featured Product {index}',
      'amazingDealOnTopBrands': 'Amazing deal on top brands!',
      'pleaseCompleteFollowingSteps': 'Please complete the following steps:',
      'productPrice': 'Product Price',
      'deliveryFee': 'Delivery Fee',
      'totalAmount': 'Total Amount',
      'viewAllComments': 'View all {count} comments',
      'timeAgo': '{time} ago',
      'order': 'Order',
      'deliveryTo': 'Delivery to',
      'noOrdersYet': 'No orders yet',
      'cardHolderName': 'Card Holder Name',
      'pleaseEnterCardHolderName': 'Please enter card holder name',
      'cardNumber': 'Card Number',
      'pleaseEnterCardNumber': 'Please enter card number',
      'validUntil': 'Valid Until',
      'pleaseEnterExpiryDate': 'Please enter expiry date',
      'cvc': 'CVC',
      'pleaseEnterCvc': 'Please enter CVC',
      'saveCardDataForFuturePayments': 'Save card data for future payments',
      'personalInformation': 'Personal Information',
      'fullName': 'Full Name',
      'pleaseEnterYourPhoneNumber': 'Please enter your phone number',
      'pleaseEnterYourDeliveryAddress': 'Please enter your delivery address',
      'deliveryAddress': 'Delivery Address',
      'viewOnMap': 'View on Map',
      'confirmedAddress': 'Confirmed Address',
      'estimatedDistance': 'Estimated Distance',
      'active': 'Active',
      // Theme / settings helpers
      'system': 'System',
      'light': 'Light',
      'dark': 'Dark',
      'resetLanguageToDevice': 'Reset Language to Device',
      'reset': 'Reset',
      // duplicates removed (defined above)
      'addProducts': 'Add Products',
      'editProfile': 'Edit Profile',
      'post': 'Post',
      'addPost': 'Add Post',
      'preview': 'Preview',
      'pleaseEnterDescription': 'Please enter a description',
      'pleaseSelectMedia': 'Please select an image or video',
      'postCreatedSuccessfully': 'Post created successfully!',
      'errorCreatingPost': 'Error creating post: {error}',
      'signIn': 'Sign In',
      'manageYourBusinessAndProducts': 'Manage your business and products',
      'discoverAndShopAmazingProducts': 'Discover and shop amazing products',
      'authenticationRequired':
          'Authentication required. Please sign in first.',
      'settingUpCustomerAccount': 'Setting up customer account...',
      'settingUpStoreAccount': 'Setting up store owner account...',
      'welcomeCustomer': 'Welcome! You are now a customer.',
      'welcomeStoreOwner': 'Welcome! You are now a store owner.',
      'errorPrefix': 'Error: ',
      'ok': 'OK',
      'item': 'item',
      'items': 'items',
      'noCheckoutDataFound': 'No checkout data found',
      'pending': 'Pending',
      'unknownStore': 'Unknown Store',
      'deliveryInformation': 'Delivery Information',
      // Missing English translations added
      'loginRequired': 'Login Required',
      'loginMessage': 'Please sign in to continue',
      'cancel': 'Cancel',
      'loginSignUp': 'Login / Sign Up',
      'filters': 'Filters',
      'selectDeliveryLocation': 'Select Delivery Location',
      'noProductsFound': 'No products found',
      'signOut': 'Sign Out',
      'notifications': 'Notifications',
      'dailySummaryTitle': 'Daily Summary',
      'noNotifications': 'No notifications',
      'noNotificationsMessage':
          'You will see notifications here when you receive new orders or messages',
      'allNotificationsMarkedAsRead': 'All notifications marked as read',
      'close': 'Close',
      'notificationSettings': 'Notification Settings',
      // Checkout-related missing translations
      'youHaveAlreadyPlacedOrderForProduct':
          'You have already placed an order for this product.',
      'failedToPlaceOrder': 'Failed to place order. Please try again.',
      'errorPlacingOrder': 'Error placing order. Please try again.',
      // settings page (keys are defined elsewhere to avoid duplicates)
      'gettingCurrentLocation': 'Getting your current location...',
      'locationFound': 'Location found: {address}',
      'failedToGetLocation':
          'Failed to get location. Please enter address manually.',

      'itemsOrder': '{count} order with {itemCount} items',
      'singleItemOrder': '1 order with 1 item',
      'checkOutTitle': 'Checkout',
      'distanceLabel': 'Distance:',
      'deliveryFeeLabel': 'Delivery Fee:',
      'orderPlacedSuccessfullyWithNumber':
          'Order #{orderNumber} placed successfully!',
      'totalAmountEGP': 'Total Amount: {amount} EGP',
      'productPriceLabel': 'Product Price',
      'updateStore': 'Update Store',
      'imageUploadFailed': 'Image upload failed. Please try again.',
      'storeUpdatedSuccessfully': 'Store updated successfully!',
      'noChangesToUpdate': 'No changes to update.',
      'failedToUpdateProduct': 'Failed to update product: {error}',
      'incompleteProductData': 'Incomplete product data!',
      'missingFieldsLabel': 'Missing: {fields}',
      'saveProduct': 'Save Product',
      'notificationTypes': 'Notification Types',
      'noPostsYet': "There's no post yet",
      'tryAgain': 'Try Again',
      //'remove': 'Remove',
      'shoppingFeed': 'MyAgora',
      // Was written when the feed was global and unfiltered. Following is real
      // as of 2026-09-08 (`store_follows`), but the *default* tab is still the
      // global feed, so the wording still describes what "For you" shows.
      'shoppingFeedGuidance':
          'The latest posts from local stores. Explore to discover more.',
      'exploreAction': 'Explore',
      'searchAction': 'Search',
      // ── Feed, spec screen 2a ────────────────────────────────────────────
      'feedTabForYou': 'For you',
      'feedTabFollowing': 'Following',
      'feedTabTopRanked': 'Top ranked',
      'followStore': 'Follow',
      // Button label once the follow exists. Tapping it unfollows, which is
      // why `unfollowStore` below is its accessibility label rather than its
      // visible text.
      'followingStore': 'Following',
      'unfollowStore': 'Unfollow',
      'shopThisPost': 'Shop this post',
      'followingFeedEmpty':
          'Follow a store and its posts land here. Nothing else changes — following is not the same as saving.',
      'followingFeedSignedOut':
          'Sign in to follow stores and give this tab something to show.',
      // ── Feed rails, spec screen 4d (desktop) ────────────────────────────
      // The left rail's second section: the stores this user follows, by name.
      'storesYouFollow': 'Stores you follow',
      'newStoresWorthALook': 'New stores worth a look',
      // Counted from `stores.review_count`, which the reviews trigger keeps
      // current — "so far" because a new store's count is expected to be small,
      // not because the number is provisional.
      'newStoreReviewsSoFar': '{count} reviews so far',
      'openTheBoard': 'Open the board',
      // Inline caption affordances. Lowercase and distinct from `more`, which
      // is a navigation label rendered as "More".
      'captionMore': 'more',
      'captionLess': 'less',
      // Was previously only present in the Arabic map, so English callers of
      // `somethingWentWrong` rendered an empty string.
      'somethingWentWrong': 'Something went wrong',
      'navRanked': 'Ranked',
      'navFeed': 'Feed',
      'navNearMe': 'Near me',
      'navYou': 'You',
      // The web shell's account destination when the reader owns a store. The
      // destination is the same page; only the word changes.
      'navBusiness': 'Business',
      // The owner's header on their own storefront. The account destination
      // lands an owner here, so the page has to say whose shop it is and where
      // the owner's tools went.
      'ownerStorefrontBadge': 'Your store',
      'ownerEditStore': 'Edit store',
      'ownerAccount': 'Account',
      // Was Arabic-only, so it rendered as an empty string in English.
      'loading': 'Loading...',
      'outOfStock': 'Out of stock',
      'onlyNLeft': 'Only {count} left',
      'percentOff': '{percent}% OFF',
      'addedToCart': 'Added to cart',
      'addToWishlist': 'Save for later',
      'removeFromWishlist': 'Remove from saved',
      'wasPrice': 'Was {price}',
      // 'back' existed only in the Arabic map, so English rendered empty.
      'back': 'Back',
      'reviewStepOf': 'Step {current} of {total}',
      'selectARatingToContinue': 'Tap a star to rate this store',
      'ratingPoor': 'Poor',
      'ratingFair': 'Fair',
      'ratingGood': 'Good',
      'ratingVeryGood': 'Very good',
      'ratingExcellent': 'Excellent',
      'ratingStarsLabel': '{count} of 5 stars',
      'editYourReview': 'Edit your review',
      'editingExistingReview':
          'You have already reviewed this store. Submitting will update your existing review.',
      'reviewUpdated': 'Your review was updated',
      'youCannotReviewYourOwnStore': 'You cannot review your own store',
      'reviewTooLong': 'Reviews are limited to {max} characters',
      // Screen 2d. The question the sheet asks on step 2.
      'reviewQuestionStep2': 'What should other shoppers know?',
      'reviewTitleHint': 'Great fit, quick delivery',
      'reviewChangeRating': 'Change',
      // The server formula (`public.ranking_score`, 20260916_live_ranking_trigger)
      // carries the wording term at weight 0 (`ranking_sentiment_weight()`), so
      // wording does not move the score and the copy says so. Change this only
      // in the batch that raises the weight (ranking report 2026-09-16).
      'reviewToneNote':
          'At least 5 characters. Your stars count towards the store\'s '
              'score; your wording does not.',
      'likePost': 'Like',
      'unlikePost': 'Unlike',
      'sharePost': 'Share',
      'checkOutThisPost': 'Check out this store on MyAgora',
      'monthlyMovers': 'Monthly movers',
      'monthlyMoversSubtitle': 'Biggest rank changes since last month',
      // Shown for the first month after launch, and whenever a category has
      // too few stores for movement to mean anything. Explains *why* it is
      // empty — "no data" reads as broken.
      'monthlyMoversEmpty': 'Movement shows up here once we have a month of '
          'ranking history to compare.',
      'monthlyMoversClimbed': 'Up {count}',
      'monthlyMoversFell': 'Down {count}',
      'customerOrderHistoryHint':
          'Your order history will appear here once you make your first purchase',
      'storeNoOrdersHint':
          'Customer orders will appear here. Make sure your products are visible!',
      'noStoresCategoryHint':
          'We couldn\'t find any stores in this category yet. Check back later!',
      'offlineBannerMessage':
          'You are offline. Some features may be unavailable.',
      'notificationPreferences': 'Notification Preferences',
      'newOrdersSubtitle': 'Get notified when customers place new orders',
      'newMessagesSubtitle': 'Get notified when customers send messages',
      'orderStatusUpdatesSubtitle': 'Get notified when an order status changes',
      'dailySummarySubtitle': 'Get a daily summary of your orders and messages',
      'sound': 'Sound',
      'soundSubtitle': 'Play sound for notifications',
      'vibration': 'Vibration',
      'vibrationSubtitle': 'Vibrate for notifications',
      'filterNotifications': 'Filter Notifications',
      'markAllRead': 'Mark All Read',
      'noNotificationsYet': 'No notifications yet',
      'markAsRead': 'Mark as read',
      'mark_read': 'Mark as read',
      'justNow': 'Just now',
      'minutesAgo': '{minutes}m ago',
      'hoursAgo': '{hours}h ago',
      'daysAgo': '{days}d ago',
      'orderNotifications': 'Order Notifications',
      'communication': 'Communication',
      'summaryNotifications': 'Summary Notifications',
      'resetToDefaults': 'Reset to Defaults',
      'validatingForm': 'Validating form...',
      'pleaseSelectPhoto': 'Please select a photo for your store storefront.',
      'uploadingIdentity': 'Uploading identity...',
      'pinpointingLocation': 'Pinpointing location...',
      'launchingStore': 'Launching store...',
      'identityUploadFailed': 'Identity upload failed. Please try again.',
      'invalidBusinessName': 'Invalid Business Name (min 3 chars)',
      'invalidPhoneFormat': 'Invalid Phone Number format',
      'pleaseProvideFullAddress': 'Please provide a full shop address',
      'cityNameTooShort': 'City name is too short',
      'workingHoursFormatIncorrect': 'Working hours format incorrect',
      'invalidEmailWebsite': 'Invalid Email/Website address',
      'correctHighlightedErrors':
          'Please correct the highlighted errors in the form.',
      'successStoreLaunched': 'Success! Store launched.',
      // ---------------------------------------------------------------------
      // The business-setup step of onboarding (lib/Widgets/Froms/
      // add_business_from.dart, onboarding composition). The keys above this
      // block are the same form's older strings and are still used by its
      // non-onboarding composition; nothing here replaces them.
      //
      // Two of these sentences are load-bearing rather than decorative:
      // `storeSetupPinMissing` states what a store without coordinates
      // actually loses, and it is measured against two places in the code —
      // `NearMeStore.hasPosition`, which counts (0,0) as absent, and
      // `checkoutFeeNoStoreLocation`, which is what the checkout fee row says
      // when the store has no position. `storeSetupCategoryNote` states that
      // the category decides the selling model, which is
      // `resolveProductType` in lib/core/utils/store_type_resolver.dart.
      'storeSetupTitle': 'Set up your store',
      'storeSetupSubtitle':
          'This is what shoppers see on your store page, and what the ranked '
              'board needs before it can list you.',
      'storeSetupSubmit': 'Create my store',
      'storeSetupFootnote': 'You can change any of this later from your '
          'dashboard.',
      'storeSetupSectionStore': 'Your store',
      'storeSetupSectionStoreNote':
          'The name, the category and the photo are what a shopper meets '
              'first — on the board and at the top of your store page.',
      'storeSetupSectionPlace': 'Where you are',
      'storeSetupSectionPlaceNote':
          'Your address is printed on your store page. The pin is what Near '
              'me and delivery pricing actually read.',
      'storeSetupSectionReach': 'How customers reach you',
      'storeSetupSectionReachNote':
          'Opening hours appear on your store page exactly as you type them.',
      'storeSetupNameLabel': 'Store name',
      'storeSetupPhoneHint': '010 0000 0000',
      'storeSetupEmailHint': 'contact@store.com',
      'storeSetupOptional': 'Optional',
      'storeSetupRequired': 'Required',
      'storeSetupCategoryLabel': 'Category',
      'storeSetupCategoryPick': 'Choose a category',
      'storeSetupCategoryNote':
          'Pick one. It decides how you sell: a delivery category takes '
              'orders to an address, an in-store category is visited.',
      'storeSetupCategoryDelivered': 'Delivered to customers',
      'storeSetupCategoryInStore': 'Visited in person',
      'storeSetupCategoryMissing': 'Choose the category your store belongs '
          'to.',
      'storeSetupPinMissing':
          'Your store has no pin yet. Without one, checkout cannot price '
              'delivery to a customer and your store will not appear on Near '
              'me.',
      'storeSetupPinReady':
          'Pinned. Delivery can be priced from here, and your store can '
              'appear on Near me.',
      'storeSetupPinDenied': 'Location permission was denied. Allow access, '
          'then try again.',
      'storeSetupPinBlocked': 'Location permission is blocked for this app. '
          'Open settings to continue.',
      'storeSetupPinServicesOff': 'Location services are turned off. Turn '
          'them on, then try again.',
      'storeSetupPinUpdate': 'Update pin',
      'storeSetupPinRetryPermission': 'Retry permission',
      'storeSetupPinEnable': 'Enable location',
      'storeSetupPinOpenSettings': 'Open settings',
      'storeSetupPinSettingsFailed':
          'We could not open app settings. Please allow location permission '
              'manually.',
      'storeSetupPhotoNote':
          'One photo of your storefront. It is the cover on your store page '
              'and the frontage on the ranked board.',
      'storeSetupPhotoAdd': 'Add photo',
      'storeSetupPhotoChange': 'Change photo',
      'storeSetupPhotoSelected': 'Photo selected',
      'storeSetupPhotoRemove': 'Remove',
      'storeSetupPhotoOnFile': 'Your store already has a photo. Add another '
          'to replace it.',
      'storeSetupPreparing': 'Preparing your store profile...',
      'storeSetupSavingUpdates': 'Saving your store updates...',
      'storeSetupAuthLost': 'Your sign-in expired. Sign in again, then '
          'retry.',
      'storeSetupConfirmFailed':
          'Your store was saved, but we could not confirm your setup. Please '
              'try again.',
      'storeSetupSwitchFailed': 'We could not switch your account right now. '
          'Please try again.',
      'storeSetupUserMissing': 'We could not find your account. Please sign '
          'in again.',
      // ---------------------------------------------------------------------
      'digitalIdentity': 'Digital Identity',
      'setupStorefrontMinutes': 'Set up your global storefront in minutes.',
      'synchronizingUpdates': 'Synchronizing store updates...',
      'businessIdentity': 'Business Identity',
      'businessNameExample': 'e.g. Zenit Fine Goods',
      'storeContact': 'Store Contact',
      'emailWebAddress': 'E-mail / Web address',
      'physicalLocation': 'Physical Location',
      'addressHint': 'Street, Building, Flat',
      'cityServiceArea': 'City Service Area',
      'operatingHours': 'Operating Hours',
      'storefrontBanner': 'Storefront Banner',
      'establishStore': 'ESTABLISH STORE',
      'saveUpdates': 'SAVE UPDATES',
      'notBusinessOwner': 'Not a business owner? Switch profile',
      'switchToShopper': 'Go back to shopping?',
      'switchToShopperDesc': 'This will update your account type to Customer.',
      'stay': 'Stay',
      'switch_text': 'Switch',
      'deleteProduct': 'Delete Product',
      'confirmDeleteProduct': 'Are you sure you want to delete this product?',
      'selectProductCategory': 'Add Product Category',
      'authError': 'Sign-in failed: {error}',
      'errorLoadingAuthentication': 'Error loading authentication',
      'pleaseSignInToAccessThisFeature':
          'Please sign in to access this feature',
      'signInCouldNotBeCompleted': 'Sign-in could not be completed',
      'pleaseWaitWhileWeConfirmYourGoogleSession':
          'Please wait while we confirm your Google session.',
      'signedInButCouldNotLoadSavedAccountDataYet':
          'We signed you in, but could not load your saved account data yet.',
      'couldNotFinishLoadingYourAccountAfterGoogleSignIn':
          'We could not finish loading your account after Google sign-in.',
      'googleSignInDidNotFinishInTimePleaseTryAgain':
          'Google sign-in did not finish in time. Please try again.',
      'signingYouIn': 'Signing you in...',
      'finishingYourAccountSetup': 'Finishing your account setup...',
      'preparingYourAccount': 'Preparing your account...',
      'copyErrorDetails': 'Copy Error Details',
      'errorDetailsCopied': 'Error details copied to clipboard',
      'reviews': 'Reviews',
      'writeReview': 'Write Review',
      'noReviewsYet': 'No reviews yet',
      'storeOwnersCannotWriteReviews': 'Store owners cannot write reviews.',
      'ratingLabel': 'Rating:',
      'reviewTitleOptional': 'Title (optional)',
      'reviewTextLabel': 'Review',
      'pleaseWriteAtLeastFiveCharacters': 'Please write at least 5 characters',
      'submitReview': 'Submit Review',
      'pleaseSignInToSubmitReview': 'Please sign in to submit a review',
      'reviewSubmitted': 'Review submitted',
      'failedToSubmitReview': 'Failed to submit review: {error}',
      'verifiedPurchase': 'Verified Purchase',
      'edit': 'Edit',
      'editReview': 'Edit Review',
      'save': 'Save',
      'responseFromStoreOwner': 'Response from Store Owner',
      'rateYourExperience': 'Rate your experience',
      'shareDetails': 'Share details...',
      'noText': 'No text',
      'next': 'Next',
      'accountSettings': 'Account Settings',
      'notSignedIn': 'Not signed in',
      'signInToAccessYourAccountSettingsAndManageYourOrders':
          'Sign in to access your account settings and manage your orders',
      'userAccount': 'User account',
      'noEmail': 'No email',
      'accountType': 'Account Type',
      'manageYourStoreAndReachCustomers':
          'Manage your store and reach customers',
      'storeDashboardSetupGuidance':
          'Your store is live! Next: list your first product to start reaching customers.',
      'pleaseLogInToViewAnalytics': 'Please log in to view analytics',
      'manageTables': 'Manage Tables',
      'browseProductsAndPlaceOrders': 'Browse products and place orders',
      'switching': 'Switching...',
      'switchRole': 'Switch Role',
      'switchRoleDialogContent':
          'You are currently a {currentRole}.\n\nSwitch to {targetRole}?',
      'switchToRoleButton': 'Switch to {role}',
      'roleSwitchedSuccessfully': 'Role switched successfully!',
      'failedToSwitchRole': 'Failed to switch role',
      'security': 'Security',
      'dangerZone': 'Danger Zone',
      'notSet': 'Not set',
      'areYouSureYouWantToSignOut': 'Are you sure you want to sign out?',
      'favoriteStore': 'Favorite store',
      'noReviewsFound': 'No reviews found',
      'showingStarReviews': 'Showing {stars}-star reviews',
      'clearStarFilter': 'Clear {stars} star filter',
      'best': 'Best',
      'helpful': 'Helpful',
      'loveReaction': 'Love',
      'funnyReaction': 'Funny',
      'newest': 'Newest',
      'lowest': 'Lowest',
      'thisFeatureIsOnlyAvailableForStoreOwners':
          'This feature is only available for Store Owners',
      'emailLabel': 'Email',
      'selectCategoryToViewMap': 'Select a category to view the map',
      'errorTitle': 'Error',
      'copyLink': 'Copy Link',
      'shareVia': 'Share via...',
      'showQrCode': 'Show QR Code',
      'linkCopied': 'Link copied',
      'checkThisProduct': 'Check this product',
      'enableNotifications': 'Enable Notifications',
      'notificationPermissionPrompt':
          'To receive important updates about your orders and messages, please enable notifications for MyAgora.',
      'notNow': 'Not Now',
      'enable': 'Enable',
      'notificationPermissions': 'Notification Permissions',
      'notificationPermissionsRequired':
          'Notification permissions are required to receive important updates. Please enable them in your device settings.',
      'openSettings': 'Open Settings',
      'notificationsEnabled': 'Notifications are enabled',
      'notificationsDisabled': 'Notifications are disabled',
      'notificationPermissionNotDetermined':
          'Notification permission not determined',
      'provisionalNotificationsEnabled': 'Provisional notifications enabled',
      'browseCuratedPicksNearby': 'Browse curated picks nearby',
      'recommendationForYou': 'Recommendation for you',
      'noRankingsAvailable': 'No rankings available',
      'agoraRatings': 'MyAgora Ratings',
      'viewAll': 'View All',
      'errorLoadingProfile': 'Error loading profile',
      'noStoresAvailable': 'No stores available',
      'freshRecommendationsWillAppearHereAsNearbyStoresGoLive':
          'Fresh recommendations will appear here as nearby stores go live.',
      'storesUnavailable': 'Stores unavailable',
      'couldNotLoadStoreRecommendationsRightNow':
          'We could not load store recommendations right now.',
      'updatedSuccessfully': 'Updated successfully',
      'orderTrackingComingSoon': 'Order tracking coming soon',
      'orderDetailsComingSoon': 'Order details coming soon',
      'unableToLoadOrders': 'Unable to load orders',
      'productNotAvailable': 'Product not available',
      'storeUnavailable': 'Store unavailable',
      'noDeliveryAddressAdded': 'No delivery address added',
      'delivery': 'Delivery',
      'pickup': 'Pickup',
      'cash': 'Cash',
      'card': 'Card',
      'online': 'Online',
      'wallet': 'Wallet',
      'processing': 'Processing',
      'confirmed': 'Confirmed',
      'delivered': 'Delivered',
      'cancelled': 'Cancelled',
      'inStoreOrder': 'In-Store Order',
      'orderInformationIsMissing': 'Order information is missing.',
      'couldNotLoadThisOrder': 'Could not load this order.',
      'thisOrderIsNoLongerAvailable': 'This order is no longer available.',
      'backToMenu': 'Back To Menu',
      'addMoreItems': 'Add More Items',
      'tableLabel': 'Table',
      'total': 'Total',
      'invalidTable': 'Invalid Table',
      'invalidLink': 'Invalid Link',
      'missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain':
          'Missing store or table identifier. Please scan the QR code again.',
      'tableLoading': 'Table Loading...',
      'tableNotFound': 'Table Not Found',
      'thisTableMayHaveBeenRemovedOrTheLinkIsInvalid':
          'This table may have been removed or the link is invalid.',
      'connectionError': 'Connection Error',
      'unableToLoadTableInformationPleaseCheckYourConnection':
          'Unable to load table information. Please check your connection.',
      'loadingMenu': 'Loading menu...',
      'goBack': 'Go Back',
      'welcomeToTable': 'Welcome to Table {tableNumber}',
      'scanThisTablesQrCodeToOrder': 'Scan this table\'s QR code to order',
      'redirectingToMenu': 'Redirecting to menu...',
      'pleaseWaitAMoment': 'Please wait a moment',
      'moreOptions': 'More Options',
      'seats': 'seats',
      'totalTables': 'Total',
      'available': 'Available',
      'occupied': 'Occupied',
      'reserved': 'Reserved',
      'outOfOrder': 'Out of Order',
      'tableNumberLabel': 'Table Number',
      'capacity': 'Capacity',
      'notes': 'Notes',
      'refineResults': 'Refine results',
      'errorLoadingCategories': 'Error loading categories',
      'errorLoadingLocations': 'Error loading locations',
      'priceRange': 'Price Range',
      'sortBy': 'Sort By',
      'newestFirst': 'Newest First',
      'oldestFirst': 'Oldest First',
      'priceLowToHigh': 'Price: Low to High',
      'priceHighToLow': 'Price: High to Low',
      'nameAToZ': 'Name: A to Z',
      'nameZToA': 'Name: Z to A',
      'discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed':
          'Discover unique local stores nearby. Tip: Use filters to find exactly what you need.',
      'viewMap': 'View Map',
      'clearCartQuestion': 'Clear Cart?',
      'clearCart': 'Clear Cart',
      'clearCartConfirmationMessage':
          'Are you sure you want to remove the item from your cart? You can start over and add new items.',
      'cartClearedSuccessfully': 'Cart cleared successfully',
      'logInOrSignUpToContinueToCheckout':
          'You need to log in or sign up to continue to checkout.',
      'productMissingIdCannotBeAdded':
          'This product is missing an id and cannot be added.',
      'productAlreadyInCartMessage': 'This product is already in your cart.',
      'removeFromCart': 'Remove from cart',
      'readyToStartSelling': 'Add your first product and start selling.',
      'checkoutPlaceOrderQueued': 'Order saved, sends when online',
      'productsLoadFailedBody': 'These products could not be loaded.',
      'rankedSheetScopeNote':
          'Sort and service type apply to the Every store list below the board, not to the ranked board itself.',
      'posCartOrderStartedNew':
          'The earlier order could not take more items, so these were sent as new order #{orderNumber}.',
      'posOrderErrorUnauthorized':
          'You are signed out. Sign in again, then send the order.',
      'posOrderErrorEmpty':
          'There is nothing in this order. Add items, then send it.',
      'posOrderErrorInvalidRequest':
          'This order is missing its table or items. Reopen the table and send it again.',
      'posOrderErrorInvalidItem':
          'One of these items could not be sent. Remove it and add it again from the menu.',
      'posOrderErrorInvalidItemNamed':
          '{itemName} could not be sent. Remove it and add it again from the menu.',
      'posOrderErrorStoreNotFound':
          'This store no longer exists. Scan the table\'s QR code again.',
      'posOrderErrorStoreClosed':
          'This store is not taking orders right now. Ask the staff for help.',
      'posOrderErrorTableNotFound':
          'This table is not part of this store. Scan the table\'s QR code again.',
      'posOrderErrorProductUnavailable':
          'An item in this order is no longer on the menu. Remove it and send the order again.',
      'posOrderErrorProductUnavailableNamed':
          '{itemName} is no longer on the menu. Remove it and send the order again.',
      'posOrderErrorInternal':
          'The order could not be saved, and nothing was changed. Try sending it again.',
      'posOrderScanTableCode':
          'To order, scan the QR code on your table. This link does not confirm your table.',
      'ordersCancelBody':
          'This cannot be undone. If you still want these items, you will need to place a new order.',
      'ordersCancelDone':
          'Order cancelled',
      'ordersCancelFailed':
          'Could not cancel the order. Check your connection and try again.',
      'ordersCancelTooLate':
          'This order can no longer be cancelled. Chat with the store instead.',
      'notificationOrderCancelledTitle':
          'Order {order} cancelled',
      'notificationOrderCancelledBody':
          'The shopper cancelled this order.',
      'feedLoadMoreFailed':
          'Couldn\'t load more posts.',
      'feedEndOfFeed':
          'You\'ve reached the end of the feed.',
      'youOpenStoreAction':
          'Open a store',
      'youOpenStoreCaption':
          'Sell from this account. Your orders and favourites stay.',
      'youOpenStoreConfirmTitle':
          'Open a store?',
      'youOpenStoreConfirmBody':
          'Next you set up your store: its name, category, photo, address, map pin and opening hours. Your orders, favourites and profile stay on this account. Until the store is created, you can go back to shopping from the setup page.',
      'youEditStoreAction':
          'Edit store',
      'youEditPersonalAction':
          'Edit personal details',
      'checkoutAreaLabel':
          'Area',
      'checkoutAreaRequired':
          'Please enter the area',
      'storeDescriptionLabel':
          'Description',
      'storeDescriptionHint':
          'What you sell, and what makes your store worth a visit',
      'storeDescriptionTooLong':
          'Keep the description to 300 characters or fewer.',
      'storeEditSave':
          'Save changes',
      'postEditCaption':
          'Edit caption',
      'postDeleteConfirmBody':
          'This removes the post and its photo or video from your store and the feed. It can\'t be undone.',
      'postDeleted':
          'Post deleted',
      'postDeleteFailed':
          'Couldn\'t delete the post. Try again.',
      'postCaptionSaved':
          'Caption saved',
      'postCaptionSaveFailed':
          'Couldn\'t save the caption. Try again.',
      'storeHoursOpenClosesAt':
          'Open · closes {time}',
      'storeHoursClosedOpensAt':
          'Closed · opens {time}',
      'storeHoursClosedOpensDayAt':
          'Closed · opens {day} {time}',
      'storeHoursOpen24h':
          'Open 24 hours',
      'storeHoursClosed':
          'Closed',
      'storeHoursWeeklyTitle':
          'Weekly hours',
      'storeHoursWeeklyNote':
          'Lets shoppers see whether you\'re open right now. The text above still shows wherever weekly hours aren\'t available.',
      'storeHoursSetWeekly':
          'Set weekly hours',
      'storeHoursRemoveWeekly':
          'Remove weekly hours',
      'storeHoursSameEveryDay':
          'Same hours every day',
      'storeHoursEveryDay':
          'Every day',
      'storeHoursSetTimes':
          'Set times',
      'storeHoursAddTimes':
          'Add more times',
      'storeHoursOpensAt':
          'Opens at',
      'storeHoursClosesAt':
          'Closes at',
      'storeHoursUntilNextDay':
          'until {time} the next day',
      'storeHoursIssueOverlap':
          'These times overlap. Change one so they don\'t.',
      'storeHoursIssueSameTime':
          'Opening and closing times can\'t be the same.',
      'storeHoursIssueTooMany':
          'Up to 6 sets of times a day.',
      'storeHoursIssueNoneOpen':
          'Set the times you\'re open, or remove weekly hours.',
      'storeHoursInvalid':
          'Check the weekly hours before saving.',
      'storeHoursNotSavedYet':
          'Store saved. Weekly hours can\'t be saved until a database update is applied, so shoppers see your text hours for now.',
      'storeHoursSaveFailed':
          'Store saved, but its weekly hours weren\'t. Try saving again.',
      'searchLoadMoreFailed':
          'Couldn’t load more results.',
      'searchEndOfResults':
          'That’s everything that matches.',
      'searchStoresMayBeIncomplete':
          'Some stores that sell matching products may be missing. Narrow the search to see them all.',
      'nearMeOpenNowChip':
          'Open now',
      'nearMeOpenNowEmpty':
          'No shop that lists its opening hours is open right now.',
      'storeSetupSectionHours':
          'Hours & contact',
      'storeSetupMoreDetails':
          'More details',
      'storeFormThingsLeftOne': '1 thing left',
      'storeFormThingsLeftOther': '{count} things left',
      'storeFormThingsLeftTwo': '{count} things left',
      'storeFormThingsLeftFew': '{count} things left',
      'storeFormThingsLeftMany': '{count} things left',
      'storeHoursFillFromWeekly':
          'Fill from weekly hours',
      'storeHoursFillOverwriteTitle':
          'Replace the hours text?',
      'storeHoursFillOverwriteBody':
          'This replaces the text above with a summary of your weekly hours.',
      'searchFilterOpeningHours':
          'Opening hours',
      'searchOpenNowNote':
          'Only stores that list their opening hours are included.',
      'searchOpenNowEmptyTitle':
          'No matching store with listed hours is open now',
      'searchOpenNowTurnOff':
          'Show all stores',
      'checkoutDeliveryLocationRequired':
          'Set your delivery location to place this order: tap Use Current Location, or type a street and area we can find.',
      'posStatusErrorClosed':
          'This order is already closed, so its status can\'t change.',
      'posStatusErrorStoreOnly':
          'Only the store\'s account can change this order\'s status. Sign in with it and try again.',
      'posWallMarkedPartial':
          '{done} of {total} orders marked {status}. {reason}',
      'posFloorClearPartial':
          '{done} of {total} orders completed; the table is still open. {reason}',
      'searchCategoriesSampledNote':
          'Categories found in the first {count} matching products.',
      'youResumeStoreAction':
          'Continue store setup',
      'youResumeStoreCaption':
          'Your store isn\'t created yet. Your orders and favourites stay.',
      'storeSetupFinishLater':
          'Finish later',
      'storeSetupFinishLaterNote':
          'Nothing you\'ve typed here is saved.',
      'cafeFloorTitle':
          'Floor',
      'cafeOpenTabs':
          'Open tabs',
      'cafeCoversIn':
          'Covers in',
      'cafeOnTheFloor':
          'On the floor',
      'cafeFindTab':
          'Find a tab',
      'cafeNewTab':
          'New tab',
      'cafeNewTabWhichTable':
          'Which table?',
      'cafeNoFreeTables':
          'Every table has a tab open.',
      'cafeNoMatches':
          'Nothing matches “{query}”.',
      'cafeSeatGuests':
          'Seat guests',
      'cafeOpenTheTab':
          'Open the tab',
      'cafeMarkServed':
          'Mark served',
      'cafeMarkedServed':
          'Marked served.',
      'cafeMarkServedFailed':
          'That could not be marked served.',
      'cafeServed':
          'Served',
      'cafeStateLate':
          'Waiting too long',
      'cafeMinutesShort':
          '{count} min',
      'cafeOrderedAt':
          'Ordered {time}',
      'cafeOpenedAt':
          'Opened {time}',
      'cafeRoundSentAt':
          'Sent {time}',
      'cafeRoundNumber':
          'Round {number}',
      'cafeAnotherRound':
          'Another round',
      'cafeEarlierToday':
          'Earlier today',
      'cafeTotalDue':
          'Total due',
      'cafeCloseCash':
          'Close · cash',
      'cafeCloseCashBody':
          'Settle the tab in cash at the counter, then close it. The table goes back to available.',
      'cafeMoveTab':
          'Move tab',
      'cafeSplitTab':
          'Split',
      'cafeSlip':
          'Slip',
      'cafeNotBuiltYet':
          'Not built yet.',
      'cafeAddServer':
          'Add a server',
      'cafeOrderedByQr':
          'Ordered by QR',
      'cafeNoTabOpen':
          'No tab open',
      'cafeNoTabOpenBody':
          'Seat guests to open a tab on this table.',
      'cafeNoTabsClosedToday':
          'No tabs closed here today.',
      'cafeZoneSeated':
          '{seated} of {total} seated',
      'cafeZoneUnzoned':
          'Tables',
      'cafeOutOfOrderNoReason':
          'Out of order',
      'cafeExtraTabsNote':
          '{count} more tabs are open on tables that already have one. Close them at the counter.',
      'cafeRoundsNotOnBody':
          'Rounds arrive with a server update. Until then a tab is shown as one round.',
      'cafeTableCode':
          'The table’s code',
      'cafeQrLive':
          'Live',
      'cafeQrOff':
          'Switched off',
      'cafeQrNone':
          'This table has no code yet.',
      'cafeQrPrint':
          'Print',
      'cafeQrSwitchOff':
          'Switch off',
      'cafeQrSwitchOn':
          'Switch on',
      'cafeQrSwitchedOff':
          'The code is switched off. Guests at this table cannot order from it.',
      'cafeQrSwitchedOn':
          'The code is live again.',
      'cafeQrReplace':
          'Replace',
      'cafeQrReplaceTitle':
          'Replace this table’s code?',
      'cafeQrReplaceBody':
          'Every printed card for this table stops working. Print the new one before you put it out.',
      'cafeQrReplaced':
          'The code was replaced. Print the new card.',
      'cafeQrFailed':
          'The code could not be changed.',
      'cafeTabTill':
          'Till',
      'cafeTabSlips':
          'Slips',
      'cafeTabTrade':
          'Trade',
      'cafeWaitingMinutesOne': 'Waiting 1 minute',
      'cafeWaitingMinutesTwo': 'Waiting {count} minutes',
      'cafeWaitingMinutesFew': 'Waiting {count} minutes',
      'cafeWaitingMinutesMany': 'Waiting {count} minutes',
      'cafeWaitingMinutesOther': 'Waiting {count} minutes',
      'cafeTillSendToBar':
          'Send to the bar',
      'cafeTillRoundEmpty':
          'Punch an item to start the round.',
      'cafeTillPickTab':
          'Choose a tab',
      'cafeTillPickTabBody':
          'Choose an open tab, or open one on a free table.',
      'cafeTillNoOpenTabs':
          'No tabs are open.',
      'cafeTillPendingUnits':
          'Not sent: {count}',
      'cafeTillProvisionalTotal':
          'Menu prices — the bar prices the round',
      'cafeTillClearRound':
          'Clear the round',
      'cafeTillSent':
          'Sent to the bar.',
      'cafeTillNavMenu':
          'Menu',
      'cafeSlipNotAReceipt':
          'BAR SLIP — NOT A RECEIPT',
      'cafeSlipPayAtCounter':
          'pay at the counter',
      'cafeSlipServer':
          'Server',
      'cafeSlipKitchenNote':
          'NOTE',
      'cafeSlipRunningTab':
          'Running tab',
      'cafeSlipAlreadyServed':
          'Already served: {rounds}',
      'cafeSlipNothingServedYet':
          'Nothing served yet.',
      'cafeSlipServedUnknown':
          'What has been served is not recorded yet.',
      'cafeSlipPrintUnavailable':
          'No printer is connected to this app. Show this slip at the bar.',
      'cafeMenuOffNow':
          'Off right now',
      'cafeMenuPutThemAllBack':
          'Put them all back',
      'cafeMenuNothingOff':
          'Everything is on.',
      'cafeMenuReasonsNotRecorded':
          'Reasons are not recorded yet.',
      'cafeMenuOffSince':
          'Off since {time}',
      'cafeMenuOffSinceReason':
          'Off since {time} · {reason}',
      'cafeMenuSayWhy':
          'Say why',
      'cafeMenuReasonTitle':
          'Why is it off?',
      'cafeMenuReasonHint':
          'beans ran out',
      'cafeMenuOn':
          'On',
      'cafeMenuOff':
          'Off',
      'cafeMenuNeedsStock':
          'Sold out. Give it stock to put it back.',
      'cafeMenuTurnedOff':
          'Off the menu.',
      'cafeMenuTurnedOn':
          'Back on the menu.',
      'cafeMenuBackPartial':
          '{done} of {total} are back on.',
      'cafeMenuChangeFailed':
          'That item could not be changed.',
      'cafeMenuNoGroup':
          'No group',
      'posWallOnTheBar':
          'On the bar',
      'posWallReadyRunItOut':
          'Ready — run it out',
      'cafeItemPanelEyebrow':
          'Item',
      'cafeItemGroup':
          'Group',
      'cafeItemGroupsOnStoreForm':
          'Groups are managed from Your products.',
      'cafeItemGuestDescription':
          'What the guest sees',
      'cafeItemStockIsTheSwitch':
          'Stock 0 is sold out: it leaves the till and the QR menu, exactly as Off does.',
      'cafeItemBackOnWithStock':
          'Saving a stock above 0 puts it back on the menu.',
      'cafeItemStockUp':
          'One more',
      'cafeItemStockDown':
          'One less',
      'cafeItemOptionsTitle':
          'Options',
      'cafeItemOptionsNotOn':
          'Options are not switched on yet.',
      'cafeItemKindSize':
          'Size',
      'cafeItemKindMilk':
          'Milk',
      'cafeItemKindAddon':
          'Extras',
      'cafeItemDefault':
          'Default',
      'cafeItemMakeDefault':
          'Make it the default',
      'cafeItemOnlyDefault':
          'The one default cannot be un-set. Choose another to move it.',
      'cafeItemAddOption':
          'Add an option',
      'cafeItemOptionNeedsName':
          'Give the option a name first.',
      'cafeItemOptionNameHint':
          'e.g. Large',
      'cafeItemPriceOnTop':
          'Price on top',
      'cafeItemOptionExists':
          'This item already has an option with that name.',
      'cafeItemNoChanges':
          'Nothing has changed yet.',
      'cafeItemSaved':
          'Saved.',
      'cafeGuestWrongTable':
          'Wrong table? Scan the card in front of you again.',
      'cafeGuestOrderingFor':
          'Ordering for',
      'cafeGuestCashAtCounter':
          'Payment is cash at the counter.',
      'cafeGuestSeeMenu':
          'See the menu',
      'cafeOptionSize':
          'Size',
      'cafeOptionMilk':
          'Milk',
      'cafeOptionExtras':
          'Extras',
      'cafeOptionExtra':
          '+{price}',
      'cafeTradeTakings':
          'Takings',
      'cafeTradeTabsClosed':
          'Tabs closed',
      'cafeTradeAverageTab':
          'Average tab',
      'cafeTradeClosedOnly':
          'Closed tabs only. An open tab is not trade yet.',
      'cafeTradeNothingToday':
          'No tab has been closed today yet.',
      'cafeTradeByHour':
          'The day, by the hour a tab closed',
      'cafeTradeByHourOpened':
          'The day, by the hour a tab opened',
      'cafeTradeToday':
          'Today',
      'cafeTradeShapeCaption':
          'The outline is {day}, the same weekday one week back — a comparison, not a forecast.',
      'cafeTradeNoComparison':
          'No tab was closed on {day}, so there is no shape to compare with.',
      'cafeTradeOrderToTable':
          'Order to table',
      'cafeTradeMinutesAndSeconds':
          'min:sec',
      'cafeTradeMedianFrom':
          'The middle wait of {count} rounds that were sent and served.',
      'cafeTradeMedianThin':
          'Too few rounds for a middle worth quoting: {count} recorded.',
      'cafeTradeMedianNone':
          'No round has been sent and served in this period.',
      'cafeTradeMedianNoRounds':
          'Rounds are not recorded for this café yet, so there is no order-to-table time to show.',
      'cafeTradeMedianPeriod':
          'Rounds sent and served in {period}.',
      'cafeTradeZoneTitle':
          'By zone',
      'cafeTradeZoneClosed':
          'Closed today',
      'cafeTradeZoneOpen':
          'Open now',
      'cafeTradeZoneUnplaced':
          'Some closed tabs are on tables that are no longer on the floor, so they are not in these rows.',
      'cafeTradeZoneNothingYet':
          'No zone has taken anything yet today.',
      'cafeTradePartial':
          'More tabs closed in this window than could be read at once, so these figures are partial.',
      'cafeTradeLoadFailed':
          'Could not load today\'s figures',
      'cafeTradeStoreOnly':
          'These figures are the café\'s own. Sign in with the store\'s account to see them.',
      'cafeSlipServerNamed':
          'Server: {name}',
      'deleteAccountAction':
          'Delete my account',
      'deleteAccountRowCaption':
          'Your profile, reviews, favourites, cart and chats are deleted for good. Past orders stay with the store, without your details.',
      'deleteAccountTitle':
          'Delete my account',
      'deleteAccountLead':
          'This cannot be undone. Once it is done the account is gone, and nobody — not you and not us — can bring it back.',
      'deleteAccountGoesTitle':
          'What is deleted',
      'deleteAccountGoesBody':
          'Your name, photo and contact details, your reviews and the votes on them, your favourites, your cart, your chats and your notifications. They are removed, not hidden. The scores your reviews counted toward are worked out again without them.',
      'deleteAccountStaysTitle':
          'What stays',
      'deleteAccountStaysBody':
          'Orders you already placed stay with the store as its sales record, because the shop\'s books need them. Your name, phone number and address are taken out of them, so they no longer point at you.',
      'deleteAccountStoreNote':
          'You have a shop on MyAgora. A shop cannot be handed to anyone else, so deleting your account closes it for good. If it is still open you will be asked to confirm that before anything is deleted.',
      'deleteAccountUnderstand':
          'I understand my account and its data are deleted for good.',
      'deleteAccountWorking':
          'Deleting your account…',
      'deleteAccountStoresTitle':
          'Your shop closes too',
      'deleteAccountStoresBody':
          'A shop cannot be handed to anyone else, so these shops close for good. They stop taking orders and leave the board and search. Their past sales stay as each shop\'s own record.',
      'deleteAccountStoresAction':
          'Close them and delete',
      'deleteAccountUnnamedStore':
          'Your shop',
      'deleteAccountOpenOrdersTitle':
          'Finish these orders first',
      'deleteAccountOpenOrdersBody':
          'Someone is waiting for these orders from your shop. Complete or cancel them at the till, or in your shop\'s orders, then come back and delete your account. Nothing has been deleted.',
      'deleteAccountFailedTitle':
          'Your account was not deleted',
      'deleteAccountFailedBody':
          'Something went wrong on our side and nothing was changed — your account and everything in it are still here. Try again.',
      'deleteAccountSessionGoneTitle':
          'You are signed out',
      'deleteAccountSessionGoneBody':
          'Your session ended before anything was deleted. Sign in again to delete your account.',
      'deleteAccountDone':
          'Your account is deleted.',
      'deleteAccountDoneOpenOrders':
          'Your account is deleted. Orders still on their way were left with the store without your name, phone number or address, so it cannot reach you about them.',
      'cafeStepPreparing':
          'Start preparing',
      'cafeStepReady':
          'Mark ready',
      'cafeCancelTab':
          'Cancel tab',
      'cafeCancelTabBody':
          'Cancel this tab without taking payment. It leaves the kitchen board and does not count in the day’s takings.',
      'cafeTabClosed':
          'Tab closed.',
      'cafeTabCancelled':
          'Tab cancelled.',
      'cafeTabsWithoutTableNote':
          'Open tabs with no table: {count}. End them at the till.',
      'cafeNoTableGroup':
          'No table',
      'cafeNoTableGroupBody':
          'These tabs name no table, so no round can be added. Move them along, close them or cancel them here.',
      'posOrderTabClosedTitle':
          'This tab is closed',
      'posOrderTabClosedBody':
          'To order again, scan the code on your table. That starts a new tab.',
      'cafeTakePayment':
          'Take payment',
      'cafePayDiscount':
          'Discount',
      'cafePayDiscountTooBig':
          'The discount can’t be more than the amount due.',
      'cafePayNet':
          'To pay',
      'cafePayHow':
          'How it was paid',
      'cafePaySplit':
          'Split across two methods',
      'cafePayOneMethod':
          'One method only',
      'cafePayRest':
          'Rest of the bill',
      'cafePaySplitInvalid':
          'Each method needs an amount above zero, less than the whole bill.',
      'cafePaySameMethod':
          'Choose two different methods.',
      'cafePayCashGiven':
          'Cash handed over',
      'cafePayCashShort':
          'That is less than the cash part of the bill.',
      'cafePayExact':
          'Exact',
      'cafePayChange':
          'Change',
      'cafePayConfirm':
          'Confirm payment',
      'cafePayAmountChanged':
          'The amount due has changed. Check it and confirm again.',
      'cafePayNotRecordedNote':
          'Discounts, card and wallet arrive with a server update. For now the tab closes as paid in cash, and the payment itself is not recorded.',
      'cafePayPaidTitle':
          'Paid',
      'cafePayAlreadyClosed':
          'This tab was already closed. Nothing was changed.',
      'cafePayTableStillOpen':
          'Another tab is still open on this table, so it stays occupied.',
      'cafePayTabWasCancelled':
          'This tab was cancelled, so it can’t be paid.',
      'cafePayFailed':
          'Could not take the payment. Nothing was changed.',
      'cafePayRetrySafe':
          'No answer from the server. Try again — the tab will not be charged twice.',
      'cafeCancelReasonLabel':
          'Say why it is being cancelled',
      'cafeCancelReasonWalkedOut':
          'Walked out',
      'cafeCancelReasonMistake':
          'Entered by mistake',
      'cafeCancelReasonChangedMind':
          'Guest changed their mind',
      'cafeCancelReasonHint':
          'Or write a short reason',
      'cafeCancelReasonNotRecorded':
          'Tab cancelled. Its reason is not recorded yet.',
      'cafeCancelFailed':
          'Could not cancel the tab. Nothing was changed.',
      'cafeTillOptionAdd':
          'Add to the round',
      'cafeTillExtrasNotCharged':
          'Extras are recorded on the order but not charged yet.',
      'tableOutOfOrderReasonLabel':
          'Why is it out of order?',
      'tableOutOfOrderReasonHint':
          'Wobbly leg, fixed on Thursday',
      'tableOutOfOrderReasonRequired':
          'Say why, so the floor staff know.',
      'tableOutOfOrderQrNote':
          'Saving switches this table\'s code off, so guests cannot order from it.',
      'tableBackInServiceTitle':
          'Switch the code back on?',
      'tableBackInServiceBody':
          'This table\'s code is off. Switch it on so guests can order from this table again. The printed code stays the same.',
      'tableBackInServiceKeepOff':
          'Leave it off',
      'tableBackInServiceSwitchOn':
          'Switch it on',
      'tableReservedNoteLabel':
          'Reservation note',
      'tableReservedNoteHint':
          'Who and what time, e.g. Mona, 8 pm',
      'tableZoneLabel':
          'Zone',
      'tableZoneHint':
          'Window, Terrace, Upstairs',
      'tableZoneHelper':
          'Optional. Tables in one zone are grouped together on the floor.',
      'tableDeleteHasOpenTab':
          'This table has an open tab. Close or cancel it at the till, then delete the table.',
      'tableDeleteCheckFailed':
          'Could not check this table for an open tab, so it was not deleted.',
      'tableCreatedShowCode':
          'Show its code',
      'cafeGuestExtrasFreeForNow':
          'Extras are free for now. You pay the item\'s price.',
      'posItemSignInBody':
          'Your order is kept on your account. After signing in you come back to this table\'s menu.',
      'cafeQrSaveOrShare':
          'Download or share',
      'notificationOrderStatusPlaced':
          'Your order was placed.',
      'notificationOrderStatusConfirmed':
          'Your order is confirmed.',
      'notificationOrderStatusPreparing':
          'Your order is being prepared.',
      'notificationOrderStatusReady':
          'Your order is ready.',
      'notificationOrderStatusOnTheWay':
          'Your order is on the way.',
      'notificationOrderStatusDelivered':
          'Your order was delivered.',
      'notificationOrderStatusCompleted':
          'Your order is complete.',
      'notificationOrderStatusTabClosed':
          'Your tab is closed.',
      'notificationOrderStatusCancelled':
          'Your order was cancelled.',
      'notificationOrderCancelledByStore':
          'The store cancelled this order.',
      'notificationOrderCancelledByYou':
          'You cancelled this order.',
      'notificationOrderStatusRef':
          'Order {order}',
      'notificationNewOrderTitlePlain':
          'New order',
      'notificationNewOrderBodyFrom':
          '{customer} placed an order.',
      'notificationNewOrderBodyTotal':
          'A new order worth {amount} EGP.',
      'notificationOrderUpdateTitlePlain':
          'Order update',
      'notificationOrderCancelledTitlePlain':
          'Order cancelled',
      'notificationNewMessagesFrom':
          'From {name}',
      'notificationCafeTabOpenedTitle':
          'A guest opened a tab',
      'notificationCafeRoundTitle':
          'Another round was sent',
      'notificationNewMessagesOne':
          '1 new message',
      'notificationNewMessagesTwo':
          '{count} new messages',
      'notificationNewMessagesFew':
          '{count} new messages',
      'notificationNewMessagesMany':
          '{count} new messages',
      'notificationNewMessagesOther':
          '{count} new messages',
      'notificationAlertsIntro':
          'Choose what may interrupt you. Everything still arrives in your inbox.',
      'notificationAlertsTitle':
          'What we tell you about',
      'notificationAlertsMyOrders':
          'My orders',
      'notificationAlertsMyOrdersNote':
          'When a store confirms, prepares, sends or cancels an order of yours.',
      'notificationAlertsStoreOrders':
          'Orders at my store',
      'notificationAlertsStoreOrdersNote':
          'When a customer places an order, or cancels one.',
      'notificationAlertsMessages':
          'Messages',
      'notificationAlertsMessagesNote':
          'When someone writes to you in a chat.',
      'notificationAlertsTables':
          'My tables',
      'notificationAlertsTablesNote':
          'When guests open a tab or send another round.',
      'notificationAlertsEverythingElse':
          'Everything else',
      'notificationAlertsEverythingElseNote':
          'Notices that are not an order, a message or a table.',
      'notificationQuietHours':
          'Quiet hours',
      'notificationQuietHoursNote':
          'Between these times nothing pops up on your screen. Cairo time.',
      'notificationQuietHoursKeptNote':
          'A notification that arrives in quiet hours still waits in your inbox and still counts on the bell.',
      'notificationQuietFrom':
          'From',
      'notificationQuietTo':
          'Until',
      'tableQrRegenerateAction':
          'New code',
      'tableQrRegenerateTitle':
          'Replace this table\'s code?',
      'tableQrRegenerateBody':
          'The code already printed for this table stops working at once. Guests can order again once you print the new code and put it on the table.',
      'tableQrRegenerateConfirm':
          'Replace code',
      'tableQrRegenerateFailed':
          'Could not make a new code',
      'tableQrReady':
          'Code ready. Print it and put it on the table.',
      'tableQrDisableAction':
          'Turn code off',
      'tableQrDisableTitle':
          'Turn this table\'s code off?',
      'tableQrDisableBody':
          'Guests who scan it cannot order at this table until you turn it back on. You can still order for this table from your own account.',
      'tableQrDisableConfirm':
          'Turn off',
      'tableQrEnableAction':
          'Turn code on',
      'tableQrDisabledDone':
          'Code turned off',
      'tableQrEnabledDone':
          'Code turned on',
      'tableQrToggleFailed':
          'Could not change the code',
      'tableQrOffNote':
          'This code is off. Guests who scan it cannot order until you turn it back on.',
      'tableQrMissingNote':
          'This table has no code yet, so guests cannot order at it.',
      'tableQrMakeAction':
          'Make a code',
      'tableQrPrepareFailed':
          'Could not prepare this table\'s code',
      'failedToRemoveItem': 'Couldn\'t remove the item. Try again.',
      'productCartOtherStore':
          'Your cart has items from another store. Check out or clear it before adding from this one.',
      'productCartQueued':
          'No connection. This is saved on your device and will be added to your cart when you\'re back online.',
      'analyticsDashboard': 'Analytics Dashboard',
      'storeIdNotFoundPleaseLogInAgain':
          'Store ID not found. Please log in again.',
      'completeSomeOrdersToSeeAnalytics':
          'Complete some orders to see analytics',
      'errorLoadingAnalytics': 'Error loading analytics',
      'todaysPerformance': 'Today\'s Performance',
      'todayRevenue': 'Today Revenue',
      'todayOrders': 'Today Orders',
      'totalRevenueLabel': 'Total Revenue',
      'totalOrdersLabel': 'Total Orders',
      'avgOrderValueLabel': 'Avg Order Value',
      'avgOrderTimeLabel': 'Avg Order Time',
      'peakHourLabel': 'Peak Hour',
      'revenueOverview': 'Revenue Overview',
      'mostOrderedItems': 'Most Ordered Items',
      'ordersOverTime': 'Orders Over Time',
      'notAvailableShort': 'N/A',
      // Analytics (the café/POS dashboard, `systems/analytics_dashboard.dart`).
      'analyticsRevenueByDay': 'Revenue by day',
      'analyticsSincePeriod': 'Since {date}',
      'analyticsRecentOrdersOnly': 'The most recent {count} orders',
      'analyticsLastDays': 'Last {count} days',
      'analyticsSinceFirstOrder': 'Since your first order',
      'analyticsBusiestDay': 'Busiest day: {date} — {amount}',
      'analyticsPeakHourBasis': 'Busiest hour: {hour} — {count} orders then',
      'analyticsCancelledExcluded': '{count} cancelled, not counted',
      'analyticsOrderMix': '{inStore} at the counter, {delivery} for delivery',
      'analyticsAllCancelledTitle': 'Every order so far was cancelled',
      'analyticsAllCancelledBody':
          'Cancelled orders are left out of takings, so there is nothing to chart yet.',
      'analyticsNoItemBreakdown':
          'No item breakdown was recorded for these orders.',
      'analyticsNoRevenueInWindow': 'No takings in this window.',
      'analyticsSoldCount': '{count} sold',
      'analyticsUnnamedItem': 'Unnamed product',
      // Screen 1a — Ranked (hero storefront + ladder).
      'rankedUpdatingLive': 'Updating live',
      'rankedInCity': 'Ranked in {city}',
      'rankedLiveTitle': 'Ranked live',
      'rankedEarnedByReviews': 'Earned by reviews, not ad spend',
      'rankedChasingTopSpot': 'Chasing the top spot',
      'rankedTopCount': 'Top {count}',
      'rankedGoldTier': 'Gold tier',
      'rankedRatingFullStrength': 'Rating counts at full strength',
      'rankedRatingBuilding': 'Rating still building',
      'rankedReviewCountOne': '1 review',
      'rankedReviewCountOther': '{count} reviews',
      'rankedBuildingTrust': 'Building trust',
      'rankedNotRatedYet': 'Not rated yet',
      'rankedJustMoved': 'just moved',
      'rankedHoldingPosition': 'Holding position',
      'rankedNoChallengersYet': 'No challengers yet',
      'rankedNoChallengersBody':
          'This is the only ranked store here so far. The ladder fills in as more stores collect reviews.',
      'rankedBoardEmptyTitle': 'Nothing ranked here yet',
      'rankedBoardEmptyBody':
          'The board fills in as soon as stores start collecting reviews.',
      'rankedBoardUnavailable': 'Live ranking is unavailable right now.',
      'rankedSearchTooltip': 'Search stores',
      'rankedFiltersTooltip': 'Sort and filters',
      'rankedKmAway': '{km} km',
      // Screen 3a — Ranked, desktop.
      'rankedSilverTier': 'Silver tier',
      'rankedReviewsTileLabel': 'reviews',
      'rankedActivityBonus': 'activity bonus',
      'rankedHelpfulBonus': 'helpful bonus',
      'rankedOpenStore': 'Open store',
      'rankedReviewsAction': 'Reviews',
      'rankedSeeAll': 'See all {count}',
      'rankedShowTop': 'Show top {count}',
      'rankedSortLabel': 'Sort: {value}',
      'rankedSortPopularity': 'Rank',
      'rankedSortRating': 'Rating',
      'rankedSortNewest': 'Newest',
      'rankedSortNearest': 'Nearest',
      'rankedServiceAll': 'All services',
      'rankedServiceDelivery': 'Delivery',
      'rankedServiceInStore': 'In-store',
      // Screen 1a — the "Every store" grid under the phone board.
      'rankedGridEveryStore': 'Every store',
      'rankedGridEveryStoreIn': 'Every store in {category}',
      'categoryPageSeeAll': 'See every store in {category}',
      'categoryPageSeeAllBody':
          'Filter by open now, sort by distance or rating, and compare two side by side.',
      'categoryPageLine':
          'Places here come only from customers\' ratings and reviews.',
      'categoryPageLiveBoard': 'Live board',
      'categoryPageNearestNeedsLocation': 'Nearest needs your location.',
      'categoryPageSortNote': 'The numbers are still each store\'s place.',
      'categoryPageNotRanked': 'Not ranked yet',
      'categoryPageScore': 'Score',
      'categoryPageScoreValue': 'Score {score}',
      'categoryPageReviews': 'Reviews',
      'categoryPageDistance': 'Distance',
      'categoryPageCompareStore': 'Compare {name}',
      'categoryPageCompareRemove': 'Remove {name} from the comparison',
      'categoryPageCompareOneMore': 'Pick one more to compare',
      'categoryPageCompareTwo': 'Compare 2',
      'categoryPageCompareClear': 'Clear',
      'categoryPageCompareMax':
          'You can compare two at a time. Remove one to pick another.',
      'categoryPageCompareTitle': 'Side by side',
      'categoryPageCompareNote':
          'A place comes only from ratings and reviews. Open now and distance help you choose; they never change a place.',
      'categoryPageHoursUnknown': 'Hours not listed',
      'categoryPageLocationOff': 'Location is off',
      'categoryPageNoMatch': 'No stores match these filters',
      'settingsColorTheme': 'Colour theme',
      'colorThemeNote': 'Choose the colours the app uses. Each one works in light and dark.',
      'colorThemeMyAgora': 'MyAgora',
      'colorThemeNile': 'Nile',
      'colorThemeGarden': 'Garden',
      'colorThemeSunset': 'Sunset',
      'colorThemeRose': 'Rose',
      'colorThemeDesert': 'Desert',
      'colorThemeLavender': 'Lavender',
      'colorThemeGraphite': 'Graphite',
      'colorThemeCustom': 'Your colour',
      'colorThemeCustomTitle': 'Make your own',
      'colorThemeCustomNote': 'Slide to pick a colour. The app builds matching light and dark colours from it.',
      'colorThemeHue': 'Colour',
      'colorThemeUseCustom': 'Use this colour',
      'colorThemeReset': 'Back to MyAgora colours',
      'colorThemeSignInNote': 'The welcome and sign-in screens keep MyAgora\'s colours.',
      'colorThemeSelected': '{name}, selected',
      'compareInComparison': 'In compare',
      'discoverNewTitle': 'New on MyAgora',
      'discoverJoined': 'Joined {when}',
      'discoverReviewsTitle': 'Just reviewed',
      'discoverReviewStars': 'Rated {stars} out of 5',
      'discoverFreshTitle': 'Fresh in stores',
      'discoverRecentTitle': 'Recently viewed',
      'discoverSurpriseTitle': 'Surprise me',
      'discoverSurpriseLine': 'Open a random place, preferring one that is open now.',
      'discoverSurpriseNone': 'There are no places to show yet.',
      'discoverSurpriseFailed': 'Couldn\'t pick a place. Check your connection and try again.',
      'compareTitle': 'Compare',
      'compareOpen': 'Compare',
      'compareClear': 'Clear',
      'compareEntryTitle': 'Compare places',
      'compareEntryLine': 'Put up to 3 places side by side: rating, hours, distance and prices.',
      'compareFullNote': 'You can compare up to 3 places. Remove one to add another.',
      'compareAddStore': 'Add {name} to the comparison',
      'compareRemoveStore': 'Remove {name} from the comparison',
      'compareTrayPickMore': 'Pick one more to compare',
      'compareTrayPickedOne': '1 picked',
      'compareTrayPickedTwo': '{count} picked',
      'compareTrayPickedFew': '{count} picked',
      'compareTrayPickedMany': '{count} picked',
      'compareTrayPickedOther': '{count} picked',
      'compareEmptyTitle': 'Pick places to compare',
      'compareEmptyBody': 'Add up to 3 places from any category: tap the compare mark on a category page or a store page, or search below.',
      'compareLoadFailed': 'Couldn\'t load these places. Check your connection and try again.',
      'compareSharedNote': 'These places came from a shared link. Your own picks are unchanged.',
      'compareHonestNote': 'A tick marks a value only where it is a plain fact: more stars when every place has reviews, nearer, open now, or a higher rank on the same board. Nothing else is judged.',
      'compareAddTitle': 'Add a place',
      'compareSearchHint': 'Search places by name',
      'compareSearchNoMatch': 'No place matches that name.',
      'compareRankIn': '#{rank} in {category}',
      'compareRowHours': 'Hours',
      'compareRowService': 'Service',
      'compareRowProducts': 'Products',
      'compareRowPrices': 'Prices',
      'compareBetterHere': 'Better on this row',
      'compareOpenStore': 'Open store',
      'compareChat': 'Chat',
      'storeFormStepBasics': 'Basics',
      'storeFormStepLocation': 'Location',
      'storeFormStepReview': 'Review',
      'storeFormSubtitle': 'A few details and your store is ready for shoppers.',
      'storeFormEditSubtitle': 'Change what you need, then save.',
      'storeFormBasicsNote': 'Your name, category and photo are what shoppers see first.',
      'storeFormLocationNote': 'Where customers find you, and where your deliveries start.',
      'storeFormHoursNote': 'Shoppers see when you\'re open and how to reach you.',
      'storeFormReviewNote': 'Check your answers, then create your store.',
      'storeFormCategoryNote': 'Pick the one that fits. It tells shoppers whether you deliver or they come to you.',
      'storeFormCategoryDelivered': 'You deliver',
      'storeFormCategoryInStore': 'Customers come to you',
      'storeFormPhotoTitle': 'Store photo',
      'storeFormPhotoNote': 'One photo of your shop. It\'s the cover of your store page and your picture in the ranking.',
      'storeFormPhotoMissing': 'Add a photo of your store to continue.',
      'storeFormAddressLabel': 'Address',
      'storeFormCityLabel': 'City',
      'storeFormPhoneLabel': 'Phone',
      'storeFormPinTitle': 'Pin on the map',
      'storeFormPinMissing': 'No pin yet. Without a pin, customers can\'t get delivery or find you on the map.',
      'storeFormPinReady': 'Pinned. Customers can get delivery and find you on the map.',
      'storeFormHoursWeeklyNote': 'Shoppers see your hours, and whether you\'re open right now.',
      'storeFormHoursMissing': 'Set your opening hours.',
      'storeFormHoursNoneOpen': 'Set the times you\'re open.',
      'storeFormHoursCopyToAll': 'Use for every day',
      'storeFormHoursTextLabel': 'Hours as text',
      'storeFormHoursTextAutoNote': 'Written from your weekly hours. Change it to add something, like holiday closures.',
      'storeFormHoursTextOwnNote': 'Written by you, so changing your weekly hours won\'t change it. Clear it to have it written for you again.',
      'storeFormHoursTextEmptyNote': 'Set your weekly hours above and this is written for you.',
      'storeFormReviewHours': 'Opening hours',
      'storeFormReviewNotAdded': 'Not added',
      'storeFormReviewMissingValue': 'Not filled in yet',
      'storeFormReviewPhotoAdded': 'Photo added',
      'storeFormReviewPinSet': 'Pinned on the map',
      'storeFormReviewPinMissing': 'No pin yet',
      'storeFormReviewMissingTitle': 'Still to do',
      'storeFormReviewReady': 'Everything\'s in. Create your store when you\'re ready.',
      'storeFormReviewEditField': 'Edit {field}',
      'storeFormSubTypeSavedLater': 'Store saved. Your kind of place can\'t be kept just yet. You can pick it again later from Edit store.',
      'storeFormFinishLaterNote': 'You can come back to this from your account. What you\'ve typed here won\'t be kept.',
      'storeSubTypeLabel': 'What kind of place',
      'storeSubTypeNote': 'Pick the one that fits best. Shoppers can filter by it on the category page.',
      'storeSubTypeNotSavedYet': 'Store saved. Your kind of place can\'t be saved until a database update is applied.',
      'storeSubTypeSaveFailed': 'Store saved, but your kind of place wasn\'t. Try saving again.',
      'categoryPageType': 'Type',
      'categoryPageAllTypes': 'All',
      'storeAddToOrder': 'Add',
      'storeAddedToOrder': 'Added',
      'storeAddItemLabel': 'Add {item} to your order',
      'storeItemInOrderLabel': '{item} is in your order. Opens your cart.',
      'storeOrderTitle': 'Your order',
      'navMyBusiness': 'My business',
      'navBackToShopping': 'Back to browsing',
      'navOwnerPosts': 'Posts & chat',
      'navCollapse': 'Collapse menu',
      'navExpand': 'Expand menu',
      'orderPageNotFoundTitle': 'We couldn\'t find this order',
      'orderPageNotFoundBody': 'It may belong to another account, or it was removed. All your orders are in My orders.',
      'ownerPostsTitle': 'Posts & chat',
      'ownerPostsIntro': 'Show customers what you offer, and answer their messages.',
      'ownerPostsTabPosts': 'Posts',
      'ownerPostsTabChat': 'Chat',
      'ownerPostsYours': 'Your posts',
      'ownerPostsEmptyTitle': 'No posts yet',
      'ownerPostsEmptyBody': 'Your first post shows customers what you offer. It appears in the Feed and on your page.',
      'ownerPostsChatIntro': 'Messages from customers. Only you and the customer see them.',
      'ownerPostsChatEmpty': 'No messages yet',
      'ownerPostsChatEmptyBody': 'When a customer writes to you from your page or one of your posts, the conversation shows up here.',
      'ownerPostsChatEmptyCta': 'Write a post',
      'dashboardSellingTitle': 'What is selling',
      'dashboardSellingNote': 'Items from your orders in the last 30 days, most ordered first. Cancelled orders are not counted.',
      'dashboardSellingUnitsOne': '1 ordered',
      'dashboardSellingUnitsTwo': '2 ordered',
      'dashboardSellingUnitsFew': '{count} ordered',
      'dashboardSellingUnitsMany': '{count} ordered',
      'dashboardSellingUnitsOther': '{count} ordered',
      'dashboardSellingEmptyTitle': 'No orders in the last 30 days',
      'dashboardSellingEmptyBody': 'The items ordered most will show here.',
      'dashboardSellingNoItems': 'Your orders in the last 30 days did not record which items were in them.',
      'dashboardSellingRevenueNote': 'Amounts are the item prices charged on each order, delivery not included.',
      'categoryPageArea': 'Area',
      'categoryPageAllAreas': 'All areas',
      'nearMeOpenNowEmptyShowAll': 'Show everything nearby',
      'nearMeCategoryEmpty': 'No {category} near you yet.',
      'nearMeCategoryEmptyShowAll': 'Show all nearby',
      'homeFeedTitle': 'From local businesses',
      'homeFeedVideo': 'Video',
      'homeTagline': 'Stay alive, stay local.',
      'homeIdeaLine': 'Here, a business is seen because of what its customers say, not because it paid for ads.',
      'homeHowEarnedLink': 'How a place is earned',
      'homeNearTitle': 'Near you, open now',
      'homeNearPromptTitle': 'See what\'s open near you',
      'homeNearPromptBody': 'Share your location to list the closest places that are open right now.',
      'homeDoTitle': 'What you can do here',
      'homeDoCompareTitle': 'Compare two places',
      'homeDoCompareLine': 'Pick a category, then put two places side by side.',
      'homeDoOrderTitle': 'Order for delivery or pickup',
      'homeDoOrderLine': 'Order from one place and see the status it sets.',
      'homeDoChatTitle': 'Chat with a business',
      'homeDoChatLine': 'Ask a business your question in a chat.',
      'homeOrderBannerTitle': 'Your order',
      'homeOrderBannerStatus': '{business}: {status}',
      'homeOrderBannerCta': 'See your order',
      'homeOrderBannerCtaMany': 'See your orders',
      'navDiscover': 'Discover',
      'ownerNavPage': 'Page',
      'ownerNavOffer': 'What you offer',
      'ownerNavInsights': 'Insights',
      'earnedTitle': 'How a place is earned',
      'earnedAnswer': 'On MyAgora, a business is seen because of what its customers say.',
      'earnedStepsTitle': 'How it works',
      'earnedStep1Title': 'Customers rate and review',
      'earnedStep1Body': 'A business’s place in its category comes only from its customers’ ratings and reviews.',
      'earnedStep2Title': 'More reviews, more weight',
      'earnedOneReview': 'One five-star review can’t buy the top spot.',
      'earnedStep3Title': 'Recent and helpful reviews add a little',
      'earnedStep4Title': 'Nobody can pay for a place',
      'earnedStep4Body': 'Not the business, not anyone. Money doesn’t enter it.',
      'earnedStep5Title': 'Open to everyone',
      'earnedStep5Body': 'Every business page shows how its place was built.',
      'earnedSeeExample': 'See an example',
      'earnedExampleA': 'Business A',
      'earnedExampleB': 'Business B',
      'earnedExampleSameRating': 'Same rating',
      'earnedExampleReviews': 'Reviews',
      'earnedExampleOneReview': 'One review',
      'earnedExampleManyReviews': 'Many reviews',
      'earnedExampleLess': 'Counts for less, for now',
      'earnedExampleMore': 'Counts for more',
      'earnedExampleCaption': 'An illustration, not real figures.',
      'earnedForWeight': 'How much the rating counts',
      'earnedNotCountTitle': 'What doesn’t count',
      'earnedNotCountAds': 'Ads',
      'earnedNotCountPayment': 'Payment of any kind',
      'earnedNotCountPrice': 'Price',
      'earnedNotCountDistance': 'Distance',
      'earnedNotCountOrders': 'Orders',
      'earnedNotCountFollowers': 'Social media followers',
      'earnedNotCountEngagement': 'Likes, views or engagement',
      'earnedForTitle': 'How {business} earned its place',
      'earnedRankIn': '#{n} in {cat}',
      'earnedOpenBusiness': 'Open {business}',
      'earnedMadeOf': 'What the score is made of',
      'earnedFull': 'Rating counts at full strength',
      'earnedBuilding': 'Rating still building',
      'earnedScaleFew': 'Few reviews',
      'earnedScaleMany': 'Many reviews',
      'earnedFewTitle': 'Only a few reviews so far',
      'earnedFewBody': 'So its rating counts for less for now.',
      'earnedForRecent': 'Recent reviews',
      'earnedActivityBonus': 'activity bonus',
      'earnedRecentNote': 'Reviews from the last 30 days add a little. Old reviews never expire; a quiet business just misses the extra.',
      'earnedForHelpful': 'Helpful votes',
      'earnedHelpfulBonus': 'helpful bonus',
      'earnedHelpfulNote': 'Reviews other customers mark helpful add a little.',
      'earnedReadReviews': 'Read the reviews',
      'earnedGeneralLink': 'How places are earned, in general',
      'storeTabPosts': 'Posts',
      'feedHowEarned': 'How it earned its place',
      'feedSeeWhatItOffers': 'See what it offers',
      'rankedGridEmptyTitle': 'No stores match this view',
      'rankedGridEmptyBodyAll':
          'Try another sort or filter to see more stores.',
      'rankedGridEmptyBodyCategory':
          'Try another category or remove a filter to see more stores.',
      'rankedGridResetFilters': 'Reset filters',
      'rankedGridErrorTitle': 'Stores unavailable',
      'rankedGridErrorBody':
          'We could not load stores right now. Try again in a moment.',
      'rankedGridServiceType': 'Service type',
      'rankedGridLocalBusiness': 'Local business',
      // Desktop Ranked (3a): the masthead's sort and service controls sort and
      // filter the store list under the board; the board stays in rank order.
      'rankedDeskGridScopeNote':
          'Sort and service type apply to this list, not to the ranked board above.',
      'arFixAImageUnavailable': 'Image unavailable',
      'arFixAOrderStatusReady': 'Ready',
      'rankedMovingNow': 'Moving now',
      // Deliberately not "last hour": `rankDelta` is measured against the
      // last update that changed the board's order, so the only window it can
      // honestly name is the last update.
      'rankedMovingNowWindow': 'on the last update',
      'rankedClimbing': 'climbing',
      'rankedSliding': 'sliding',
      'rankedRankedTileLabel': 'ranked',
      'rankedNothingMovedBody':
          'No store changed position on the last update. A held board is the ordinary state, not a stalled one.',
      'rankedRankHash': '#{rank}',
      'rankedEarnsTitle': 'How a store earns its place',
      'rankedEarnsRating':
          "Rating counts more as reviews accumulate — full weight lands around nine reviews, so one glowing review can't buy the top spot.",
      'rankedEarnsActivity':
          'Recent activity adds up to +0.20. Old reviews never expire — a quiet store just forgoes the bonus.',
      'rankedEarnsHelpful':
          'Reviews other shoppers mark helpful add up to +0.30.',
      'rankedThisMonth': 'This month',
      // Screen 1e — Near me, map-first.
      'nearMeSearchHint': 'Search stores near you',
      'nearMeSheetEyebrow': 'Stores by rank',
      'nearMeStoreCountOne': '1 store',
      'nearMeStoreCountOther': '{count} stores',
      'nearMeLeaderLegend': 'The filled pin leads the ranking',
      'nearMeNoDistances': 'Turn on location to see distances',
      'nearMeNoMappedStores': 'No store here has map coordinates yet',
      // Screen 4e — Near me, desktop.
      'nearMeSortBestRanked': 'Best ranked',
      'nearMeOpenStore': 'Open store',
      'nearMeDirections': 'Directions',
      'nearMeZoomIn': 'Zoom in',
      'nearMeZoomOut': 'Zoom out',
      // Screens 9b / 8f — Near me by distance, and without a location.
      'nearMeV2ShopCountOne': '1 shop',
      'nearMeV2ShopCountOther': '{count} shops',
      'nearMeV2FromArea': 'from {area}',
      'nearMeV2SearchShops': 'Search nearby shops by name',
      'nearMeV2SearchHint': 'Shop name',
      'nearMeV2CloseSearch': 'Close search',
      'nearMeV2ChangeLocation': 'Change location',
      'nearMeV2FullMap': 'Full map',
      'nearMeV2BackToList': 'Back to list',
      'nearMeV2HideMap': 'Hide map',
      'nearMeV2ShowMap': 'Show map',
      'nearMeV2MapUnavailable': 'Map unavailable',
      'nearMeV2HoursAsWritten': 'Hours as written: {hours}',
      'nearMeV2NoHours': 'No hours given',
      'nearMeV2Go': 'Go',
      'nearMeV2GoTo': 'Directions to {name}',
      'nearMeV2UnitMetres': 'm',
      'nearMeV2UnitKilometres': 'km',
      'nearMeV2MetresSpoken': '{count} metres',
      'nearMeV2KilometresSpoken': '{count} kilometres',
      'nearMeV2NoNameMatch': 'No nearby shop has that name',
      'nearMeV2PermissionHeadline': 'Turn on location\nand three things change',
      'nearMeV2ReasonDistanceTitle': 'Distances appear here',
      'nearMeV2ReasonDistanceBody': "Until then we won't guess one",
      'nearMeV2ReasonFeeTitle': 'Delivery fees become real',
      'nearMeV2ReasonFeeBody':
          "Each store's fee is worked out from its distance to you",
      'nearMeV2ReasonSharedTitle': 'Same location, used everywhere',
      'nearMeV2ReasonSharedBody':
          "Checkout and the board's distances use it too",
      'nearMeV2UseMyLocation': 'Use my location',
      'nearMeV2TypeAddress': 'Type an address instead',
      'nearMeV2LocationDenied':
          'Location access was refused. Allow it in your browser or device settings.',
      'nearMeV2LocationServicesOff':
          'Location services are off. Turn them on to see distances.',
      'nearMeV2LocationFailed': "Your location didn't come through. Try again.",
      'nearMeV2FallbackEyebrow': 'Meanwhile — ranked',
      'nearMeV2NoDistance': 'no distance',
      'nearMeV2AddressTitle': 'Type an address',
      'nearMeV2AddressHint': 'Street, area, city',
      'nearMeV2AddressFind': 'Find this address',
      // Screen 2i — onboarding, role selection.
      'roleWhichSideTitle': 'Which side of the market are you on?',
      'roleSwitchLaterBody':
          'Shoppers can open a store later from their account. Store owners set up their store next.',
      'roleRunStoreTitle': 'I run a store',
      'roleRunStoreBody':
          'Get discovered through the ranking, post to the feed, and run orders end to end.',
      'roleShopTitle': "I'm here to shop",
      'roleShopBody':
          'See the ranking of local stores, follow the ones you like, order delivery or pick up in store.',
      'roleContinueLabel': 'Continue',
      'roleChooseOneHint': 'Choose one to continue.',
      'roleContinueAsShopper': 'Continue as shopper',
      'roleContinueAsStore': 'Continue as store owner',
      'roleNextForShopper':
          'Next: your name. Phone, city, photo and what you shop for are optional.',
      'roleNextForStore':
          'Next: your store\'s name, category, photo, address, map pin and opening hours.',
      'rolePreparingTitle': 'Preparing your account',
      'rolePreparingBody': 'Checking your saved role before we ask anything.',
      'roleVerifyFailedTitle': 'We could not check your account yet',
      'roleVerifyFailedBody':
          'Retry and we will fetch your profile again. Nothing has been saved.',
      'roleWelcomeBackTitle': 'Welcome back',
      'roleWelcomeBackBody': 'You already chose. Taking you there now.',
      'roleSaveFailedTitle': 'Could not save your choice',
      // Screen 4h — onboarding, role selection, desktop. The value panel is a
      // public claim: MARKETING_BRIEF.md §8 governs it. No "live" (nothing
      // writes ranking scores in production) and no helpful-reviews clause
      // (that term is 0 until 20260910_wire_review_helpful.sql is applied).
      'roleValueHeadline':
          'The local brands worth knowing — ranked by real customers.',
      'roleValueBody':
          "Not by ad spend. A store's place on the board comes from its ratings, weighted by how many people left them, and from how recently people reviewed it.",
      // Sits under a numeral computed from the confidence term in
      // lib/ui/reviews/realtime_ranking_service.dart (9 today). Change the
      // formula and re-read this sentence.
      'roleValueReviewsLabel':
          'reviews before a rating counts at full strength',
      'roleValueRtlLabel': 'full right-to-left support',
      'roleStoreGetsRank': 'Your rank and how to climb',
      'roleStoreGetsOrders': 'Orders and products',
      'roleShopGetsBoard': 'The board, by category',
      'roleShopGetsNearby': 'Stores near you',
      // The customer profile step — the screen 2i's shopper card promises
      // ("your name, city, and favourite categories"), in
      // lib/Widgets/Froms/user_profile_form.dart.
      //
      // The city and the categories are written to `users.metadata`, and
      // nothing reads them yet: the ranking is computed from reviews, and the
      // discovery city filter is session state that starts at 'All'. So their
      // notes say what is kept and what is not filtered, rather than promising
      // a personalisation that does not exist. The phone's note claims only
      // what screen 2e already relies on — `orders` carries no contact, so the
      // profile is how a store reaches a shopper about an order.
      'customerSetupTitle': 'A little about you',
      'customerSetupSubtitle':
          'Your name is what a store sees on an order. Everything else is optional.',
      'customerSetupPhotoChange': 'Change photo',
      'customerSetupPhotoNote':
          'Optional. You can add one later from your profile.',
      'customerSetupPhotoFailed': 'We could not open your photos.',
      'customerSetupNameRequired': 'Add your name to continue.',
      'customerSetupPhoneNote':
          'Kept on your profile so a store can reach you about an order.',
      'customerSetupCityNote': 'Optional — kept on your profile.',
      'customerSetupCategoriesTitle': 'What you shop for',
      'customerSetupCategoriesNote':
          'Pick as many as you like. They are kept on your profile; the ranking and search are not filtered by them yet.',
      'customerSetupCta': 'Complete setup',
      'customerSetupSaving': 'Saving your profile…',
      'customerSetupUploading': 'Uploading your photo…',
      'customerSetupSaved': "You're all set",
      'customerSetupSaveFailedTitle': 'Could not save your profile',
      'customerSetupUnconfirmed':
          'Your profile was saved, but we could not confirm your account setup. Please try again.',
      'customerSetupSwitchLink': 'Not a shopper? Set up a store instead',
      'customerSetupSwitchTitle': 'Switch to a store account?',
      'customerSetupSwitchBody':
          'You will set up your store next instead of your shopper profile. Until the store is created, you can switch back from the setup page.',
      'customerSetupSwitchConfirm': 'Switch to a store',
      'customerSetupSwitchFailed':
          'We could not switch your account right now. Please try again.',
      'customerSetupSwitched': 'Your account is set to a store.',
      'customerSetupSettingsTitle': 'Profile settings',
      'customerSetupSettingsSubtitle': 'Keep your details up to date.',
      // Screen 2b — Store profile (cover, stat tiles, action pills, sections).
      'storeRankEyebrow': 'RANK',
      'storeScoreEyebrow': 'SCORE',
      'storeDistanceEyebrow': 'DISTANCE',
      'storeRankedInLive': 'in {category}, live',
      'storeRankedOverallLive': 'ranked overall, live',
      'storeMovedUpThisMonth': 'Up {count} since last month',
      'storeMovedDownThisMonth': 'Down {count} since last month',
      'storeServiceDelivery': 'Delivery available',
      'storeServiceInStore': 'In store only',
      'storeChatAction': 'Chat',
      'storeKmUnit': 'km',
      'storeChatUnavailable': 'Could not open chat right now.',
      'storeProfileMissingTitle': 'This store is not available',
      'storeProfileMissingBody':
          'The link may be out of date, or the store may have been removed.',
      // Screen 4b — Store profile, desktop.
      'storeChatWithStore': 'Chat with the store',
      'storeAllCategories': 'All categories',
      'storeScoreTileLabel': 'score',
      // Screen 1d — Product detail (media, price, store standing, CTA dock).
      'productReviewsTile': 'Reviews',
      'productFromYou': 'From you',
      'productStoreCityTile': 'Store city',
      'productBuyNow': 'Buy now',
      // Screen 4a — product detail, desktop.
      'productMoreFromStore': 'More from this store',
      'productAllProductsCount': 'All {count} products',
      'productInStock': 'In stock',
      'productInStorePickup': 'In-store pickup',
      'productNoDescription':
          'The store has not written a description for this product yet.',
      'productLinkCopied': 'Link copied',
      'productSignInToSave': 'Sign in to save products.',
      'productMissingTitle': 'This product is not available',
      'productMissingBody':
          'The link may be out of date, or the product may have been removed.',
      // Repairs, found while building screen 2g. The language and theme keys
      // had getters but no entry in *either* map, so they rendered an empty
      // string everywhere — including on the live Settings page. The settings
      // and myOrders keys existed in Arabic only. The fallbacks at those call
      // sites never fired: _translate returns '', not null.
      //
      // Key names are written unquoted in this comment on purpose. A string
      // literal here would show up in the grep that checks each key appears
      // exactly three times, and that grep is what catches a missing Arabic
      // entry before it ships.
      'settings': 'Settings',
      'myOrders': 'My orders',
      'language': 'Language',
      'theme': 'Theme',
      // Screen 2g — You (profile card, tile grid, reviews callout, settings).
      'youEditAction': 'Edit',
      'youAddYourName': 'Add your name',
      'youFavouritesLabel': 'Favourites',
      'youSavedNone': 'Nothing saved yet',
      'youSavedOne': '1 saved',
      'youSavedMany': '{count} saved',
      'youOrdersActiveNone': 'No active orders',
      'youOrdersActiveOne': '1 active',
      'youOrdersActiveMany': '{count} active',
      'youCartNone': 'Cart is empty',
      'youCartOne': '1 item',
      'youCartMany': '{count} items',
      'youChatsNone': 'All caught up',
      'youChatsOne': '1 unread',
      'youChatsMany': '{count} unread',
      'youReviewsTitle': 'Your reviews move the board',
      'youReviewsBody':
          '{reviews} written · {helpful} shoppers found them helpful, which counted toward those stores\' rank.',
      'youReviewsBodyNoHelpful':
          '{reviews} written, counting toward those stores\' rank.',
      'youReviewsOneWritten': 'One review',
      'youReviewsManyWritten': '{count} reviews',
      'youReviewsEmptyTitle': 'Reviews are what move the board',
      'youReviewsEmptyBody':
          'You have not written one yet. A review after an order counts toward that store\'s rank.',
      'youSwitchToBusiness': 'Switch to Business',
      'youSignOutConfirmTitle': 'Sign out?',
      'youSignOutConfirmBody':
          'Your favourites, orders and cart stay on your account.',
      'youLoadFailedTitle': 'Could not load your account',
      'youLoadFailedBody':
          'Retry and we will fetch it again. Nothing has been changed.',
      // Screen 1c — Search (products and stores, never mixed).
      'searchSplitHint': 'Search products and stores',
      'searchClearQuery': 'Clear search',
      'searchSegmentProducts': 'Products',
      'searchSegmentStores': 'Stores',
      'searchCountsSummary': '{products} products · {stores} stores',
      'searchOrderBestRanked': 'Best ranked',
      'searchOrderNewest': 'Newest',
      'searchOrderPriceLowHigh': 'Price: low first',
      'searchOrderPriceHighLow': 'Price: high first',
      'searchOrderTooltip': 'Change order',
      'searchFilterPrice': 'Price',
      'searchFilterCategory': 'Category',
      'searchFilterLocation': 'Location',
      'searchPriceUnder': 'Under {max} EGP',
      'searchPriceBetween': '{min}–{max} EGP',
      'searchClearFilter': 'Clear {filter}',
      'searchPromotedEyebrow': 'Top-ranked store for this search',
      'searchPromotedRankInCategory': 'in {category}',
      'searchPromotedRankOverall': 'ranked overall',
      'searchOpenStore': 'Open',
      'searchStoreMatchesOne': '1 matching product',
      'searchStoreMatchesOther': '{count} matching products',
      'searchStoreMatchedByName': 'Matched by name',
      'searchStoreUnranked': 'Not ranked yet',
      'searchNoProductsTitle': 'No products match',
      'searchNoProductsBody':
          'Stores still match this search. Switch to Stores to see who they are.',
      'searchNoStoresTitle': 'No stores match',
      'searchNoStoresBody':
          'Products still match this search. Switch to Products to see them.',
      'searchNothingTitle': 'Nothing matches',
      'searchNothingBody': 'Try fewer words, or clear one of the filters.',
      'searchResultsUnavailable': 'Results are unavailable right now.',
      'searchAddToCartFailed':
          'Could not add this product to the cart right now.',
      'searchAddToCartPending': 'Checking your session…',
      // Screen 3b — the desktop filter rail.
      'searchFiltersTitle': 'Filters',
      'searchFiltersClearAll': 'Clear all',
      'searchFilterPriceEgp': 'Price, EGP',
      'searchFilterService': 'Service',
      'searchServiceDeliveryOnly': 'Search covers delivery products only.',
      'searchLocationAll': 'All locations',
      'searchFilterStanding': 'Store standing',
      'searchStandingTopTen': 'Top 10 only',
      'searchStandingUnavailable':
          'No store matching this search carries a rank yet.',
      'searchQueryHeading': '“{query}”',
      'searchAllResultsHeading': 'All results',
      // Search 9a — the goods, no rank. Prefix `searchGrid`.
      'searchGridItemsOne': '1 item',
      'searchGridItemsOther': '{count} items',
      'searchGridStoresOne': '1 store',
      'searchGridStoresOther': '{count} stores',
      // Arabic plural forms (see `_countPhrase`). English has no dual or
      // counted-noun cases, so these repeat the Other text for parity only.
      'rankedReviewCountTwo': '{count} reviews',
      'rankedReviewCountFew': '{count} reviews',
      'rankedReviewCountMany': '{count} reviews',
      'nearMeStoreCountTwo': '{count} stores',
      'nearMeStoreCountFew': '{count} stores',
      'nearMeStoreCountMany': '{count} stores',
      'nearMeV2ShopCountTwo': '{count} shops',
      'nearMeV2ShopCountFew': '{count} shops',
      'nearMeV2ShopCountMany': '{count} shops',
      'searchStoreMatchesTwo': '{count} matching products',
      'searchStoreMatchesFew': '{count} matching products',
      'searchStoreMatchesMany': '{count} matching products',
      'searchGridItemsTwo': '{count} items',
      'searchGridItemsFew': '{count} items',
      'searchGridItemsMany': '{count} items',
      'searchGridStoresTwo': '{count} stores',
      'searchGridStoresFew': '{count} stores',
      'searchGridStoresMany': '{count} stores',
      'rankedGridStoreCountOne': '1 store',
      'rankedGridStoreCountOther': '{count} stores',
      'rankedGridStoreCountTwo': '{count} stores',
      'rankedGridStoreCountFew': '{count} stores',
      'rankedGridStoreCountMany': '{count} stores',
      'searchGridSortTitle': 'Sort by',
      'searchGridSortCheapest': 'Cheapest first',
      'searchGridSortMostExpensive': 'Most expensive',
      'searchGridSortClosest': 'Closest',
      'searchGridNothingMatched': 'Nothing matched “{query}”',
      'searchGridNothingBody': 'Try a shorter word, or check the spelling.',
      'searchGridClearFilters': 'Clear filters',
      'searchGridOfflineTitle': 'Couldn’t reach the shops',
      'searchGridTryAgain': 'Try again',
      // Screen 2e — cart & checkout.
      //
      // `userNotAuthenticated` and `orderPlacedSuccessfully` are not new. They
      // shipped with an Arabic entry and a getter and no English one, so
      // `_translate` has been returning '' to every English reader since — the
      // exact bug the brief warns about, on the screen where money changes
      // hands. Both are used by `ui/checkout/checkout.dart`.
      'userNotAuthenticated': 'You are not signed in',
      'orderPlacedSuccessfully': 'Order placed',
      'checkoutItemsNone': 'No items',
      'checkoutItemsOne': '1 item',
      'checkoutItemsMany': '{count} items',
      'checkoutLineDelivery': 'delivery',
      'checkoutLinePickup': 'in-store pickup',
      'checkoutLineQuantity': '× {count}',
      'checkoutStepContact': 'Contact',
      'checkoutStepPayment': 'Payment',
      'checkoutAddressHint': 'Street, building, floor',
      'checkoutFeeByDistance': 'Delivery fee, by distance',
      'checkoutFeeStraightLine': '{km} km, straight line',
      'checkoutFeeFromCurrentLocation':
          '{km} km from your current location, straight line',
      'checkoutFeeLocating': 'Finding the address…',
      'checkoutAddressNotFound':
          'We couldn\'t find that address. Add the area and city, or use your location.',
      'checkoutAddressLookupUnavailable':
          'Typed addresses can\'t be located here yet. Use your location to price delivery.',
      'checkoutAddressLookupFailed':
          'Couldn\'t look up that address just now. Try again, or use your location.',
      'checkoutLocationFoundTypeStreet':
          'Location found. Type your street and building so the courier can find you.',
      'checkoutLocationDenied':
          'Location access was refused. Allow it in your browser or device settings, or type your address.',
      'checkoutLocationServicesOff':
          'Location services are off. Turn them on, or type your address.',
      'checkoutFeeNeedsAddress':
          'Add your address and delivery is priced by distance.',
      'checkoutFeeNoStoreLocation':
          'This store has no location on file, so delivery cannot be priced.',
      'checkoutFeePending': 'Not priced yet',
      'checkoutCashOnly': 'Cash on delivery — the only method live today',
      'checkoutSubtotal': 'Subtotal',
      'checkoutTotalNotFinal': 'Not final until delivery is priced.',
      'checkoutCourierNote':
          'You pay the courier in cash on arrival. The order the store receives records the items; delivery is settled at the door.',
      'checkoutPlaceOrder': 'Place order',
      'checkoutEmptyTitle': 'Nothing to check out',
      'checkoutEmptyBody': 'Add something to your cart and it appears here.',
      'checkoutLoadFailedBody':
          'Your cart could not be loaded. Try again — nothing has been ordered.',
      'checkoutOrderPlacedBody': 'Order {number} is with the store.',
      'checkoutOrderPlacedBodyNoNumber': 'Your order is with the store.',
      // ── Screen 4c, Checkout on desktop ────────────────────────────────
      // `orderSummary` shipped with an Arabic entry and a getter and no
      // English one, so it rendered '' to English readers; 4c uses it.
      'orderSummary': 'Order summary',
      'checkoutDesktopHeading': '{items} from {store}',
      'checkoutSplitAllDelivery':
          'All for delivery. The fee is priced by distance from the store to your address.',
      'checkoutSplitAllPickup':
          'All for in-store pickup, so no delivery fee applies.',
      'checkoutSplitMixed':
          '{delivery} for delivery and {pickup} for in-store pickup. They go to the store as one delivery order to your address, with one delivery fee.',
      'checkoutSubtotalItems': 'Subtotal, {items}',
      'checkoutPlacedNote':
          'When the order goes through, you see its number here and the store sees the order in its dashboard.',
      // ── The cart (`ui/pages/User/delivery_cart.dart`) ──────────────────
      // The cart is the step before 2e and borrows its vocabulary: the
      // figure it prints is `checkoutSubtotal` / `checkoutSubtotalItems`,
      // its empty and failed states are `checkoutEmptyBody` and
      // `checkoutLoadFailedBody`, and its action is `checkout`. Only these
      // five are new, and each says something 2e has no occasion to say.
      'cartGoodsOnlyNote':
          'Goods only. Delivery is priced at checkout, from your address.',
      'cartBlockedGeneric':
          'Something in your cart can\'t be ordered right now.',
      'cartQuantityFailed':
          'The quantity could not be updated. Your cart is unchanged.',
      'cartIncreaseQuantity': 'Add one',
      'cartDecreaseQuantity': 'Remove one',
      // ── Screen 2f, Orders ─────────────────────────────────────────────
      'ordersTabActive': 'Active',
      'ordersTabCompleted': 'Completed',
      'ordersStatusPreparing': 'Preparing',
      'ordersStatusOnTheWay': 'On the way',
      'ordersStagePlaced': 'Placed',
      'ordersStagePickedUp': 'Picked up',
      'ordersItemsOne': '1 item',
      'ordersItemsMany': '{count} items',
      'ordersActiveEmptyTitle': 'No orders on the way',
      'ordersActiveEmptyBody':
          'An order you place shows its progress here until it arrives.',
      'ordersCompletedEmptyTitle': 'Nothing finished yet',
      'ordersCompletedEmptyBody':
          'Delivered and cancelled orders stay here, with what you paid.',
      'ordersDetailsTitle': 'Order details',
      'ordersReferenceLabel': 'Order reference',
      'ordersPaymentLabel': 'Payment',
      'ordersNoTimelineForCancelled': 'This order was cancelled.',
      // A refunded or returned order did not end the way a cancelled one did —
      // one of them arrived first — so it gets its own, neutral sentence.
      'ordersNoTimelineForClosed': 'This order is closed.',
      'ordersStatusRefunded': 'Refunded',
      'ordersStatusReturned': 'Returned',
      // What an order row says when `_enrichOrders` could not resolve the
      // product. It is the twin of `storeUnavailable`, and it exists because
      // the repository writes its own English sentence into the row and both
      // order screens printed it as if it were a name.
      'ordersProductUnavailable': 'Product unavailable',
      // The straight-line distance a recorded delivery fee was priced on.
      'ordersDeliveryDistance': '{km} km',
      // Under a total that already has the carriage in it.
      'ordersTotalIncludesDelivery': 'includes delivery',
      // Screen 4f — Account, desktop. Under the rail's Business switch.
      'accountBusinessCaption':
          "Your store's rank, orders and reviews are on the other side.",
      // Screen 2h — Business dashboard. The score formula as a growth tool.
      'dashboardModeEyebrow': 'Business mode',
      'dashboardSwitchToShopping': 'Switch to shopping',
      'dashboardYourStore': 'Your store',
      'dashboardRankEyebrow': 'Your rank',
      'dashboardRankedIn': 'in {category}',
      'dashboardRankedOverall': 'overall',
      'dashboardScoreEyebrow': 'Score',
      'dashboardOutOfFive': 'of 5.0',
      'dashboardOrdersEyebrow': 'Orders',
      'dashboardToday': 'today',
      'dashboardClimbTitle': 'How to climb from #{rank}',
      'dashboardClimbTitleUnranked': 'How ranking works',
      'dashboardRatingWeightTerm': 'Rating weight',
      'dashboardRatingWeightNote':
          'Your {score} carries only part of its weight until nine reviews — {count} to go.',
      'dashboardFreshnessTerm': 'Recent-activity bonus',
      'dashboardHelpfulnessTerm': 'Helpful-review bonus',
      'dashboardOfWord': 'of',
      'dashboardOfCap': '{value} of {cap}',
      'dashboardGainRatingWeight':
          'Your biggest remaining gain is reviews. Nine is where a rating carries its full weight in the ranking, and you need {count} more.',
      'dashboardGainHelpfulness':
          'Your biggest remaining gain is reviews other shoppers mark helpful. Volume alone will not help — rating weight is already maxed at {count} reviews.',
      'dashboardGainFreshness':
          'Your biggest remaining gain is a review written recently. Volume alone will not help — rating weight is already maxed at {count} reviews.',
      'dashboardGainNone':
          'Every bonus in the formula is at its ceiling. From here the score moves only on a higher average rating.',
      'dashboardNoReviewsBody':
          'Nothing has been measured yet. Ranking starts with reviews, and nine is where a rating carries its full weight — that is the whole distance to competing.',
      'dashboardRunTheStore': 'Run the store',
      'dashboardAddProduct': 'Add product',
      'dashboardNewPost': 'New post',
      'dashboardAnalytics': 'Analytics',
      'dashboardEditProfile': 'Edit profile',
      'dashboardTables': 'Tables',
      'dashboardOpenOrders': '{count} still open',
      'dashboardUnavailableTitle': 'Could not load your store',
      'dashboardUnavailableBody':
          'Retry and we will fetch it again. Nothing has been changed.',
      // Screen 3c — Business dashboard, desktop.
      'dashboardOverview': 'Overview',
      'dashboardRankLive': 'rank updates as reviews land',
      'dashboardOrdersTodayEyebrow': 'Orders today',
      'dashboardOpenInQueue': '{count} open in the queue',
      'dashboardQueueClear': 'Nothing open',
      'dashboardOfStoresIn': 'of {count} stores in {category}',
      'dashboardOfStoresOverall': 'of {count} stores overall',
      'dashboardLiveBreakdown': 'live score breakdown',
      'dashboardRatingWeightMaxed': 'Rating weight — maxed at {count} reviews',
      'dashboardFullStrength': 'full strength',
      'dashboardOpenOrdersTitle': 'Open orders',
      'dashboardNoOpenOrders':
          'Nothing waiting. New orders appear here the moment they are placed.',
      'dashboardOrdersUnavailable': 'Orders could not be loaded right now.',
      'dashboardAccept': 'Accept',
      'dashboardAcceptFailed':
          'Could not accept the order. Nothing was changed.',
      'dashboardGoodsOnly': 'goods only',
      'dashboardNewestReview': 'Newest review',

      // Screen 2c — Reviews (score anatomy, mentions, helpful).
      'reviewHelpfulAction': 'Helpful',
      'reviewHelpfulLiftsRank':
          "Helpful votes lift this store's rank, up to +0.30",
      'reviewsInLastThirtyDays': '{count} in the last 30 days',
      'reviewsFreshnessBonusEarned': 'freshness bonus earned',
      'reviewsBeTheFirst': 'Be the first to share your experience',
      'reviewsSortMostHelpful': 'Most helpful',
      'reviewsSortLowestRated': 'Lowest rated',
      'reviewsSortTooltip': 'Sort reviews',
      'reviewsStarBreakdown': '{stars} stars, {count} reviews',
      'reviewsMentionedIn': 'Mentioned in {count} reviews: {phrase}',

      // Screen 4g — Store reviews, desktop.
      'reviewsWhatPeopleMention': 'What people mention',
      'reviewsMentionsNote':
          'Read from review wording in English and Arabic. It describes what people say and does not change the score.',
      'reviewReply': 'Reply',
      'reviewReplyEdit': 'Edit reply',
      'reviewReplyDelete': 'Delete reply',
      'reviewReplyHint': 'Write a public reply to this review',
      'reviewReplySend': 'Post reply',
      'reviewReplyFromBusiness': 'Reply from the business',
      'reviewReplyPublicNote':
          'Everyone can read your reply. It does not change your score.',
      'reviewReplySaveFailed': 'Your reply was not saved. Try again.',
      'reviewReplyDeleted': 'Reply deleted',
      'reviewOwnerCannotReview':
          'You can\'t review your own business. You can reply to its reviews.',
      'productManagerCafeNote':
          'Your café\'s items are edited in the menu, the one list the till and the QR menu read.',
      'productAvailableToOrder': 'Available to order',
      'postPublish': 'Post',
      'productFormAddButton': 'Add product',
      'productPhotoLabel': 'Photo',
      'productDeleteAction': 'Delete this product',
      'orderHandToCourier': 'Hand to courier',
      'orderCourierTakesOver':
          'The courier app takes it from here and marks it delivered.',
      'reviewsAllStars': 'All stars',
      'reviewsStarFilterTooltip': 'Filter by stars',

      // The store's fulfilment ladder — screen 3c's order queue and the
      // store-facing /OrderDetail page.
      'storeOrderUpdateStatus': 'Update status',
      'storeOrderMarkConfirmed': 'Mark as confirmed',
      'storeOrderMarkPreparing': 'Mark as preparing',
      'storeOrderMarkOutForDelivery': 'Mark as out for delivery',
      'storeOrderMarkDelivered': 'Mark as delivered',
      'storeOrderMarkCollected': 'Mark as collected',
      'storeOrderCancelAction': 'Cancel order',
      'storeOrderCancelTitle': 'Cancel this order?',
      'storeOrderCancelBody':
          'The shopper is told the order was cancelled, and this cannot be undone.',
      'storeOrderKeepOrder': 'Keep order',
      'storeOrderStatusUpdated': 'Order status updated',
      'storeOrderStatusFailed': 'Could not update the order status',
      'storeOrderNoNextStep': 'This order has no next step here.',
      'orderGoodsSubtotal': 'Goods subtotal',
      'orderGoodsOnlyNote':
          'No delivery fee is recorded on this order, so this is the goods alone.',
      'dashboardInclDelivery': 'incl. delivery',

      // ── The merchant content forms ───────────────────────────────────────
      // No spec screen covers add-product, edit-product, compose-post or the
      // catalogue groups; they extend the system. Wording states what each
      // control actually decides — stock is the number every screen reads,
      // and fulfilment is what tells checkout whether an order travels.
      'productFormTitle': 'List a product',
      'productFormSubtitle':
          'What shoppers see on the board, in search, and on your store page.',
      'productSectionBasics': 'The product',
      'productSectionBasicsNote':
          'The name and the description are both searched, so write them the way a shopper would ask for the thing.',
      'productSectionPricing': 'Price and stock',
      'productSectionPricingNote':
          'Both reach the shopper directly: the price is what checkout charges, and the stock is what the product page and the cart allow.',
      'productSectionCategory': 'Where it belongs',
      'productSectionCategoryNote':
          'Your own catalogue groups. They are the tabs in your product manager and the sections on your store page.',
      'productSectionMedia': 'The photo',
      'productSectionMediaNote':
          'One image. It is the product everywhere it appears: the grid, the search result, the cart line.',
      'productSectionOffer': 'Offer',
      'productSectionOfferNote':
          'An optional badge drawn on the product card.',
      'productStockLabel': 'Units in stock',
      'productStockNote':
          'Saved to the stock level every screen reads. Under 5 the product page says how few are left; at 0 it reads as sold out.',
      'productNameHint': 'e.g. Linen shirt',
      'productOfferToggle': 'Special offer',
      'productOfferToggleNote': 'Draws a badge on the product card.',
      'productOfferTextLabel': 'Offer text',
      'productOfferTextHint': 'e.g. 20% OFF',
      'productCategoryLabel': 'Product group',
      'productCategoryMissing':
          'Choose which of your groups this product belongs to.',
      'productCategoryNone':
          'You have not named any product groups yet. Name them first and this product can be filed under one.',
      'productCategoryAction': 'Manage your groups',
      'productFulfilmentLabel': 'Fulfilment',
      'productFulfilmentDelivery': 'Delivered to the shopper',
      'productFulfilmentInStore': 'Collected in the store',
      'productFulfilmentFromStore':
          'Set by your store category, {category}. It decides whether this product travels to an address or is collected in person.',
      'productMediaOptionalNote':
          'Optional, but a product with no photo shows as an empty tile in every grid.',
      'productSavingUpload': 'Uploading the photo',
      'productSavingRecord': 'Saving the product',
      'productManagerTitle': 'Your products',
      'productManagerSubtitle': 'Everything your store has listed.',
      'productManagerSearch': 'Search your products',
      'productManagerAll': 'All',
      'productManagerEmptyNote':
          'Nothing in this group matches. Try another group, or clear the search.',
      'productEditorSubtitle':
          'Changes reach shoppers as soon as they are saved.',
      'productEditorLivePreview': 'How it will look',
      'productEditorMediaOnFile':
          'A photo is already on file. Choose a new one to replace it.',
      'productChangesSaved': 'Your changes are saved',
      'productSaveFailed': 'Could not save your changes',
      'productDeleted': 'Product deleted',
      'productDeleteFailed': 'Could not delete this product',
      'productMediaUploadFailed':
          'Could not upload the photo. Nothing else was changed.',
      'productNameRequired':
          'A product needs a name of at least 4 characters',
      'productPriceRequired': 'Enter a price above 0',
      'productStockRequired': 'Enter how many units are in stock',
      'productStockSoldOut': 'Sold out',
      'productStockUnits': '{count} in stock',
      'postComposeSubtitle':
          'Posts appear in the feed of everyone following your store.',
      'postSectionMedia': 'Photo or video',
      'postSectionMediaNote':
          'Required: the feed draws a post around its media.',
      'postSectionWords': 'What to say',
      'postSectionWordsNote': 'The caption under the media.',
      'postMediaReadyPhoto': 'Photo ready to post',
      'postMediaReadyVideo': 'Video ready to post',
      'postMediaAdd': 'Add a photo or video',
      'postMediaChange': 'Change the file',
      'postPreviewNote':
          'Not published yet. This is how the caption will read.',
      'postUploading': 'Uploading your media',
      'postPublishing': 'Publishing',
      'productTypesTitle': 'Your product groups',
      'productTypesSubtitle': 'How your own catalogue is divided.',
      'productTypesSection': 'Groups',
      'productTypesSectionNote':
          'The tabs on your store page. Every product is in one of them.',
      'productTypesHintFirst': 'e.g. Shirts',
      'productTypesSaved': 'Your product groups are saved',
      'productTypesSaveFailed': 'Could not save your product groups',
      'productGroupsAddLabel':
          'New group',
      'productGroupsAddAction':
          'Add group',
      'productGroupsLimit':
          'You have {max} groups, the most a store can have.',
      'productGroupsNameLength':
          'Use 2 to 40 characters',
      'productGroupsNameTaken':
          'You already have a group with this name',
      'productGroupsRename':
          'Rename',
      'productGroupsRenameNote':
          'Its products move to the new name with it.',
      'productGroupsMoveUp':
          'Move up',
      'productGroupsDeleteTitle':
          'Delete {name}?',
      'productGroupsDeleteEmptyNote':
          'This group has no products.',
      'productGroupsDeleteMoveNote':
          'Its products need another group: {items}.',
      'productGroupsMoveTo':
          'Move them to',
      'productTypesNextStep': 'Next: list your first product.',
      'productTypesModelDelivery': 'Delivery store',
      'productTypesModelInStore': 'In-store',
      'productTypesModelNote':
          'Your store category decides this, not these groups. It is what tells checkout whether an order travels to an address.',
      // ── Messaging and notifications ──────────────────────────────────────
      // No spec screen covers these; they extend the system. Order-status
      // words are deliberately NOT restated here — a status notification
      // resolves its word through `orderStatusLabel` in `orders_sections.dart`,
      // so the notification and the order card cannot say two different
      // things about one order.
      'notificationsToday': 'Today',
      'notificationsYesterday': 'Yesterday',
      'notificationsUnreadOne': '1 unread',
      'notificationsUnreadOther': '{count} unread',
      'notificationsUnreadTwo': '{count} unread',
      'notificationsUnreadFew': '{count} unread',
      'notificationsUnreadMany': '{count} unread',
      'notificationsAllReadNote': 'Nothing new to read.',
      'notificationsEmptyBody':
          'Orders, messages and store updates arrive here.',
      'notificationsLoadFailed': 'Notifications could not be loaded.',
      'notificationsFilteredEmptyTitle': 'Nothing matches these filters',
      'notificationsFilteredEmptyBody':
          'Turn a category back on to see the rest.',
      // The four sentences below are re-rendered from a notification's stored
      // `data`, because `notification_repository.dart` writes its titles and
      // bodies in English whatever the reader's language.
      'notificationNewOrderTitle': 'New order {order}',
      'notificationNewOrderBody':
          '{customer} placed an order worth {amount} EGP.',
      'notificationNewMessageFrom': 'New message from {name}',
      'notificationNewMessageTitle': 'New message',
      'notificationNewMessageBody': 'You have a new message.',
      'notificationOrderStatusTitle': 'Order {order} update',
      'notificationOrderStatusBody': 'Your order is now {status}.',
      'notificationTestBody': 'A test notification, sent from this device.',
      'chatMessagesTitle': 'Messages',
      'chatNoMessagesYet': 'No messages yet',
      'chatPickConversation': 'Select a conversation',
      'chatPickConversationBody':
          'Choose a conversation from the list to read it here.',
      'chatRoomUnavailable':
          'This conversation is no longer available. Open it again from your messages.',
      'chatSendLabel': 'Send',
      'chatMessageNotSent': 'The message could not be sent. Try again.',
      'chatFavoriteStoreTooltip': 'Favourite this store',
      'chatLoadFailed': 'Conversations could not be loaded.',
      'chatThreadLoadFailed': 'This conversation could not be loaded.',

      // The account satellites — favourites, settings, edit profile. No spec
      // page covers these three screens; they extend 2g's language.
      'favouritesUnavailable': 'Favourites unavailable',
      'favouritesUnavailableBody':
          'We could not load what you saved. Check your connection and try again.',
      'favouritesProductsEmptyBody':
          'Tap the heart on any product and it waits for you here.',
      'favouritesBrowseProducts': 'Browse products',
      'favouritesStoresEmptyTitle': 'No saved stores yet',
      'favouritesStoresEmptyBody':
          'Tap the heart on a store and it waits for you here, with its place on the board.',
      'favouritesBrowseStores': 'Open the board',
      'favouritesSaveStore': 'Save this store',
      'favouritesRemoveStore': 'Remove from favourites',
      'settingsLanguageResetDone': 'Language now follows your device',
      'editProfileSaved': 'Profile saved',
      'editProfileSaveFailed': 'Could not save your profile. Try again.',
      'editProfilePhotoAction': 'Change photo',
      'tableEditorCreateTitle': 'New table',
      'tableEditorEditTitle': 'Edit table',
      'tableEditorSubtitle':
          'Its number, its seats, and the QR code your guests scan.',
      'tableEditorIdentitySection': 'The table',
      'tableEditorIdentityNote':
          'The number printed on the QR code and shown on every order that comes from this table.',
      'tableEditorPlacementSection': 'Where it sits',
      'tableEditorPlacementNote':
          'For your floor staff. Guests never see any of these.',
      'tableStatusLabel': 'Status',
      'tableStatusNote':
          'What the floor sees before anyone sits down. An open order marks a table occupied on its own.',
      'tableNumberHint': 'e.g. 1, 2, A1, B2',
      'tableNumberRequired': 'Enter a table number',
      'tableCapacityHint': 'Number of seats',
      'tableLocationHint': 'e.g. Indoor, Terrace, Window',
      'tableNotesHint': 'Anything the floor should know',
      'tableCreateAction': 'Create table',
      'tableUpdateAction': 'Save changes',
      'tableCreatedSuccess': 'Table created',
      'tableUpdatedSuccess': 'Table saved',
      'tableUpdateFailed': 'Could not save the table',
      'tableDeleteTitle': 'Delete this table?',
      'tableDeleteBody':
          'Its QR code stops working the moment it is deleted, including any copy already printed and on the table. This cannot be undone.',
      'tableDeletedSuccess': 'Table deleted',
      'tableDeleteFailed': 'Could not delete the table',
      'tableQrSection': 'QR code',
      'tableQrNote':
          'Print this and put it on the table. Scanning it opens your menu for this table.',
      'tableQrHideAction': 'Hide the QR code',
      'tableQrScanCaption': 'Scan to view menu',
      'tableQrUrlLabel': 'Link behind the code',
      'tableQrDownloadAction': 'Download',
      'tableQrDownloaded': 'QR code downloaded',
      'tableQrDownloadFailed': 'Could not download the QR code',
      'tableQrSaveFailed': 'Could not save the QR code',
      'tableQrShared': 'QR code shared',
      'tableQrShareFailed': 'Could not share the QR code',
      'tableQrLinkCopied': 'Link copied',
      'tableQrLinkCopyFailed': 'Could not copy the link',
      'tableGoToMenuAction': 'Open the menu',
      'tableQrSavedTo': 'QR code saved to {path}',
      'tableQrShareSubject': 'QR code for table {number}',
      'tableQrShareBody':
          'QR code for table {number}\n\nScan to view menu: {url}',
      'tableNoCapacityRecorded': 'No seat count recorded',
      'tableEditorSaveFailed': 'Could not save the table. Try again.',
      // ── The café floor (POS) ────────────────────────────────────────────
      // The table grid a barista works from, and the kitchen board that goes
      // on a wall. NO SPEC SCREEN COVERS EITHER — the specification is 26
      // marketplace screens — so these extend the system rather than
      // transcribe a frame. See the DIRECTION CONTRACT headers in
      // lib/systems/table_management_grid.dart and lib/systems/pos/
      // wall_display.dart. Both files shipped with zero l10n calls; every key
      // below is present in BOTH maps, because a key in 'en' with no 'ar'
      // makes `_translate` return '' — a silent blank, never an error.
      'posFloorWallOn': 'Wall display',
      'posFloorWallOff': 'Leave wall display',
      'posFloorAddTable': 'Add a table',
      'posFloorEmptyTitle': 'No tables yet',
      'posFloorEmptyBody':
          'Add a table and its QR code, and orders from that seat land here.',
      'posFloorEmptyAction': 'Add the first table',
      'posFloorLoadFailed': 'Could not load the floor',
      'posFloorTableNumber': 'Table {number}',
      'posFloorUnnumbered': 'Table without a number',
      'posFloorDeleteTitle': 'Delete this table?',
      'posFloorDeleteBody':
          'Table {number} and its QR code go for good. This cannot be undone.',
      'posFloorDeleted': 'Table {number} deleted',
      'posFloorDeleteFailed': 'Could not delete the table',
      'posFloorUrgentTitle': 'Waiting 30 minutes or more',
      'posFloorWaiting': '{minutes} min waiting',
      'posFloorPriorityUrgent': 'Urgent',
      'posFloorPriorityHigh': 'High',
      'posFloorPriorityMedium': 'Medium',
      'posFloorActiveCount': '{count} active',
      'posFloorClearTable': 'Clear the table',
      'posFloorClearBody':
          'Every active order on this table is marked completed and the table goes back to available. Continue?',
      'posFloorCleared': 'Table cleared. Its orders are in the history.',
      'posFloorClearFailed': 'Could not clear the table',
      'posFloorNoActiveBody': 'Orders placed at this table appear here.',
      'posFloorNoHistory': 'No orders yet',
      'posFloorNoHistoryBody': 'Completed orders appear here.',
      'posFloorHistoryFailed': 'Could not load the history',
      'posFloorOrdersFailed': 'Could not load the orders',
      'posFloorOrderNumber': 'Order {id}',
      'posFloorAssignWaiter': 'Assign a waiter',
      'posFloorWaiterName': 'Waiter name',
      'posFloorAssign': 'Assign',
      'posFloorSplit': 'Split',
      'posFloorSplitCreated': 'Split order {id} created',
      'posFloorOrderDetails': 'Order details',
      'posFloorPlaced': 'Placed',
      'posFloorStatusUpdated': 'Order marked {status}',
      'posFloorOrderCompleted': 'Order completed and moved to the history',
      'posFloorStatusFailed': 'Could not update the order',
      'posFloorSeatsCount': '{count} seats',
      'posWallTitle': 'Kitchen board',
      'posWallNoStore': 'No store open on this device',
      'posWallNoStoreBody':
          'This board shows the store you scanned into, or the store this account owns. Sign in as the owner, or open a table\'s QR menu.',
      'posWallBack': 'Back to the floor',
      'posWallCaughtUp': 'All caught up',
      'posWallNoItems': 'Nothing on this order',
      'posWallTableSummary': '{orders} orders · {items} items',
      'posWallClearTitle': 'Clear these orders?',
      'posWallClearBody': '{count} orders are marked completed.',
      'posWallMarked': '{count} orders marked {status}',
      'posWallUpdateFailed': 'Could not update the orders',
      'posWallOrderStatus': 'Order status',
      'posWallOpenCount': '{count} open',
      'posStatusPreparing': 'Preparing',
      'posStatusReady': 'Ready',
      'posStatusCompleted': 'Completed',
      'posMarkComplete': 'Complete',
      'posClear': 'Clear',
      'posHistory': 'History',
      'posNoActiveOrders': 'No active orders',
      'posViewOrders': 'View orders',
      // ── POS · in-store ordering (menu / table order / order) ──────────────
      'posMenuLinkInvalidTitle': 'This menu link is not complete',
      'posMenuLinkInvalidBody':
          'The store or the table is missing from the link. Scan the code on the table again.',
      'posMenuGoHome': 'Go to home',
      'posMenuCategoryAll': 'All',
      'posMenuNoCategories': 'No categories yet',
      'posMenuCategoriesUnavailable': 'Categories are unavailable',
      'posMenuEmptyTitle': 'Nothing on this menu yet',
      'posMenuEmptyBody': 'Items appear here once the store adds them.',
      'posMenuLoadFailed': 'Could not load the menu',
      'posMenuThisRoundTitle': 'This round',
      'posMenuThisRoundBody':
          'What you have added on this screen. The table order is on the next screen.',
      'posMenuThisRoundEmpty': 'Tap an item to start.',
      'posMenuReviewOrder': 'Review order',
      'posOpenOrder': 'Open the order',
      'posRoundTotal': 'Round total',
      'posItemSignInRequired': 'Sign in to add items to this table.',
      'posItemAddFailed': 'Could not add that item. Try again.',
      'posCartTitle': 'Table order',
      'posCartSignInTitle': 'Sign in to send this order',
      'posCartSignInBody':
          'An order has to be attached to an account before it can be sent to the kitchen.',
      'posCartEmptyTitle': 'Nothing on this table yet',
      'posCartEmptyBody':
          'Add items from the menu to start this table\'s order.',
      'posCartBrowseMenu': 'Browse the menu',
      'posCartLoadFailed': 'Could not load this table\'s items',
      'posCartDineInAt': 'Dine in at',
      'posCartUpdateFailed': 'Could not update the quantity. Try again.',
      'posCartRemoveFailed': 'Could not remove that item. Try again.',
      'posCartOrderTotal': 'Order total',
      'posCartTotalNote':
          'Items only. This till records no tax, service or delivery line.',
      'posCartSendToKitchen': 'Send to kitchen',
      'posCartSendFailed': 'Could not send the order. Try again.',
      'posCartSendFailedSync':
          'We could not finish syncing this order. Please try again.',
      'posCartDetailsTitle': 'Before you send',
      'posCartCustomerName': 'Customer name',
      'posCartCustomerNameHint': 'Optional',
      'posCartNotesHint':
          'Allergies, no sugar, anything the kitchen should know',
      'posCartSend': 'Send',
      'posEatIn': 'Eat in',
      'posOrderNoIdBody':
          'This link has no order on it. Open the table from the menu instead.',
      'posOrderGoneBody': 'It may have been completed or cancelled.',
      'posOrderDetailsHeading': 'Order details',
      'posOrderItemsHeading': 'Items',
      'posOrderNoLines': 'No item lines are recorded on this order.',
      'posOrderCancelledBanner':
          'This order was cancelled. Speak to the counter if you need help.',
      'posOrderBranch': 'Branch',
      'posOrderType': 'Order type',
      'posOrderWaiter': 'Waiter',
      'posOrderOpenInMaps': 'Open in Google Maps',
      'posOrderMapsNoAddress': 'This store has no address on file.',
      'posOrderMapsFailed': 'Could not open Google Maps.',
      'posOrderItemsColumn': 'Items and quantity',
      'posOrderRecordedTotal': 'Recorded order total',
      'posOrderTotalMismatch':
          'The lines above do not add up to the recorded total. The recorded total is the figure the till holds.',
      'posOrderStageSent': 'Sent to the counter',
      'posOrderStageReceived': 'Received',
      'posOrderStagePreparing': 'In the kitchen',
      'posOrderStageReady': 'Ready',
      'posOrderStageCollected': 'Collected',
      'posOrderOpenMenu': 'Open the menu',
      'posStatusPending': 'Placed',
      'posStatusReceived': 'Received',
      'fixBStoreOrdersTitle': 'Store orders',
      'arFixBLoadingImage': 'Loading image...',
      'arFixBFailedToLoadImage': 'Failed to load image',
      'arFixBProfileGuidance':
          'Help local stores find you! Keep your profile updated for faster checkouts and personalized offers.',
      'arFixBNotProvided': 'Not provided',
      'arFixBInvalidLocationData': 'Invalid location data',
      'arFixBLocationCoordinatesInvalid': 'Location coordinates are invalid',
      'arFixBLocationNavigateFailed': 'Failed to navigate to location',
      'arFixBNoFavoriteCustomers': 'No customers have saved this store yet.',
      'arFixBFavoriteCustomersLoadFailed':
          'Could not load favorite customers right now.',
      'arFixBRemoveFavorite': 'Remove favorite',
      'arFixBAddFavorite': 'Add favorite',
      'arFixCSavedBy': 'Saved by {count}',
      'arFixCStoreFavoritesTitle': '{store} favorites',
      'arFixCCustomersSavedOne': '1 customer saved this store',
      'arFixCCustomersSavedOther': '{count} customers saved this store',
      'arFixBCompressingVideo': 'Compressing video...',
      'arFixBDatabaseNotSetup':
          'Database Not Setup! Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor to enable data storage.',
      // 2026-09-14 fix pass — MediaUploader (platform).
      'mediaUploaderFileTooLarge':
          'This file is over {mb} MB. Choose a smaller one.',
      'mediaUploaderProcessingVideo': 'Preparing video...',
      'mediaUploaderProcessingImage': 'Preparing image...',
      'mediaUploaderFileFailed': 'Couldn\'t open this file. Try another one.',
      'mediaUploaderVideoFailed':
          'Couldn\'t prepare this video. Try another one.',
      'mediaUploaderImageFailed':
          'Couldn\'t prepare this image. Try another one.',
      'mediaUploaderVideoSelected': 'Video added.',
      'mediaUploaderImageSelected': 'Image added.',
      'mediaUploaderCropCancelled': 'Cropping cancelled. No image was added.',
      'mediaUploaderCropTitle': 'Crop image',
      // 2026-09-14 fix pass — the Ranked board's error state (discovery).
      'rankedBoardUnavailableBody':
          'We couldn\'t load the ranking. Check your connection and try again.',
      // 2026-09-14 fix pass — favourites and the profile save (accounts).
      'favoriteAdded': 'Added to favorites',
      'favoriteAddedNamed': 'Added {name} to favorites',
      'favoriteRemoved': 'Removed from favorites',
      'favoriteRemovedNamed': 'Removed {name} from favorites',
      'favoriteUpdateFailed': 'Could not update favorites right now.',
      'favoriteSignInToManage': 'Sign in to manage favorites.',
      'profilePhotoUploadFailed':
          'Your photo could not be uploaded, so nothing was saved. Try again.',
      // 2026-09-14 fix pass — cart and checkout blocks and failures (commerce).
      'cartBlockedStoreClosed': 'This store isn\'t taking orders right now.',
      'cartBlockedMixedStores':
          'Your cart has items from more than one store. Order from one store at a time.',
      'cartBlockedProductUnavailable': 'This product is no longer available.',
      'cartBlockedOnlyLeftOne': 'Only 1 left in stock.',
      'cartBlockedOnlyLeftTwo': 'Only {count} left in stock.',
      'cartBlockedOnlyLeftFew': 'Only {count} left in stock.',
      'cartBlockedOnlyLeftMany': 'Only {count} left in stock.',
      'cartBlockedOnlyLeftOther': 'Only {count} left in stock.',
      'checkoutQueuedForRetry':
          'No connection. Your order is saved on this device and will be sent when you\'re back online, so don\'t place it again.',
      'checkoutFailedOutOfStock':
          'Something in your order no longer has enough stock. Check your cart and try again.',
      'checkoutFailedPriceChanged':
          'A price changed before your order went through. Check the new total and place the order again.',
      // 2026-09-14 fix pass — the notification test page (messaging).
      'notificationTestNoActiveStore':
          'This account has no active store, so there is no store to send a new-order notification to.',
      'notificationTestNotSent':
          'Nothing was sent: this store has no valid owner account.',
      'notificationTestSendFailed':
          'The notification could not be sent. Details are in the log.',
      'notificationTestSavedToInbox':
          '4. Each notification is saved to your inbox, so it stays after a restart',
    },
    'ar': {
      'welcomeTitle': 'أهلاً بك في MyAgora',
      'welcomeSubtitle1': 'اكتشف. قارن. اطلب بذكاء أكبر.',
      'welcomeSubtitle2':
          'اعثر على المنتجات المفيدة بسرعة، واستكشف المتاجر القريبة، وتسوق بسهولة أكبر.',
      'signInIntroBody':
          'سجل الدخول لفتح الاكتشاف والمنشورات والمفضلة وسجل الطلبات وملف شخصي يجعل التطبيق أكثر فائدة في كل مرة تعود فيها.',
      'signInFeatureDiscover': 'اكتشف منتجات ومتاجر قريبة',
      'signInFeatureSave': 'احفظ ما يهمك',
      'signInFeatureCheckout': 'ادفع بسهولة أكبر',
      'signInFooter':
          'تسجيل دخول واحد يمنحك ملفك الشخصي وطلباتك وتجربة اكتشاف مخصصة داخل MyAgora.',
      'signInWhyBody':
          'سجّل الدخول لتطلب من المتاجر وتكتب مراجعات.',
      'signInCanOrder': 'اطلب ما تريد وتابع طلبك من التأكيد حتى التسليم.',
      'signInCanReview': 'اكتب مراجعة تظهر على صفحة المتجر باسمك.',
      'signInCanFollow': 'تابع متجراً لتصلك منشوراته.',
      'signInGoogleOnlyNote':
          'Google هي الطريقة الوحيدة لتسجيل الدخول، فلا توجد كلمة مرور تنشئها أو تتذكرها.',
      'openingGoogleSignIn': 'جارٍ فتح تسجيل الدخول عبر Google...',
      'googleSignInOpenFailed':
          'تعذر فتح تسجيل الدخول عبر Google. يرجى التحقق من الاتصال والمحاولة مرة أخرى.',
      'customer': 'عميل',
      'customerDesc': 'تسوق، اكتشف العروض، وادفع بسهولة.',
      'storeOwner': 'صاحب متجر',
      'storeOwnerDesc':
          'أضف المنتجات، أدِر الطلبات، ووصل إلى المزيد من العملاء.',
      'choose': 'اختيار',
      'welcomeSignUp': 'مرحبًا بك في MyAgora',
      'loginAsCustomer': 'جاري تسجيل الدخول كعميل...',
      'loginAsStore': 'جاري تسجيل الدخول كصاحب متجر...',
      'customerButton': 'عميل',
      'storeOwnerButton': 'صاحب متجر',
      'shopSmart': 'تسوق بذكاء، تسوق محلياً',
      'signUpWithGoogle': 'التسجيل باستخدام جوجل',
      'addProduct': 'إضافة منتج',
      'editProduct': 'تعديل المنتج',
      'productName': 'الاسم',
      'businessName': 'اسم العمل',
      'productDescription': 'الوصف',
      'enterDescription': 'أدخل وصف المنتج',
      'price': 'السعر',
      'enterPrice': 'أدخل السعر',
      'quantity': 'الكمية',
      'enterQuantity': 'أدخل الكمية',
      'createOffer': 'إنشاء عرض',
      'offerDetails': 'تفاصيل العرض',
      'updateStore': 'تحديث المتجر',
      'imageUploadFailed': 'فشل تحميل الصورة. يرجى المحاولة مرة أخرى.',
      'storeUpdatedSuccessfully': 'تم تحديث المتجر بنجاح!',
      'noChangesToUpdate': 'لا توجد تغييرات للتحديث.',
      'failedToUpdateProduct': 'فشل في تحديث المنتج: {error}',
      'incompleteProductData': 'بيانات المنتج غير مكتملة!',
      'missingFieldsLabel': 'مفقود: {fields}',
      'saveProduct': 'حفظ المنتج',
      'describeOfferHint': 'صف عرضك (مثال: خصم 20%)',
      'remove': 'إزالة',
      'productSavedSuccessfully': 'تم حفظ المنتج بنجاح!',
      'visitStore': 'زيارة المتجر',
      'addToCart': 'أضف إلى السلة',
      'checkout': 'الدفع',
      'savingProduct': 'جاري حفظ المنتج...',
      'fillFields': 'يرجى ملء جميع الحقول المطلوبة بشكل صحيح',
      'businessPhone': 'هاتف العمل',
      'enterPhone': 'أدخل رقم الهاتف',
      'businessAddress': 'عنوان العمل',
      'enterAddress': 'أدخل عنوان العمل',
      'enter business details': 'أدخل تفاصيل العمل',
      'enterbusinessdetails': 'أدخل تفاصيل العمل',
      'city': 'المدينة',
      'enterCity': 'أدخل اسم المدينة',
      'workingHours': 'ساعات العمل',
      'enterHours': 'مثال: 9:00 صباحاً - 5:00 مساءً',
      'webAddress': 'عنوان الموقع',
      'enterWeb': 'https://example.com (اختياري)',
      'more': 'المزيد',
      'categories': 'الفئات',
      'fashion': 'الأزياء',
      'techStores': 'متاجر التقنية',
      'pets': 'حيوانات الأليفة',
      'cinema': 'السينما',
      'hotAndNew': 'جديد ورائج',
      'healthMedical': 'الصحة والطب',
      'homeRepair': 'خدمات المنزل والصيانة',
      'hotelTravel': 'الفنادق والسفر',
      'localFlavor': 'النكهة المحلية',
      'restaurant': 'المطاعم',
      'eventPlanning': 'تخطيط المناسبات والخدمات',
      // ---------------------------------------------------------------------
      // Bilingual sweep, 2026-09-12. Arabic entries for keys that shipped with
      // an English entry and a getter and no Arabic one, so `_translate`
      // returned '' to every Arabic reader. Empty states, the post composer
      // and the sign-in prompt are all on paths a shopper walks.
      //
      // Only keys something in lib/ actually renders are filled in here.
      'noFavoritesYet': 'لا توجد مفضلات بعد',
      'noResultsFound': 'لا توجد نتائج',
      'tryDifferentKeywords': 'جرب كلمات مختلفة أو تصفح كل المتاجر',
      'noConversationsYet': 'لا توجد محادثات بعد',
      'startConversationMessage': 'ابدأ محادثة مع متجر لتسأل عن منتجاته!',
      'findStores': 'ابحث عن متاجر',
      'noFeedPostsMessage': 'ترقب! منتجات وتحديثات جديدة ستظهر هنا قريباً.',
      'couldNotLoadPostsMessage':
          'تعذر تحميل منشورات هذا المتجر. تحقق من اتصالك وحاول مرة أخرى.',
      'addressNotFound': 'لم يتم العثور على العنوان',
      'noName': 'بدون اسم',
      'addPost': 'إضافة منشور',
      'pleaseEnterDescription': 'من فضلك اكتب وصفاً',
      'pleaseSelectMedia': 'من فضلك اختر صورة أو فيديو',
      'postCreatedSuccessfully': 'تم نشر المنشور بنجاح!',
      // {error} is substituted by the call site, not by the getter. Keep it.
      'errorCreatingPost': 'تعذر إنشاء المنشور: {error}',
      'loginRequired': 'تسجيل الدخول مطلوب',
      'cancel': 'إلغاء',
      'loginSignUp': 'تسجيل الدخول / إنشاء حساب',
      // ---------------------------------------------------------------------
      // Category display names, Arabic side. See the English block for why
      // these are safe to translate: the stored value is a fixed token from
      // lib/core/constants/store_categories.dart, and only the label moves.
      //
      // Where the older categories block above already carried vetted Arabic
      // for the same concept, that wording is reused verbatim rather than
      // re-translated. 'حيوانات الأليفة' on the legacy 'pets' key is the one
      // exception — it is missing the article agreement — so this block says
      // 'الحيوانات الأليفة'. The legacy key is left as it is.
      'categoryNameAll': 'كل الفئات',
      'categoryNameShopping': 'التسوق',
      'categoryNameFashion': 'الأزياء',
      'categoryNameTechStores': 'متاجر التقنية',
      'categoryNameCoffeeShops': 'الكافيهات',
      'categoryNameLocalFlavor': 'النكهة المحلية',
      'categoryNameCinema': 'السينما',
      'categoryNameArtEntertainment': 'الفن والترفيه',
      'categoryNameEventPlanning': 'تخطيط المناسبات والخدمات',
      'categoryNameBeautySpa': 'الجمال والمنتجعات الصحية',
      'categoryNameHealthMedical': 'الصحة والطب',
      'categoryNameActiveLife': 'الحياة النشطة',
      'categoryNameHomeServices': 'خدمات المنزل',
      'categoryNameHotelsTravel': 'الفنادق والسفر',
      'categoryNamePets': 'الحيوانات الأليفة',
      'categoryNameGeneral': 'عام',
      'categoryNameElectronic': 'إلكترونيات',
      'categoryNameGrocery': 'البقالة',
      'categoryNameRestaurants': 'المطاعم',
      // ---------------------------------------------------------------------
      'orders': 'الطلبات',
      'myOrder': 'طلباتي',
      'cart': 'السلة',
      'favorite': 'المفضلة',
      'chats': 'المحادثات',
      'chatList': 'قائمة المحادثات',
      'typeMessage': 'اكتب رسالة...',
      'noMessages': 'لا توجد رسائل حتى الآن. ابدأ المحادثة!',
      'recentActivity': 'النشاط الأخير',
      'about': 'عن المتجر',
      'review': 'التقييمات',
      'location': 'الموقع',
      'trackOrder': 'تتبع الطلب',
      'details': 'التفاصيل',
      'noStores': 'لا توجد متاجر متاحة في هذه الفئة',
      'refresh': 'تحديث',
      'dismiss': 'إغلاق',
      'error': 'خطأ',
      'errorLoading': 'خطأ في تحميل المحادثات',
      'errorLoadingNotifications': 'خطأ في تحميل الإشعارات',
      'myCart': 'سلة المشتريات',
      'storeName': 'اسم المتجر',
      'currency': 'ج.م',
      'noImage': 'لا توجد صورة',
      'appTitle': 'Agroa',
      'searchHint': 'ابحث عن المتاجر القريبة...',
      // near_me page specific
      'searchStoresHint': 'ابحث عن المتاجر والفئات والمواقع',
      'discoverStores': 'استكشاف أجورا',
      'list': 'قائمة',
      'map': 'خريطة',
      'storesLabel': 'المتاجر',
      'noStoresShort': 'لا توجد متاجر',
      'noStoresMatchYourSearch': 'لا توجد متاجر تطابق بحثك',
      'locateMe': 'تحديد موقعي',
      'storeProfile': 'ملف المتجر',
      // enhanced_feed specific
      'commentsComingSoon': 'التعليقات قادمة قريبًا',
      'shareComingSoon': 'المشاركة قادمة قريبًا',
      'liked': 'تم الإعجاب!',
      'moreOptionsComingSoon': 'المزيد من الخيارات قادمة قريبًا',
      'youAreOffline': 'أنت بدون اتصال',
      'offlineConnectMessage': 'اتصل بالإنترنت لمشاهدة الفيديوهات',
      'retryConnection': 'إعادة محاولة الاتصال',
      'backToFeed': 'العودة إلى المنشورات',
      'loadingOptimizedVideo': 'جارٍ تحميل الفيديو المحسّن...',
      'videoFailedToPlay': 'فشل تشغيل الفيديو',
      'originalAudio': 'الصوت الأصلي',
      'follow': 'متابعة',
      'searcProducthHint': 'ابحث عن المنتجات القريبة...',
      'nearbyStores': 'المتاجر القريبة',
      'storeDetails': 'تفاصيل المتجر',
      'noStoresFound': 'لم يتم العثور على متاجر قريبة',
      'noProductFound': 'لم يتم العثور على المنتجات قريبة',
      'errorOccurred': 'حدث خطأ',
      'tryAgain': 'حاول مرة أخرى',
      'loading': 'جارٍ التحميل...',
      'distance': 'المسافة',
      'activeLife': 'الحياة النشطة',
      'artEntertainment': 'الفن والترفيه',
      'beautySpas': 'الجمال والمنتجعات الصحية',
      'favouredProducts': 'المنتجات المفضلة',
      'favouredStores': 'المتاجر المفضلة',
      'notifications': 'الإشعارات',
      'markAllAsRead': 'تحديد كل مقروء',
      'filters': 'المرشحات',
      'settings': 'الإعدادات',
      'notificationSettings': 'إعدادات الإشعارات',
      'notificationTypes': 'أنواع الإشعارات',
      'notificationPreferences': 'تفضيلات الإشعارات',
      'newOrdersSubtitle': 'احصل على إشعارات عند قيام العملاء بوضع طلبات جديدة',
      'newMessagesSubtitle': 'احصل على إشعارات عند إرسال العملاء رسائل',
      'orderStatusUpdatesSubtitle': 'احصل على إشعارات عند تغيير حالة الطلب',
      'dailySummarySubtitle': 'احصل على ملخص يومي للطلبات والرسائل',
      'sound': 'الصوت',
      'soundSubtitle': 'تشغيل الصوت للإشعارات',
      'vibration': 'الاهتزاز',
      'vibrationSubtitle': 'اهتزاز للإشعارات',
      'newOrderReceived': 'تم استلام طلب جديد',
      'newMessageFrom': 'رسالة جديدة من {senderName}',
      'orderStatusUpdated': 'تم تحديث حالة الطلب',
      'dailySummaryTitle': 'الملخص اليومي',
      'orderNumber': 'الطلب #{orderNumber}',
      'noOrdersYet': 'لا توجد طلبات حتى الآن',
      'processing': 'قيد المعالجة',
      'shipped': 'تم الشحن',
      'delivered': 'تم التوصيل',
      'cancelled': 'تم الإلغاء',
      'inStoreOrder': 'طلب داخل المتجر',
      'orderInformationIsMissing': 'بيانات الطلب غير مكتملة.',
      'couldNotLoadThisOrder': 'تعذر تحميل هذا الطلب.',
      'thisOrderIsNoLongerAvailable': 'هذا الطلب لم يعد متاحاً.',
      'backToMenu': 'العودة إلى المنيو',
      'addMoreItems': 'إضافة أصناف أخرى',
      'tableLabel': 'طاولة',
      'total': 'الإجمالي',
      'invalidTable': 'طاولة غير صالحة',
      'invalidLink': 'رابط غير صالح',
      'missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain':
          'معرّف المتجر أو الطاولة غير موجود. امسح رمز الـ QR مرة أخرى.',
      'tableLoading': 'جارٍ تحميل الطاولة...',
      'tableNotFound': 'الطاولة غير موجودة',
      'thisTableMayHaveBeenRemovedOrTheLinkIsInvalid':
          'قد تكون هذه الطاولة أزيلت أو أن الرابط غير صالح.',
      'connectionError': 'مشكلة في الاتصال',
      'unableToLoadTableInformationPleaseCheckYourConnection':
          'تعذر تحميل بيانات الطاولة. تأكد من الاتصال وحاول مرة أخرى.',
      'loadingMenu': 'جارٍ تحميل المنيو...',
      'goBack': 'رجوع',
      'welcomeToTable': 'أهلاً بك في طاولة {tableNumber}',
      'scanThisTablesQrCodeToOrder': 'امسح QR الخاص بالطاولة لبدء الطلب',
      'redirectingToMenu': 'جارٍ تحويلك إلى المنيو...',
      'pleaseWaitAMoment': 'انتظر لحظة',
      'moreOptions': 'خيارات إضافية',
      'seats': 'مقاعد',
      'totalTables': 'الإجمالي',
      'available': 'متاحة',
      'occupied': 'مشغولة',
      'reserved': 'محجوزة',
      'outOfOrder': 'خارج الخدمة',
      'tableNumberLabel': 'رقم الطاولة',
      'capacity': 'السعة',
      'notes': 'ملاحظات',
      'refineResults': 'فلترة النتائج',
      'errorLoadingCategories': 'تعذر تحميل الفئات',
      'errorLoadingLocations': 'تعذر تحميل المناطق',
      'priceRange': 'نطاق السعر',
      'sortBy': 'الترتيب حسب',
      'newestFirst': 'الأحدث أولاً',
      'oldestFirst': 'الأقدم أولاً',
      'priceLowToHigh': 'السعر: من الأقل للأعلى',
      'priceHighToLow': 'السعر: من الأعلى للأقل',
      'nameAToZ': 'الاسم: أ إلى ي',
      'nameZToA': 'الاسم: ي إلى أ',
      'discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed':
          'اكتشف متاجر محلية مميزة قريبة منك. استخدم الفلاتر للوصول للي يناسبك أسرع.',
      'viewMap': 'عرض الخريطة',
      'clearCartQuestion': 'مسح السلة؟',
      'clearCart': 'مسح السلة',
      'clearCartConfirmationMessage':
          'هل أنت متأكد أنك تريد حذف الأصناف من السلة؟ يمكنك البدء من جديد وإضافة أصناف أخرى.',
      'cartClearedSuccessfully': 'تم مسح السلة بنجاح',
      'logInOrSignUpToContinueToCheckout':
          'سجّل الدخول أو أنشئ حساباً للمتابعة إلى الدفع.',
      'productMissingIdCannotBeAdded':
          'هذا المنتج لا يحتوي على معرف ولا يمكن إضافته.',
      'productAlreadyInCartMessage': 'هذا المنتج موجود بالفعل في سلتك.',
      'removeFromCart': 'إزالة من السلة',
      'readyToStartSelling': 'أضف منتجك الأول وابدأ البيع.',
      'checkoutPlaceOrderQueued': 'الطلب محفوظ، يُرسل عند الاتصال',
      'productsLoadFailedBody': 'تعذّر تحميل هذه المنتجات.',
      'rankedSheetScopeNote':
          'الترتيب ونوع الخدمة يسريان على قائمة «كل المتاجر» أسفل اللوحة، لا على لوحة المتاجر المرتّبة نفسها.',
      'posCartOrderStartedNew':
          'تعذّر إضافة أصناف إلى الطلب السابق، لذا أُرسلت هذه الأصناف كطلب جديد #{orderNumber}.',
      'posOrderErrorUnauthorized':
          'انتهت جلستك. سجّل الدخول مرة أخرى ثم أرسل الطلب.',
      'posOrderErrorEmpty':
          'لا يوجد شيء في هذا الطلب. أضف أصنافاً ثم أرسله.',
      'posOrderErrorInvalidRequest':
          'هذا الطلب ينقصه رقم الطاولة أو الأصناف. افتح الطاولة من جديد وأرسله مرة أخرى.',
      'posOrderErrorInvalidItem':
          'تعذّر إرسال أحد هذه الأصناف. احذفه وأضفه من القائمة مرة أخرى.',
      'posOrderErrorInvalidItemNamed':
          'تعذّر إرسال {itemName}. احذفه وأضفه من القائمة مرة أخرى.',
      'posOrderErrorStoreNotFound':
          'هذا المتجر لم يعد موجوداً. امسح رمز QR الخاص بالطاولة مرة أخرى.',
      'posOrderErrorStoreClosed':
          'هذا المتجر لا يستقبل طلبات الآن. اطلب المساعدة من فريق العمل.',
      'posOrderErrorTableNotFound':
          'هذه الطاولة لا تتبع هذا المتجر. امسح رمز QR الخاص بالطاولة مرة أخرى.',
      'posOrderErrorProductUnavailable':
          'أحد أصناف هذا الطلب لم يعد في القائمة. احذفه وأرسل الطلب مرة أخرى.',
      'posOrderErrorProductUnavailableNamed':
          '{itemName} لم يعد في القائمة. احذفه وأرسل الطلب مرة أخرى.',
      'posOrderErrorInternal':
          'تعذّر حفظ الطلب ولم يتغيّر شيء. حاول إرساله مرة أخرى.',
      'posOrderScanTableCode':
          'للطلب، امسح رمز QR الموجود على طاولتك. هذا الرابط لا يؤكد طاولتك.',
      'ordersCancelBody':
          'لا يمكن التراجع عن ذلك. إذا كنت ما زلت تريد هذه المنتجات، فستحتاج إلى تقديم طلب جديد.',
      'ordersCancelDone':
          'تم إلغاء الطلب',
      'ordersCancelFailed':
          'تعذّر إلغاء الطلب. تحقّق من الاتصال وحاول مرة أخرى.',
      'ordersCancelTooLate':
          'لم يعد بالإمكان إلغاء هذا الطلب. تواصل مع المتجر بدلًا من ذلك.',
      'notificationOrderCancelledTitle':
          'تم إلغاء الطلب {order}',
      'notificationOrderCancelledBody':
          'ألغى المتسوق هذا الطلب.',
      'feedLoadMoreFailed':
          'تعذر تحميل المزيد من المنشورات.',
      'feedEndOfFeed':
          'وصلت إلى نهاية المنشورات.',
      'youOpenStoreAction':
          'افتح متجراً',
      'youOpenStoreCaption':
          'ابدأ البيع من هذا الحساب. تبقى طلباتك ومفضلتك كما هي.',
      'youOpenStoreConfirmTitle':
          'هل تريد فتح متجر؟',
      'youOpenStoreConfirmBody':
          'ستُعدّ متجرك في الخطوة التالية: اسمه وتصنيفه وصورته وعنوانه وموقعه على الخريطة وساعات العمل. تبقى طلباتك ومفضلتك وملفك الشخصي على هذا الحساب. وما دام المتجر لم يُنشأ بعد، يمكنك العودة إلى التسوق من صفحة الإعداد.',
      'youEditStoreAction':
          'تعديل المتجر',
      'youEditPersonalAction':
          'تعديل البيانات الشخصية',
      'checkoutAreaLabel':
          'المنطقة',
      'checkoutAreaRequired':
          'يرجى إدخال المنطقة',
      'storeDescriptionLabel':
          'الوصف',
      'storeDescriptionHint':
          'ما الذي تبيعه، وما الذي يجعل متجرك يستحق الزيارة',
      'storeDescriptionTooLong':
          'اجعل الوصف في حدود 300 حرف أو أقل.',
      'storeEditSave':
          'حفظ التغييرات',
      'postEditCaption':
          'تعديل الوصف',
      'postDeleteConfirmBody':
          'سيُحذف المنشور وصورته أو الفيديو الخاص به من متجرك ومن تبويب المنشورات. لا يمكن التراجع عن ذلك.',
      'postDeleted':
          'تم حذف المنشور',
      'postDeleteFailed':
          'تعذّر حذف المنشور. حاول مرة أخرى.',
      'postCaptionSaved':
          'تم حفظ الوصف',
      'postCaptionSaveFailed':
          'تعذّر حفظ الوصف. حاول مرة أخرى.',
      'storeHoursOpenClosesAt':
          'مفتوح · يغلق {time}',
      'storeHoursClosedOpensAt':
          'مغلق · يفتح {time}',
      'storeHoursClosedOpensDayAt':
          'مغلق · يفتح {day} {time}',
      'storeHoursOpen24h':
          'مفتوح على مدار الساعة',
      'storeHoursClosed':
          'مغلق',
      'storeHoursWeeklyTitle':
          'مواعيد الأسبوع',
      'storeHoursWeeklyNote':
          'تتيح للمتسوقين معرفة ما إذا كان متجرك مفتوحًا الآن. ويظل النص أعلاه ظاهرًا حيث لا تتوفر مواعيد الأسبوع.',
      'storeHoursSetWeekly':
          'تحديد مواعيد الأسبوع',
      'storeHoursRemoveWeekly':
          'إزالة مواعيد الأسبوع',
      'storeHoursSameEveryDay':
          'المواعيد نفسها كل يوم',
      'storeHoursEveryDay':
          'كل يوم',
      'storeHoursSetTimes':
          'تحديد المواعيد',
      'storeHoursAddTimes':
          'إضافة فترة أخرى',
      'storeHoursOpensAt':
          'يفتح الساعة',
      'storeHoursClosesAt':
          'يغلق الساعة',
      'storeHoursUntilNextDay':
          'حتى {time} من اليوم التالي',
      'storeHoursIssueOverlap':
          'هذه الفترات متداخلة. غيّر إحداها حتى لا تتداخل.',
      'storeHoursIssueSameTime':
          'لا يمكن أن يكون وقت الفتح هو نفسه وقت الإغلاق.',
      'storeHoursIssueTooMany':
          'بحد أقصى 6 فترات في اليوم.',
      'storeHoursIssueNoneOpen':
          'حدد مواعيد فتح متجرك، أو أزل مواعيد الأسبوع.',
      'storeHoursInvalid':
          'راجع مواعيد الأسبوع قبل الحفظ.',
      'storeHoursNotSavedYet':
          'تم حفظ المتجر. لا يمكن حفظ مواعيد الأسبوع حتى يتم تطبيق تحديث لقاعدة البيانات، لذلك يرى المتسوقون نص المواعيد الذي كتبته حاليًا.',
      'storeHoursSaveFailed':
          'تم حفظ المتجر، لكن لم تُحفظ مواعيد الأسبوع. حاول الحفظ مرة أخرى.',
      'searchLoadMoreFailed':
          'تعذر تحميل المزيد من النتائج.',
      'searchEndOfResults':
          'هذه كل النتائج المطابقة.',
      'searchStoresMayBeIncomplete':
          'قد لا تظهر بعض المتاجر التي تبيع منتجات مطابقة. ضيّق البحث لعرضها كلها.',
      'nearMeOpenNowChip':
          'مفتوح الآن',
      'nearMeOpenNowEmpty':
          'لا يوجد متجر مفتوح الآن من المتاجر التي حددت مواعيد عملها.',
      'storeSetupSectionHours':
          'المواعيد والتواصل',
      'storeSetupMoreDetails':
          'تفاصيل أخرى',
      'storeFormThingsLeftOne': 'بقي أمر واحد',
      'storeFormThingsLeftOther': 'بقي {count} أمر',
      'storeFormThingsLeftTwo': 'بقي أمران',
      'storeFormThingsLeftFew': 'بقيت {count} أمور',
      'storeFormThingsLeftMany': 'بقي {count} أمرًا',
      'storeHoursFillFromWeekly':
          'تعبئة من مواعيد الأسبوع',
      'storeHoursFillOverwriteTitle':
          'استبدال نص المواعيد؟',
      'storeHoursFillOverwriteBody':
          'سيستبدل هذا النص أعلاه بملخص لمواعيد الأسبوع.',
      'searchFilterOpeningHours':
          'مواعيد العمل',
      'searchOpenNowNote':
          'تظهر فقط المتاجر التي حددت مواعيد عملها.',
      'searchOpenNowEmptyTitle':
          'لا يوجد متجر مطابق مفتوح الآن من المتاجر التي حددت مواعيد عملها',
      'searchOpenNowTurnOff':
          'عرض كل المتاجر',
      'checkoutDeliveryLocationRequired':
          'حدّد موقع التوصيل لإتمام الطلب: اضغط «استخدم الموقع الحالي»، أو اكتب شارعًا ومنطقة يمكننا العثور عليهما.',
      'posStatusErrorClosed':
          'هذا الطلب مغلق بالفعل، فلا يمكن تغيير حالته.',
      'posStatusErrorStoreOnly':
          'لا يغيّر حالة هذا الطلب إلا حساب المتجر. سجّل الدخول به وحاول مرة أخرى.',
      'posWallMarkedPartial':
          'تم تعليم {done} من {total} من الطلبات {status}. {reason}',
      'posFloorClearPartial':
          'اكتمل {done} من {total} من الطلبات، والطاولة ما زالت مشغولة. {reason}',
      'searchCategoriesSampledNote':
          'الفئات الموجودة في أول {count} منتج مطابق.',
      'youResumeStoreAction':
          'أكمل إعداد متجرك',
      'youResumeStoreCaption':
          'لم يُنشأ متجرك بعد. تبقى طلباتك ومفضلتك كما هي.',
      'storeSetupFinishLater':
          'أكمل لاحقًا',
      'storeSetupFinishLaterNote':
          'لا يُحفظ ما كتبته هنا.',
      'cafeFloorTitle':
          'الصالة',
      'cafeOpenTabs':
          'حسابات مفتوحة',
      'cafeCoversIn':
          'ضيوف بالداخل',
      'cafeOnTheFloor':
          'على الصالة',
      'cafeFindTab':
          'ابحث عن حساب',
      'cafeNewTab':
          'حساب جديد',
      'cafeNewTabWhichTable':
          'أي طاولة؟',
      'cafeNoFreeTables':
          'كل الطاولات عليها حسابات مفتوحة.',
      'cafeNoMatches':
          'لا شيء يطابق “{query}”.',
      'cafeSeatGuests':
          'إجلاس ضيوف',
      'cafeOpenTheTab':
          'افتح الحساب',
      'cafeMarkServed':
          'تم التقديم',
      'cafeMarkedServed':
          'تم تسجيل التقديم.',
      'cafeMarkServedFailed':
          'تعذّر تسجيل التقديم.',
      'cafeServed':
          'تم التقديم',
      'cafeStateLate':
          'الانتظار طال',
      'cafeMinutesShort':
          '{count} دقيقة',
      'cafeOrderedAt':
          'طُلب {time}',
      'cafeOpenedAt':
          'فُتح {time}',
      'cafeRoundSentAt':
          'أُرسل {time}',
      'cafeRoundNumber':
          'الجولة {number}',
      'cafeAnotherRound':
          'جولة أخرى',
      'cafeEarlierToday':
          'سابقًا اليوم',
      'cafeTotalDue':
          'الإجمالي المستحق',
      'cafeCloseCash':
          'إغلاق · نقدًا',
      'cafeCloseCashBody':
          'استلم قيمة الحساب نقدًا عند الكاشير ثم أغلقه. تعود الطاولة متاحة.',
      'cafeMoveTab':
          'نقل الحساب',
      'cafeSplitTab':
          'تقسيم',
      'cafeSlip':
          'إيصال البار',
      'cafeNotBuiltYet':
          'لم يُبنَ بعد.',
      'cafeAddServer':
          'أضف عضو الخدمة',
      'cafeOrderedByQr':
          'طُلب عبر رمز QR',
      'cafeNoTabOpen':
          'لا يوجد حساب مفتوح',
      'cafeNoTabOpenBody':
          'أجلِس ضيوفًا لفتح حساب على هذه الطاولة.',
      'cafeNoTabsClosedToday':
          'لم يُغلق أي حساب هنا اليوم.',
      'cafeZoneSeated':
          '{seated} من {total} مشغولة',
      'cafeZoneUnzoned':
          'الطاولات',
      'cafeOutOfOrderNoReason':
          'خارج الخدمة',
      'cafeExtraTabsNote':
          'يوجد {count} حسابات إضافية مفتوحة على طاولات لديها حساب بالفعل. أغلقها عند الكاشير.',
      'cafeRoundsNotOnBody':
          'تصل الجولات مع تحديث للخادم. حتى ذلك الحين يظهر الحساب كجولة واحدة.',
      'cafeTableCode':
          'رمز الطاولة',
      'cafeQrLive':
          'يعمل',
      'cafeQrOff':
          'موقوف',
      'cafeQrNone':
          'لا يوجد رمز لهذه الطاولة بعد.',
      'cafeQrPrint':
          'طباعة',
      'cafeQrSwitchOff':
          'إيقاف',
      'cafeQrSwitchOn':
          'تشغيل',
      'cafeQrSwitchedOff':
          'تم إيقاف الرمز. لا يمكن لضيوف هذه الطاولة الطلب به.',
      'cafeQrSwitchedOn':
          'عاد الرمز يعمل.',
      'cafeQrReplace':
          'استبدال',
      'cafeQrReplaceTitle':
          'استبدال رمز هذه الطاولة؟',
      'cafeQrReplaceBody':
          'سيتوقف كل رمز مطبوع لهذه الطاولة عن العمل. اطبع الرمز الجديد قبل وضعه.',
      'cafeQrReplaced':
          'تم استبدال الرمز. اطبع البطاقة الجديدة.',
      'cafeQrFailed':
          'تعذّر تغيير الرمز.',
      'cafeTabTill':
          'الكاشير',
      'cafeTabSlips':
          'الإيصالات',
      'cafeTabTrade':
          'الحركة',
      'cafeWaitingMinutesOne': 'في الانتظار منذ دقيقة',
      'cafeWaitingMinutesTwo': 'في الانتظار منذ دقيقتين',
      'cafeWaitingMinutesFew': 'في الانتظار منذ {count} دقائق',
      'cafeWaitingMinutesMany': 'في الانتظار منذ {count} دقيقة',
      'cafeWaitingMinutesOther': 'في الانتظار منذ {count} دقيقة',
      'cafeTillSendToBar':
          'أرسل إلى البار',
      'cafeTillRoundEmpty':
          'اضغط على صنف لبدء الجولة.',
      'cafeTillPickTab':
          'اختر حسابًا',
      'cafeTillPickTabBody':
          'اختر حسابًا مفتوحًا، أو افتح حسابًا على طاولة خالية.',
      'cafeTillNoOpenTabs':
          'لا توجد حسابات مفتوحة.',
      'cafeTillPendingUnits':
          'لم تُرسل: {count}',
      'cafeTillProvisionalTotal':
          'أسعار القائمة — البار يسعّر الجولة',
      'cafeTillClearRound':
          'امسح الجولة',
      'cafeTillSent':
          'أُرسلت إلى البار.',
      'cafeTillNavMenu':
          'القائمة',
      'cafeSlipNotAReceipt':
          'قسيمة البار — ليست فاتورة',
      'cafeSlipPayAtCounter':
          'الدفع عند الكاشير',
      'cafeSlipServer':
          'عضو الخدمة',
      'cafeSlipKitchenNote':
          'ملاحظة',
      'cafeSlipRunningTab':
          'إجمالي الحساب حتى الآن',
      'cafeSlipAlreadyServed':
          'قُدّم بالفعل: {rounds}',
      'cafeSlipNothingServedYet':
          'لم يُقدَّم شيء بعد.',
      'cafeSlipServedUnknown':
          'ما تم تقديمه غير مسجَّل بعد.',
      'cafeSlipPrintUnavailable':
          'لا توجد طابعة متصلة بالتطبيق. اعرض هذه القسيمة على البار.',
      'cafeMenuOffNow':
          'خارج القائمة الآن',
      'cafeMenuPutThemAllBack':
          'أعِدها كلها',
      'cafeMenuNothingOff':
          'كل الأصناف متاحة.',
      'cafeMenuReasonsNotRecorded':
          'لم تُسجَّل الأسباب بعد.',
      'cafeMenuOffSince':
          'خارج القائمة منذ {time}',
      'cafeMenuOffSinceReason':
          'خارج القائمة منذ {time} · {reason}',
      'cafeMenuSayWhy':
          'اذكر السبب',
      'cafeMenuReasonTitle':
          'لماذا هو موقوف؟',
      'cafeMenuReasonHint':
          'خلصت حبوب البن',
      'cafeMenuOn':
          'متاح',
      'cafeMenuOff':
          'موقوف',
      'cafeMenuNeedsStock':
          'نفدت الكمية. أضف رصيدًا لإعادته.',
      'cafeMenuTurnedOff':
          'أصبح خارج القائمة.',
      'cafeMenuTurnedOn':
          'عاد إلى القائمة.',
      'cafeMenuBackPartial':
          'عاد {done} من {total}.',
      'cafeMenuChangeFailed':
          'تعذّر تغيير هذا الصنف.',
      'cafeMenuNoGroup':
          'بلا مجموعة',
      'posWallOnTheBar':
          'على البار',
      'posWallReadyRunItOut':
          'جاهز — قدِّمه إلى الطاولة',
      'cafeItemPanelEyebrow':
          'الصنف',
      'cafeItemGroup':
          'المجموعة',
      'cafeItemGroupsOnStoreForm':
          'تُدار المجموعات من صفحة منتجاتك.',
      'cafeItemGuestDescription':
          'ما يراه الضيف',
      'cafeItemStockIsTheSwitch':
          'رصيد صفر يعني نفاد الصنف: يختفي من الكاشير ومن قائمة الكود تمامًا مثل «موقوف».',
      'cafeItemBackOnWithStock':
          'حفظ رصيد أكبر من صفر يعيده إلى القائمة.',
      'cafeItemStockUp':
          'واحد أكثر',
      'cafeItemStockDown':
          'واحد أقل',
      'cafeItemOptionsTitle':
          'الخيارات',
      'cafeItemOptionsNotOn':
          'الخيارات غير مفعّلة بعد.',
      'cafeItemKindSize':
          'الحجم',
      'cafeItemKindMilk':
          'الحليب',
      'cafeItemKindAddon':
          'الإضافات',
      'cafeItemDefault':
          'الافتراضي',
      'cafeItemMakeDefault':
          'اجعله الافتراضي',
      'cafeItemOnlyDefault':
          'لا يمكن إلغاء الافتراضي الوحيد. اختر خيارًا آخر لنقله إليه.',
      'cafeItemAddOption':
          'أضف خيارًا',
      'cafeItemOptionNeedsName':
          'اكتب اسم الخيار أولاً.',
      'cafeItemOptionNameHint':
          'مثال: كبير',
      'cafeItemPriceOnTop':
          'سعر إضافي',
      'cafeItemOptionExists':
          'يوجد بالفعل خيار بهذا الاسم لهذا الصنف.',
      'cafeItemNoChanges':
          'لا يوجد تغيير بعد.',
      'cafeItemSaved':
          'تم الحفظ.',
      'cafeGuestWrongTable':
          'الطاولة غير صحيحة؟ امسح البطاقة التي أمامك مرة أخرى.',
      'cafeGuestOrderingFor':
          'الطلب لـ',
      'cafeGuestCashAtCounter':
          'الدفع نقدًا عند الكاشير.',
      'cafeGuestSeeMenu':
          'عرض القائمة',
      'cafeOptionSize':
          'الحجم',
      'cafeOptionMilk':
          'الحليب',
      'cafeOptionExtras':
          'إضافات',
      'cafeOptionExtra':
          '+{price}',
      'cafeTradeTakings':
          'المتحصلات',
      'cafeTradeTabsClosed':
          'حسابات مُغلقة',
      'cafeTradeAverageTab':
          'متوسط الحساب',
      'cafeTradeClosedOnly':
          'الحسابات المُغلقة فقط. الحساب المفتوح لا يُحتسب بعد.',
      'cafeTradeNothingToday':
          'لم يُغلق أي حساب اليوم حتى الآن.',
      'cafeTradeByHour':
          'اليوم، بحسب ساعة إغلاق الحساب',
      'cafeTradeByHourOpened':
          'اليوم، بحسب ساعة فتح الحساب',
      'cafeTradeToday':
          'اليوم',
      'cafeTradeShapeCaption':
          'الخط الخارجي هو {day}، اليوم نفسه من الأسبوع الماضي — مقارنة وليست توقعًا.',
      'cafeTradeNoComparison':
          'لم يُغلق أي حساب في {day}، فلا يوجد شكل للمقارنة به.',
      'cafeTradeOrderToTable':
          'من الطلب إلى الطاولة',
      'cafeTradeMinutesAndSeconds':
          'د:ث',
      'cafeTradeMedianFrom':
          'القيمة الوسيطة لانتظار {count} جولة أُرسلت وقُدِّمت.',
      'cafeTradeMedianThin':
          'عدد الجولات أقل من أن يُذكر له وسيط: {count} مُسجَّلة.',
      'cafeTradeMedianNone':
          'لم تُرسل وتُقدَّم أي جولة في هذه المدة.',
      'cafeTradeMedianNoRounds':
          'الجولات غير مُسجَّلة لهذا المقهى بعد، فلا يوجد زمن من الطلب إلى الطاولة لعرضه.',
      'cafeTradeMedianPeriod':
          'جولات أُرسلت وقُدِّمت في {period}.',
      'cafeTradeZoneTitle':
          'حسب المنطقة',
      'cafeTradeZoneClosed':
          'مُغلق اليوم',
      'cafeTradeZoneOpen':
          'مفتوح الآن',
      'cafeTradeZoneUnplaced':
          'بعض الحسابات المُغلقة على طاولات لم تعد ضمن القاعة، لذا هي ليست في هذه الصفوف.',
      'cafeTradeZoneNothingYet':
          'لم تُحصّل أي منطقة شيئًا اليوم حتى الآن.',
      'cafeTradePartial':
          'عدد الحسابات المُغلقة في هذه المدة أكبر مما يمكن قراءته دفعة واحدة، لذا هذه الأرقام جزئية.',
      'cafeTradeLoadFailed':
          'تعذّر تحميل أرقام اليوم',
      'cafeTradeStoreOnly':
          'هذه الأرقام خاصة بالمقهى نفسه. سجّل الدخول بحساب المتجر لعرضها.',
      'cafeSlipServerNamed':
          'عضو الخدمة: {name}',
      'deleteAccountAction':
          'حذف حسابي',
      'deleteAccountRowCaption':
          'يُحذف ملفك ومراجعاتك ومفضلاتك وسلتك ومحادثاتك نهائيًا. تبقى الطلبات السابقة لدى المتجر بدون بياناتك.',
      'deleteAccountTitle':
          'حذف حسابي',
      'deleteAccountLead':
          'لا يمكن التراجع عن هذا. بعد تنفيذه يختفي الحساب ولا يستطيع أحد، لا أنت ولا نحن، استعادته.',
      'deleteAccountGoesTitle':
          'ما الذي يُحذف',
      'deleteAccountGoesBody':
          'اسمك وصورتك وبيانات الاتصال بك، ومراجعاتك والتصويتات عليها، ومفضلاتك وسلتك ومحادثاتك وإشعاراتك. تُزال فعليًا ولا تُخفى فقط. وتُحتسب النتيجة التي ساهمت فيها مراجعاتك من جديد بدونها.',
      'deleteAccountStaysTitle':
          'ما الذي يبقى',
      'deleteAccountStaysBody':
          'تبقى الطلبات التي سبق أن قدّمتها لدى المتجر كسجل مبيعات له، لأن دفاتر المتجر تحتاجها. يُزال منها اسمك ورقم هاتفك وعنوانك فلا تعود تشير إليك.',
      'deleteAccountStoreNote':
          'لديك متجر على MyAgora. لا يمكن تسليم المتجر إلى شخص آخر، لذا فإن حذف حسابك يُغلقه نهائيًا. وإذا كان ما زال مفتوحًا فسنطلب تأكيد ذلك قبل حذف أي شيء.',
      'deleteAccountUnderstand':
          'أفهم أن حسابي وبياناته سيُحذفان نهائيًا.',
      'deleteAccountWorking':
          'جارٍ حذف حسابك…',
      'deleteAccountStoresTitle':
          'متجرك سيُغلق أيضًا',
      'deleteAccountStoresBody':
          'لا يمكن تسليم المتجر إلى شخص آخر، لذا تُغلق هذه المتاجر نهائيًا. تتوقف عن استقبال الطلبات وتختفي من الترتيب ومن البحث. تبقى مبيعاتها السابقة كسجل لكل متجر.',
      'deleteAccountStoresAction':
          'أغلقها واحذف الحساب',
      'deleteAccountUnnamedStore':
          'متجرك',
      'deleteAccountOpenOrdersTitle':
          'أنهِ هذه الطلبات أولًا',
      'deleteAccountOpenOrdersBody':
          'هناك من ينتظر هذه الطلبات من متجرك. أكملها أو ألغها من الكاشير أو من طلبات متجرك، ثم عد واحذف حسابك. لم يُحذف أي شيء.',
      'deleteAccountFailedTitle':
          'لم يُحذف حسابك',
      'deleteAccountFailedBody':
          'حدث خطأ لدينا ولم يتغيّر شيء؛ حسابك وكل ما فيه ما زال موجودًا. حاول مرة أخرى.',
      'deleteAccountSessionGoneTitle':
          'تم تسجيل خروجك',
      'deleteAccountSessionGoneBody':
          'انتهت جلستك قبل حذف أي شيء. سجّل الدخول مرة أخرى لحذف حسابك.',
      'deleteAccountDone':
          'تم حذف حسابك.',
      'deleteAccountDoneOpenOrders':
          'تم حذف حسابك. الطلبات التي ما زالت في الطريق بقيت لدى المتجر بدون اسمك أو رقم هاتفك أو عنوانك، فلن يتمكن من الوصول إليك بشأنها.',
      'cafeStepPreparing':
          'ابدأ التحضير',
      'cafeStepReady':
          'علّمه جاهزًا',
      'cafeCancelTab':
          'إلغاء الحساب',
      'cafeCancelTabBody':
          'ألغِ هذا الحساب دون تحصيل. يختفي من شاشة المطبخ ولا يُحسب في متحصلات اليوم.',
      'cafeTabClosed':
          'تم إغلاق الحساب.',
      'cafeTabCancelled':
          'تم إلغاء الحساب.',
      'cafeTabsWithoutTableNote':
          'حسابات مفتوحة بلا طاولة: {count}. أنهِها من الكاشير.',
      'cafeNoTableGroup':
          'بلا طاولة',
      'cafeNoTableGroupBody':
          'هذه الحسابات بلا طاولة، فلا يمكن إضافة جولة إليها. حدّث حالتها أو أغلقها أو ألغِها من هنا.',
      'posOrderTabClosedTitle':
          'هذا الحساب مغلق',
      'posOrderTabClosedBody':
          'للطلب مرة أخرى، امسح الرمز الموجود على طاولتك. سيبدأ ذلك حسابًا جديدًا.',
      'cafeTakePayment':
          'تحصيل الحساب',
      'cafePayDiscount':
          'الخصم',
      'cafePayDiscountTooBig':
          'لا يمكن أن يزيد الخصم على المبلغ المستحق.',
      'cafePayNet':
          'المطلوب دفعه',
      'cafePayHow':
          'طريقة الدفع',
      'cafePaySplit':
          'قسّم على طريقتين',
      'cafePayOneMethod':
          'طريقة واحدة فقط',
      'cafePayRest':
          'بقية الحساب',
      'cafePaySplitInvalid':
          'يجب أن يكون لكل طريقة مبلغ أكبر من صفر وأقل من الحساب كله.',
      'cafePaySameMethod':
          'اختر طريقتين مختلفتين.',
      'cafePayCashGiven':
          'النقدية المستلمة',
      'cafePayCashShort':
          'هذا أقل من الجزء النقدي من الحساب.',
      'cafePayExact':
          'المبلغ بالضبط',
      'cafePayChange':
          'الباقي للعميل',
      'cafePayConfirm':
          'تأكيد الدفع',
      'cafePayAmountChanged':
          'تغيّر المبلغ المستحق. راجعه وأكّد مرة أخرى.',
      'cafePayNotRecordedNote':
          'الخصم والدفع بالبطاقة أو المحفظة يصلان مع تحديث للخادم. حتى ذلك الحين يُغلق الحساب على أنه مدفوع نقدًا، ولا تُسجَّل الدفعة نفسها.',
      'cafePayPaidTitle':
          'تم الدفع',
      'cafePayAlreadyClosed':
          'هذا الحساب مغلق بالفعل، ولم يتغيّر شيء.',
      'cafePayTableStillOpen':
          'ما زال على هذه الطاولة حساب آخر مفتوح، لذا تبقى مشغولة.',
      'cafePayTabWasCancelled':
          'تم إلغاء هذا الحساب، فلا يمكن تحصيله.',
      'cafePayFailed':
          'تعذّر تحصيل الحساب. لم يتغيّر شيء.',
      'cafePayRetrySafe':
          'لم يصل رد من الخادم. حاول مرة أخرى، ولن يُحصَّل الحساب مرتين.',
      'cafeCancelReasonLabel':
          'اذكر سبب الإلغاء',
      'cafeCancelReasonWalkedOut':
          'غادر دون الدفع',
      'cafeCancelReasonMistake':
          'أُدخل بالخطأ',
      'cafeCancelReasonChangedMind':
          'العميل غيّر رأيه',
      'cafeCancelReasonHint':
          'أو اكتب سببًا قصيرًا',
      'cafeCancelReasonNotRecorded':
          'تم إلغاء الحساب. لم يُسجَّل سببه بعد.',
      'cafeCancelFailed':
          'تعذّر إلغاء الحساب. لم يتغيّر شيء.',
      'cafeTillOptionAdd':
          'أضف إلى الجولة',
      'cafeTillExtrasNotCharged':
          'تُسجَّل الإضافات على الطلب لكنها لا تُحتسب بعد.',
      'tableOutOfOrderReasonLabel':
          'لماذا هي خارج الخدمة؟',
      'tableOutOfOrderReasonHint':
          'رِجل مهتزة، تُصلَح يوم الخميس',
      'tableOutOfOrderReasonRequired':
          'اكتب السبب ليعرفه طاقم الصالة.',
      'tableOutOfOrderQrNote':
          'الحفظ يوقف رمز هذه الطاولة، فلا يستطيع الضيوف الطلب منها.',
      'tableBackInServiceTitle':
          'إعادة تشغيل الرمز؟',
      'tableBackInServiceBody':
          'رمز هذه الطاولة متوقف. شغّله ليتمكن الضيوف من الطلب منها مرة أخرى. الرمز المطبوع يبقى كما هو.',
      'tableBackInServiceKeepOff':
          'اتركه متوقفًا',
      'tableBackInServiceSwitchOn':
          'شغّله',
      'tableReservedNoteLabel':
          'ملاحظة الحجز',
      'tableReservedNoteHint':
          'لمن وفي أي وقت، مثل: منى، 8 مساءً',
      'tableZoneLabel':
          'المنطقة',
      'tableZoneHint':
          'النافذة، التراس، الطابق العلوي',
      'tableZoneHelper':
          'اختياري. تُجمع طاولات المنطقة الواحدة معًا في الصالة.',
      'tableDeleteHasOpenTab':
          'على هذه الطاولة حساب مفتوح. أغلقه أو ألغِه من الكاشير، ثم احذف الطاولة.',
      'tableDeleteCheckFailed':
          'تعذّر التحقق من وجود حساب مفتوح على هذه الطاولة، لذلك لم تُحذف.',
      'tableCreatedShowCode':
          'اعرض رمزها',
      'cafeGuestExtrasFreeForNow':
          'الإضافات مجانية حاليًا. تدفع سعر الصنف فقط.',
      'posItemSignInBody':
          'يُحفظ طلبك في حسابك. بعد تسجيل الدخول تعود إلى قائمة هذه الطاولة.',
      'cafeQrSaveOrShare':
          'تنزيل أو مشاركة',
      'notificationOrderStatusPlaced':
          'تم تسجيل طلبك.',
      'notificationOrderStatusConfirmed':
          'تم تأكيد طلبك.',
      'notificationOrderStatusPreparing':
          'جارٍ تحضير طلبك.',
      'notificationOrderStatusReady':
          'طلبك جاهز.',
      'notificationOrderStatusOnTheWay':
          'طلبك في الطريق.',
      'notificationOrderStatusDelivered':
          'تم تسليم طلبك.',
      'notificationOrderStatusCompleted':
          'تم إكمال طلبك.',
      'notificationOrderStatusTabClosed':
          'تم إغلاق حسابك.',
      'notificationOrderStatusCancelled':
          'تم إلغاء طلبك.',
      'notificationOrderCancelledByStore':
          'ألغى المتجر هذا الطلب.',
      'notificationOrderCancelledByYou':
          'لقد ألغيت هذا الطلب.',
      'notificationOrderStatusRef':
          'الطلب {order}',
      'notificationNewOrderTitlePlain':
          'طلب جديد',
      'notificationNewOrderBodyFrom':
          'قدّم {customer} طلباً.',
      'notificationNewOrderBodyTotal':
          'طلب جديد بقيمة {amount} ج.م.',
      'notificationOrderUpdateTitlePlain':
          'تحديث الطلب',
      'notificationOrderCancelledTitlePlain':
          'تم إلغاء الطلب',
      'notificationNewMessagesFrom':
          'من {name}',
      'notificationCafeTabOpenedTitle':
          'فتح ضيف حساباً',
      'notificationCafeRoundTitle':
          'أُرسلت جولة أخرى',
      'notificationNewMessagesOne':
          'رسالة جديدة واحدة',
      'notificationNewMessagesTwo':
          'رسالتان جديدتان',
      'notificationNewMessagesFew':
          '{count} رسائل جديدة',
      'notificationNewMessagesMany':
          '{count} رسالة جديدة',
      'notificationNewMessagesOther':
          '{count} رسالة جديدة',
      'notificationAlertsIntro':
          'اختر ما يمكنه مقاطعتك. كل شيء يبقى واصلاً إلى صندوق الإشعارات.',
      'notificationAlertsTitle':
          'ما نُنبّهك إليه',
      'notificationAlertsMyOrders':
          'طلباتي',
      'notificationAlertsMyOrdersNote':
          'عندما يؤكد متجر طلبك أو يجهزه أو يرسله أو يلغيه.',
      'notificationAlertsStoreOrders':
          'طلبات متجري',
      'notificationAlertsStoreOrdersNote':
          'عندما يضع عميل طلباً أو يلغيه.',
      'notificationAlertsMessages':
          'الرسائل',
      'notificationAlertsMessagesNote':
          'عندما يكتب إليك أحد في محادثة.',
      'notificationAlertsTables':
          'طاولاتي',
      'notificationAlertsTablesNote':
          'عندما يفتح الضيوف حساباً أو يطلبون جولة أخرى.',
      'notificationAlertsEverythingElse':
          'كل ما عدا ذلك',
      'notificationAlertsEverythingElseNote':
          'الإشعارات التي ليست طلباً ولا رسالة ولا طاولة.',
      'notificationQuietHours':
          'ساعات الهدوء',
      'notificationQuietHoursNote':
          'بين هذين الوقتين لا يظهر شيء على شاشتك. بتوقيت القاهرة.',
      'notificationQuietHoursKeptNote':
          'الإشعار الذي يصل في ساعات الهدوء يبقى في صندوق الإشعارات ويُحسب على الجرس.',
      'notificationQuietFrom':
          'من',
      'notificationQuietTo':
          'إلى',
      'tableQrRegenerateAction':
          'رمز جديد',
      'tableQrRegenerateTitle':
          'استبدال رمز هذه الطاولة؟',
      'tableQrRegenerateBody':
          'يتوقف الرمز المطبوع لهذه الطاولة عن العمل فوراً. يمكن للضيوف الطلب مجدداً بعد طباعة الرمز الجديد ووضعه على الطاولة.',
      'tableQrRegenerateConfirm':
          'استبدال الرمز',
      'tableQrRegenerateFailed':
          'تعذّر إنشاء رمز جديد',
      'tableQrReady':
          'الرمز جاهز. اطبعه وضعه على الطاولة.',
      'tableQrDisableAction':
          'إيقاف الرمز',
      'tableQrDisableTitle':
          'إيقاف رمز هذه الطاولة؟',
      'tableQrDisableBody':
          'لن يتمكن من يمسحه من الطلب على هذه الطاولة حتى تعيد تشغيله. ما زال بإمكانك الطلب لهذه الطاولة من حسابك.',
      'tableQrDisableConfirm':
          'إيقاف',
      'tableQrEnableAction':
          'تشغيل الرمز',
      'tableQrDisabledDone':
          'تم إيقاف الرمز',
      'tableQrEnabledDone':
          'تم تشغيل الرمز',
      'tableQrToggleFailed':
          'تعذّر تغيير حالة الرمز',
      'tableQrOffNote':
          'هذا الرمز متوقف. لا يستطيع من يمسحه الطلب حتى تعيد تشغيله.',
      'tableQrMissingNote':
          'لا يوجد رمز لهذه الطاولة بعد، لذا لا يستطيع الضيوف الطلب عليها.',
      'tableQrMakeAction':
          'إنشاء رمز',
      'tableQrPrepareFailed':
          'تعذّر تجهيز رمز هذه الطاولة',
      'analyticsDashboard': 'لوحة التحليلات',
      'storeIdNotFoundPleaseLogInAgain':
          'لم يتم العثور على معرف المتجر. يرجى تسجيل الدخول مرة أخرى.',
      'completeSomeOrdersToSeeAnalytics': 'أكمل بعض الطلبات لعرض التحليلات',
      'errorLoadingAnalytics': 'تعذر تحميل التحليلات',
      'todaysPerformance': 'أداء اليوم',
      'todayRevenue': 'إيراد اليوم',
      'todayOrders': 'طلبات اليوم',
      'totalRevenueLabel': 'إجمالي الإيرادات',
      'totalOrdersLabel': 'إجمالي الطلبات',
      'avgOrderValueLabel': 'متوسط قيمة الطلب',
      'avgOrderTimeLabel': 'متوسط وقت الطلب',
      'peakHourLabel': 'ساعة الذروة',
      'revenueOverview': 'نظرة على الإيرادات',
      'mostOrderedItems': 'الأصناف الأكثر طلباً',
      'ordersOverTime': 'الطلبات بمرور الوقت',
      'notAvailableShort': 'غير متاح',
      // Analytics (the café/POS dashboard, `systems/analytics_dashboard.dart`).
      'analyticsRevenueByDay': 'الإيراد اليومي',
      'analyticsSincePeriod': 'منذ {date}',
      'analyticsRecentOrdersOnly': 'أحدث {count} طلب فقط',
      'analyticsLastDays': 'آخر {count} يوم',
      'analyticsSinceFirstOrder': 'منذ أول طلب لك',
      'analyticsBusiestDay': 'أكثر يوم مبيعا: {date} — {amount}',
      'analyticsPeakHourBasis': 'ساعة الذروة: {hour} — {count} طلب فيها',
      'analyticsCancelledExcluded': '{count} ملغاة، غير محسوبة',
      'analyticsOrderMix': '{inStore} داخل المتجر، {delivery} توصيل',
      'analyticsAllCancelledTitle': 'كل الطلبات حتى الآن ألغيت',
      'analyticsAllCancelledBody':
          'الطلبات الملغاة غير محسوبة ضمن الإيرادات، فلا توجد بيانات لعرضها بعد.',
      'analyticsNoItemBreakdown': 'لم تسجل تفاصيل الأصناف لهذه الطلبات.',
      'analyticsNoRevenueInWindow': 'لا توجد إيرادات في هذه الفترة.',
      'analyticsSoldCount': '{count} مباع',
      'analyticsUnnamedItem': 'منتج بلا اسم',
      'from': 'من: {storeName}',
      'shoppingFeed': 'سوق أجورا',
      'shoppingFeedGuidance':
          'أحدث المنشورات من المتاجر المحلية. استكشف المزيد.',
      'exploreAction': 'استكشف',
      'searchAction': 'بحث',
      // ── Feed, spec screen 2a ────────────────────────────────────────────
      'feedTabForYou': 'لك',
      'feedTabFollowing': 'أتابعها',
      'feedTabTopRanked': 'الأعلى ترتيبًا',
      'followStore': 'متابعة',
      'followingStore': 'تتابعه',
      'unfollowStore': 'إلغاء المتابعة',
      'shopThisPost': 'تسوّق من هذا المنشور',
      'followingFeedEmpty':
          'تابع متجرًا لتظهر منشوراته هنا. المتابعة ليست كالحفظ في المفضلة.',
      'followingFeedSignedOut': 'سجّل الدخول لمتابعة المتاجر وملء هذا التبويب.',
      // ── Feed rails, spec screen 4d (desktop) ────────────────────────────
      'storesYouFollow': 'متاجر تتابعها',
      'newStoresWorthALook': 'متاجر جديدة تستحق النظر',
      'newStoreReviewsSoFar': '{count} مراجعة حتى الآن',
      'openTheBoard': 'افتح لوحة الترتيب',
      'captionMore': 'المزيد',
      'captionLess': 'أقل',
      // 'preview' was missing from the Arabic map, so it rendered empty.
      'preview': 'معاينة',
      'reviewStepOf': 'الخطوة {current} من {total}',
      'selectARatingToContinue': 'اضغط على نجمة لتقييم هذا المتجر',
      'ratingPoor': 'ضعيف',
      'ratingFair': 'مقبول',
      'ratingGood': 'جيد',
      'ratingVeryGood': 'جيد جدًا',
      'ratingExcellent': 'ممتاز',
      'ratingStarsLabel': '{count} من 5 نجوم',
      'editYourReview': 'تعديل مراجعتك',
      'editingExistingReview':
          'لقد كتبت مراجعة لهذا المتجر من قبل. الإرسال سيحدّث مراجعتك الحالية.',
      'reviewUpdated': 'تم تحديث مراجعتك',
      'youCannotReviewYourOwnStore': 'لا يمكنك كتابة مراجعة لمتجرك',
      'reviewTooLong': 'الحد الأقصى للمراجعة {max} حرف',
      // Screen 2d.
      'reviewQuestionStep2': 'ما الذي يهمّ المتسوقين الآخرين معرفته؟',
      'reviewTitleHint': 'مقاس مضبوط وتوصيل سريع',
      'reviewChangeRating': 'تغيير',
      'reviewToneNote':
          'خمسة أحرف على الأقل. نجومك تُحتسب في نتيجة المتجر، '
              'أما صياغة كلامك فلا.',
      'navRanked': 'الترتيب',
      'navFeed': 'المنشورات',
      'navNearMe': 'بالقرب مني',
      'navYou': 'حسابي',
      'navBusiness': 'أعمالي',
      'ownerStorefrontBadge': 'متجرك',
      'ownerEditStore': 'تعديل المتجر',
      'ownerAccount': 'حسابي',
      'outOfStock': 'غير متوفر',
      'onlyNLeft': 'باقي {count} فقط',
      'percentOff': 'خصم {percent}%',
      'addedToCart': 'أُضيف إلى السلة',
      'addToWishlist': 'حفظ لاحقًا',
      'removeFromWishlist': 'إزالة من المحفوظات',
      'wasPrice': 'كان {price}',
      'likePost': 'إعجاب',
      'unlikePost': 'إلغاء الإعجاب',
      'sharePost': 'مشاركة',
      'checkOutThisPost': 'شاهد هذا المتجر على أجورا',
      'monthlyMovers': 'الأكثر تغيرًا هذا الشهر',
      'monthlyMoversSubtitle': 'أكبر تغيرات المرتبة منذ الشهر الماضي',
      'monthlyMoversEmpty':
          'سيظهر التغير هنا بمجرد توفر سجل ترتيب لشهر كامل للمقارنة.',
      'monthlyMoversClimbed': 'صعود {count}',
      'monthlyMoversFell': 'هبوط {count}',
      'productDiscovery': 'اكتشاف المنتجات',
      'selectDeliveryLocation': 'اختر موقع التوصيل',
      'selectedLocation': 'الموقع المحدد',
      'storeLocation': 'موقع المتجر',
      'editProducts': 'تعديل المنتجات',
      'myOrders': 'طلباتي',
      'commentFeatureComingSoon': 'ميزة التعليقات قادمة قريباً!',
      'shareFeatureComingSoon': 'ميزة المشاركة قادمة قريباً!',
      'comingSoon': 'قادم قريباً',
      'comingSoonMessage': 'قادم قريباً في التحديث القادم',
      'editPost': 'تعديل المنشور',
      'savePost': 'حفظ المنشور',
      'deletePost': 'حذف المنشور',
      'done': 'تم',
      'profileError': 'خطأ في الملف الشخصي',
      'selectProductCategory': 'اختر فئة المنتج',
      'noDataAvailable': 'لا توجد بيانات متاحة',
      'privacyPolicy': 'سياسة الخصوصية',
      'signInCancelled': 'تم إلغاء تسجيل الدخول',
      'signInFailed': 'فشل تسجيل الدخول: لم يتم استلام معرف المستخدم',
      'welcomeUser': 'مرحباً، {userName}!',
      'signInError': 'خطأ في تسجيل الدخول: {error}',
      'noProductsAvailable': 'لا توجد منتجات متاحة',
      'nameRequired': 'الاسم مطلوب.',
      'priceRequired': 'السعر مطلوب.',
      'priceValidNumber': 'يجب أن يكون السعر رقماً صحيحاً.',
      'quantityValidInteger': 'يجب أن تكون الكمية رقماً صحيحاً.',
      'noProductDataFound': 'لم يتم العثور على بيانات المنتج.',
      'fillMissingInfo': 'املأ المعلومات المفقودة',
      // localized earlier
      'savingBusinessDetails': 'جاري حفظ تفاصيل عملك...',
      'businessSavedSuccessfully': 'تم حفظ العمل بنجاح!',
      'signedOutSuccessfully': 'تم تسجيل الخروج بنجاح',
      'errorSigningOut': 'خطأ في تسجيل الخروج: {error}',
      'noPostsFound': 'لم يتم العثور على منشورات.',
      'unableToLoadProducts': 'غير قادر على تحميل المنتجات',
      'notificationTest': 'اختبار الإشعارات',
      'manageYourBusiness': 'إدارة عملك ومنتجاتك',
      'discoverAndShop': 'اكتشف وتسوق منتجات مذهلة',
      'orderFrom': 'طلب من {customerName}: {productSummary}',
      'orderStatusBody': 'طلبك #{orderId} من {storeName} أصبح الآن {status}',
      'dailySummaryBody':
          'لقد تلقيت {totalOrders} طلبات جديدة و {totalMessages} رسائل جديدة اليوم',
      'navigateToOrder': 'انتقل إلى الطلب',
      'navigateToChat': 'انتقل إلى المحادثة',
      'allNotificationsMarkedAsRead': 'تم تحديد جميع الإشعارات كمقروءة',
      'orderNotifications': 'إشعارات الطلبات',
      'communication': 'التواصل',
      'summaryNotifications': 'إشعارات الملخص',
      'resetToDefaults': 'إعادة تعيين إلى الافتراضي',
      'noNotificationsYet': 'لا توجد إشعارات حتى الآن',
      'markAsRead': 'تحديد كمقروء',
      'delete': 'حذف',
      'mark_read': 'تحديد كمقروء',
      'justNow': 'الآن',
      'minutesAgo': 'منذ {minutes} دقيقة',
      'hoursAgo': 'منذ {hours} ساعة',
      'daysAgo': 'منذ {days} يوم',
      'retry': 'حاول مرة أخرى',
      'testNotification': 'اختبار الإشعارات',
      'pleaseLogInToTestNotifications': 'الرجاء تسجيل الدخول لاختبار الإشعارات',
      'testNotificationSent': 'تم إرسال الإشعار بنجاح! يرجى التحقق من جهازك.',
      'errorSendingTestNotification': 'فشل إرسال الإشعار: {error}',
      'testFCMNotification': 'اختبار الإشعارات FCM',
      'somethingWentWrong': 'حدث خطأ ما',
      'noData': 'لا توجد بيانات',
      'updateAddress': 'تحديث العنوان',
      'noProductsFound': 'لم يتم العثور على منتجات',
      'deleteProduct': 'حذف المنتج',
      'areYouSureYouWantToDeleteThisProduct':
          'هل أنت متأكد من أنك تريد حذف هذا المنتج؟',
      'back': 'رجوع',
      'productAlreadyInCart': 'هذا المنتج موجود بالفعل في سلة التسوق.',
      'signOut': 'تسجيل الخروج',
      'userNotAuthenticated': 'المستخدم غير مصرح به',
      'itemRemovedFromCart': 'تم إزالة العنصر من سلة التسوق',
      'failedToRemoveItem': 'فشل في إزالة العنصر من سلة التسوق',
      'productCartOtherStore':
          'سلتك فيها منتجات من متجر آخر. أكمل طلبها أو أفرغها قبل الإضافة من هذا المتجر.',
      'productCartQueued':
          'لا يوجد اتصال. حُفظ هذا على جهازك وسيُضاف إلى سلتك عند عودة الاتصال.',
      'cartEmpty': 'سلة التسوق فارغة',
      //'remove': 'إزالة',
      'totalItems': 'إجمالي العناصر:',
      'totalPrice': 'إجمالي السعر:',
      'errorView': 'عرض الخطأ',
      'errorLoadingProfile': 'خطأ في تحميل الملف الشخصي',
      'noAboutInfoAvailable': 'لا توجد معلومات عن المتجر',
      'noStoreDataAvailable': 'لا توجد بيانات متاحة للمتجر.',
      'share': 'مشاركة',
      'orderSummary': 'ملخص الطلب',
      'errorLoadingProductPrice': 'خطأ في تحميل سعر المنتج',
      'proceedToConfirm': 'استمر في التأكيد',
      'orderPlacedSuccessfully': 'تم وضع الطلب بنجاح',
      'orderNumberPlacedSuccessfully': 'تم وضع الطلب #{orderNumber} بنجاح!',
      'noStoresAvailable': 'لا توجد متاجر متاحة',
      'view': 'عرض',
      'close': 'إغلاق',
      'reset': 'إعادة تعيين',
      'filterNotifications': 'تصفية الإشعارات',
      'markAllRead': 'تحديد كل مقروء',
      'noNotifications': 'لا توجد إشعارات',
      'noNotificationsMessage':
          'سترى الإشعارات هنا عند استلام طلبات جديدة أو رسائل',
      'unreadNotification': 'إشعار واحد غير مقروء',
      'unreadNotifications': '{count} إشعارات غير مقروءة',
      'addSomeProductsToGetStarted': 'أضف بعض المنتجات للبدء!',
      'unreadNotificationCount':
          '{count} إشعار غير مقروء',
      'date': 'التاريخ: {date}',
      'totalOrders': 'إجمالي الطلبات: {count}',
      'totalMessages': 'إجمالي الرسائل: {count}',
      'newOrders': 'طلبات جديدة',
      'newMessages': 'رسائل جديدة',
      'orderStatusUpdates': 'تحديثات حالة الطلب',
      'dailySummaries': 'الملخصات اليومية',
      'readNotifications': 'الإشعارات المقروءة',
      'welcome': 'مرحباً',
      'joinCommunityAndExplore': 'انضم إلى المجتمع واستكشف السوق',
      'continueWithGoogle': 'المتابعة باستخدام Google',
      'defineYourJourney': 'حدد مسارك',
      'selectRoleDescription': 'اختر الدور الذي يصف أهدافك في أجورا بشكل أفضل',
      'becomeAShopper': 'كن متسوقاً',
      'igniteYourBusiness': 'أطلق عملك التجاري',
      'shopperDescription':
          'افتح عالماً من المنتجات المحلية والعروض الحصرية المصممة خصيصاً لك.',
      'businessDescription':
          'انطلق بمتجرك الفعلي إلى الواجهة الرقمية ووسع نطاق تواجدك.',
      'personalFeed': 'منشورات تسوق مخصصة',
      'directChat': 'دردشة مباشرة مع أصحاب المتاجر',
      'nearMeDeals': 'عروض محلية حصرية "بالقرب مني"',
      'secureCheckout': 'دفع رقمي آمن وسريع',
      'zeroCommission': 'سوق بدون عمولة',
      'businessAnalytics': 'تحليلات أعمال متقدمة',
      'inventoryManagement': 'إدارة المخزون والطلبات',
      'instantStoreUrl': 'رابط متجر فوري (myagoraz.com/you)',
      'continueToProfileSetup': 'المتابعة لإعداد الملف الشخصي',
      'step1of2': 'الخطوة 1 من 2',
      'step2of2': 'الخطوة 2 من 2',
      'step3of3': 'الخطوة 3 من 3',
      'addPhoto': 'إضافة صورة',
      'completeProfile': 'أكمل ملفك الشخصي',
      'skipForNow': 'التخطي الآن',
      'saveAndContinue': 'حفظ ومتابعة',
      'profileSavedSuccessfully': 'تم حفظ الملف الشخصي بنجاح!',
      'errorSavingProfile': 'خطأ في حفظ الملف الشخصي',
      'egp': 'ج.م',
      'missingRequiredChatData': 'البيانات المطلوبة للمحادثة مفقودة',
      'user': 'المستخدم',
      'localNotificationSystemTest': 'اختبار نظام الإشعارات المحلي',
      'loggedInAs': 'تم تسجيل الدخول كـ: {email}',
      'testNewOrderNotification': 'اختبار إشعار طلب جديد',
      'testNewMessageNotification': 'اختبار إشعار رسالة جديدة',
      'testOrderStatusUpdate': 'اختبار تحديث حالة الطلب',
      'testDailySummaryNotification': 'اختبار إشعار ملخص يومي',
      'newOrder': 'طلب جديد',
      'orderStatus': 'حالة الطلب',
      'newMessage': 'رسالة جديدة',
      'dailySummary': 'ملخص يومي',
      'instructions': 'التعليمات:',
      'tapAnyTestButton': '1. اضغط على أي زر اختبار لإرسال إشعار',
      'checkDeviceForNotification': '2. تحقق من جهازك للإشعار',
      'tapNotificationToTestNavigation': '3. اضغط على الإشعار لاختبار التنقل',
      'notificationsSavedToFirestore':
          '4. يتم حفظ الإشعارات في Firestore للاستمرارية',
      'newOrderNotificationSent': 'تم إرسال إشعار طلب جديد!',
      'newMessageNotificationSent': 'تم إرسال إشعار رسالة جديدة!',
      'orderStatusUpdateNotificationSent': 'تم إرسال إشعار تحديث حالة الطلب!',
      'welcomeToAgroa': 'مرحباً بك في MyAgora',
      'shopWorldsBestBrands':
          'تسوق أفضل العلامات التجارية والعروض والتجارب في العالم.',
      'searchForProductsBrandsCategories':
          'ابحث عن المنتجات والعلامات التجارية والفئات...',
      'enterYourName': 'أدخل اسمك',
      'nameIsRequired': 'الاسم مطلوب',
      'name': 'الاسم',
      'pleaseEnterYourName': 'يرجى إدخال اسمك',
      'enterYourPhoneNumber': 'أدخل رقم هاتفك',
      'enterYourDeliveryAddress': 'أدخل عنوان التوصيل الخاص بك',
      'enterYourCompleteAddress': 'أدخل عنوانك الكامل',
      'defaultCity': 'المدينة الافتراضية',
      'clearAddress': 'مسح العنوان',
      'useCurrentLocation': 'استخدم الموقع الحالي',
      'pleaseEnterYourAddress': 'يرجى إدخال عنوانك',
      'confirmOrder': 'تأكيد الطلب',
      'feed': 'المنشورات',
      'products': 'المنتجات',
      'dashboard': 'لوحة التحكم',
      'phoneNumber': 'رقم الهاتف',
      'checkOut': 'الدفع',
      'confirm': 'تأكيد',
      'featured': 'مميز',
      'featuredProduct': 'المنتج المميز {index}',
      'amazingDealOnTopBrands': 'صفقة مذهلة على أفضل العلامات التجارية!',
      'pleaseCompleteFollowingSteps': 'يرجى إكمال الخطوات التالية:',
      'productPrice': 'سعر المنتج',
      'deliveryFee': 'رسوم التوصيل',
      'totalAmount': 'المبلغ الإجمالي',
      'viewAllComments': 'عرض جميع التعليقات {count}',
      'timeAgo': 'منذ {time}',
      'order': 'الطلب',
      'deliveryTo': 'التوصيل إلى',
      'cardHolderName': 'اسم حامل البطاقة',
      'pleaseEnterCardHolderName': 'يرجى إدخال اسم حامل البطاقة',
      'cardNumber': 'رقم البطاقة',
      'pleaseEnterCardNumber': 'يرجى إدخال رقم البطاقة',
      'validUntil': 'صالح حتى',
      'pleaseEnterExpiryDate': 'يرجى إدخال تاريخ انتهاء الصلاحية',
      'cvc': 'رمز التحقق من البطاقة',
      'pleaseEnterCvc': 'يرجى إدخال رمز التحقق من البطاقة',
      'saveCardDataForFuturePayments':
          'احفظ بيانات البطاقة للمدفوعات المستقبلية',
      'personalInformation': 'المعلومات الشخصية',
      'fullName': 'الاسم الكامل',
      'pleaseEnterYourPhoneNumber': 'يرجى إدخال رقم هاتفك',
      'pleaseEnterYourDeliveryAddress': 'يرجى إدخال عنوان التوصيل الخاص بك',
      'deliveryAddress': 'عنوان التوصيل',
      'viewOnMap': 'عرض على الخريطة',
      'confirmedAddress': 'العنوان المؤكد',
      'estimatedDistance': 'المسافة المقدرة',
      'active': 'نشط',
      // Theme / settings helpers
      'system': 'النظام',
      'light': 'فاتح',
      'dark': 'داكن',
      'resetLanguageToDevice': 'إعادة تعيين اللغة إلى لغة الجهاز',
      'noProductStreamAvailable': 'لا يوجد تدفق منتجات متاح',
      'tryAdjustingYourSearch': 'حاول تعديل بحثك',
      'addProducts': 'إضافة منتجات',
      'editProfile': 'تعديل الملف الشخصي',
      'post': 'منشور',
      'signIn': 'تسجيل الدخول',
      'manageYourBusinessAndProducts': 'إدارة عملك ومنتجاتك',
      'discoverAndShopAmazingProducts': 'اكتشف وتسوق منتجات مذهلة',
      'authenticationRequired': 'المصادقة مطلوبة. يرجى تسجيل الدخول أولاً.',
      'settingUpCustomerAccount': 'جاري إعداد حساب العميل...',
      'settingUpStoreAccount': 'جاري إعداد حساب صاحب المتجر...',
      'welcomeCustomer': 'مرحباً! أنت الآن عميل.',
      'welcomeStoreOwner': 'مرحباً! أنت الآن صاحب متجر.',
      'errorPrefix': 'خطأ: ',
      'ok': 'موافق',
      'item': 'عنصر',
      'items': 'عناصر',
      'noCheckoutDataFound': 'لم يتم العثور على بيانات الدفع',
      'pending': 'قيد الانتظار',
      'unknownStore': 'متجر غير معروف',
      'deliveryInformation': 'معلومات التوصيل',
      // Checkout-related missing translations
      'youHaveAlreadyPlacedOrderForProduct': 'لقد قمت بالفعل بطلب هذا المنتج.',
      'failedToPlaceOrder': 'فشل في تقديم الطلب. يرجى المحاولة مرة أخرى.',
      'errorPlacingOrder': 'خطأ في تقديم الطلب. يرجى المحاولة مرة أخرى.',
      // (removed duplicate settings/theme entries)
      'gettingCurrentLocation': 'جاري الحصول على موقعك الحالي...',
      'locationFound': 'تم العثور على الموقع: {address}',
      'failedToGetLocation':
          'فشل في الحصول على الموقع. يرجى إدخال العنوان يدوياً.',

      'itemsOrder': '{count} طلب مع {itemCount} عناصر',
      'singleItemOrder': 'طلب واحد مع عنصر واحد',
      'checkOutTitle': 'الدفع',
      'distanceLabel': 'المسافة:',
      'deliveryFeeLabel': 'رسوم التوصيل:',
      'orderPlacedSuccessfullyWithNumber': 'تم وضع الطلب #{orderNumber} بنجاح!',
      'totalAmountEGP': 'المبلغ الإجمالي: {amount} جنيه',
      'productPriceLabel': 'سعر المنتج',
      'noPostsYet': 'لا توجد منشورات حتى الآن',
      'customerOrderHistoryHint':
          'سوف يظهر تاريخ طلباتك هنا بمجرد إجراء أول عملية شراء لك',
      'storeNoOrdersHint':
          'سوف تظهر طلبات العملاء هنا. تأكد من أن منتجاتك مرئية!',
      'noStoresCategoryHint':
          'لم نتمكن من العثور على أي متاجر في هذه الفئة حتى الآن. تحقق مرة أخرى لاحقاً!',
      'offlineBannerMessage':
          'أنت غير متصل بالإنترنت. قد تكون بعض الميزات غير متاحة.',
      'allCaughtUp': 'أنت متابع لكل شيء!',
      'noNewNotifications': 'لا توجد إشعارات جديدة في الوقت الحالي',
      'validatingForm': 'جاري التحقق من النموذج...',
      'pleaseSelectPhoto': 'يرجى اختيار صورة لواجهة متجرك.',
      'uploadingIdentity': 'جاري رفع الهوية...',
      'pinpointingLocation': 'جاري تحديد الموقع...',
      'launchingStore': 'جاري إطلاق المتجر...',
      'identityUploadFailed': 'فشل رفع الهوية. يرجى المحاولة مرة أخرى.',
      'invalidBusinessName': 'اسم تجاري غير صالح (3 أحرف على الأقل)',
      'invalidPhoneFormat': 'تنسيق رقم الهاتف غير صالح',
      'pleaseProvideFullAddress': 'يرجى تقديم عنوان كامل للمحل',
      'cityNameTooShort': 'اسم المدينة قصير جداً',
      'workingHoursFormatIncorrect': 'تنسيق ساعات العمل غير صحيح',
      'invalidEmailWebsite': 'عنوان بريد إلكتروني/موقع غير صالح',
      'correctHighlightedErrors': 'يرجى تصحيح الأخطاء الموضحة في النموذج.',
      'successStoreLaunched': 'نجاح! تم إطلاق المتجر.',
      // ---------------------------------------------------------------------
      // The business-setup step of onboarding — the Arabic side of the block
      // in the 'en' map above. Same keys, same order, so the two can be read
      // side by side; a key here with no English entry, or the reverse,
      // renders as an empty string rather than as an error.
      'storeSetupTitle': 'أعدّ متجرك',
      'storeSetupSubtitle':
          'هذا ما يراه المتسوقون في صفحة متجرك، وما تحتاجه لوحة الترتيب قبل أن '
              'تضمّك إليها.',
      'storeSetupSubmit': 'إنشاء متجري',
      'storeSetupFootnote':
          'يمكنك تغيير أي من هذه البيانات لاحقاً من لوحة التحكم.',
      'storeSetupSectionStore': 'متجرك',
      'storeSetupSectionStoreNote':
          'الاسم والتصنيف والصورة هي أول ما يراه المتسوّق — على اللوحة وفي '
              'أعلى صفحة متجرك.',
      'storeSetupSectionPlace': 'مكان متجرك',
      'storeSetupSectionPlaceNote':
          'يظهر عنوانك في صفحة متجرك. أما الموقع المحدد فهو ما تقرأه خدمة '
              '«بالقرب مني» وحساب أجرة التوصيل.',
      'storeSetupSectionReach': 'كيف يتواصل معك العملاء',
      'storeSetupSectionReachNote':
          'تظهر ساعات العمل في صفحة متجرك كما تكتبها تماماً.',
      'storeSetupNameLabel': 'اسم المتجر',
      'storeSetupPhoneHint': '010 0000 0000',
      'storeSetupEmailHint': 'contact@store.com',
      'storeSetupOptional': 'اختياري',
      'storeSetupRequired': 'مطلوب',
      'storeSetupCategoryLabel': 'التصنيف',
      'storeSetupCategoryPick': 'اختر تصنيفاً',
      'storeSetupCategoryNote':
          'اختر تصنيفاً واحداً. هو ما يحدد طريقة البيع: تصنيف التوصيل يستقبل '
              'طلبات تُسلَّم إلى عنوان، وتصنيف الزيارة يُخدَم داخل المتجر.',
      'storeSetupCategoryDelivered': 'يُسلَّم إلى العملاء',
      'storeSetupCategoryInStore': 'يُزار داخل المتجر',
      'storeSetupCategoryMissing': 'اختر التصنيف الذي ينتمي إليه متجرك.',
      'storeSetupPinMissing':
          'لا يوجد موقع محدد لمتجرك بعد. بدونه لا يستطيع الدفع حساب أجرة '
              'التوصيل إلى العميل، ولن يظهر متجرك في «بالقرب مني».',
      'storeSetupPinReady':
          'تم تحديد الموقع. يمكن حساب أجرة التوصيل من هنا، ويمكن أن يظهر '
              'متجرك في «بالقرب مني».',
      'storeSetupPinDenied': 'تم رفض إذن الموقع. اسمح بالوصول ثم حاول مرة '
          'أخرى.',
      'storeSetupPinBlocked': 'إذن الموقع محجوب لهذا التطبيق. افتح الإعدادات '
          'للمتابعة.',
      'storeSetupPinServicesOff': 'خدمات الموقع متوقفة. شغّلها ثم حاول مرة '
          'أخرى.',
      'storeSetupPinUpdate': 'تحديث الموقع',
      'storeSetupPinRetryPermission': 'إعادة طلب الإذن',
      'storeSetupPinEnable': 'تشغيل الموقع',
      'storeSetupPinOpenSettings': 'افتح الإعدادات',
      'storeSetupPinSettingsFailed':
          'لم نتمكن من فتح إعدادات التطبيق. يرجى السماح بإذن الموقع يدوياً.',
      'storeSetupPhotoNote':
          'صورة واحدة لواجهة متجرك. هي غلاف صفحة متجرك وواجهته على لوحة '
              'الترتيب.',
      'storeSetupPhotoAdd': 'إضافة صورة',
      'storeSetupPhotoChange': 'تغيير الصورة',
      'storeSetupPhotoSelected': 'تم اختيار الصورة',
      'storeSetupPhotoRemove': 'إزالة',
      'storeSetupPhotoOnFile':
          'لمتجرك صورة محفوظة بالفعل. أضف صورة أخرى لتحلّ مكانها.',
      'storeSetupPreparing': 'جاري تهيئة ملف متجرك...',
      'storeSetupSavingUpdates': 'جاري حفظ تحديثات متجرك...',
      'storeSetupAuthLost':
          'انتهت صلاحية تسجيل دخولك. سجّل الدخول ثم حاول مرة أخرى.',
      'storeSetupConfirmFailed':
          'تم حفظ متجرك، لكننا لم نتمكن من تأكيد اكتمال الإعداد. يرجى المحاولة '
              'مرة أخرى.',
      'storeSetupSwitchFailed':
          'لم نتمكن من تبديل حسابك الآن. يرجى المحاولة مرة أخرى.',
      'storeSetupUserMissing':
          'لم نتمكن من العثور على حسابك. يرجى تسجيل الدخول مرة أخرى.',
      // ---------------------------------------------------------------------
      'digitalIdentity': 'الهوية الرقمية',
      'setupStorefrontMinutes': 'قم بإعداد واجهة متجرك العالمية في دقائق.',
      'synchronizingUpdates': 'جاري مزامنة تحديثات المتجر...',
      'businessIdentity': 'هوية العمل',
      'businessNameExample': 'مثلاً: زينيت للسلع الفاخرة',
      'storeContact': 'جهة اتصال المتجر',
      'emailWebAddress': 'البريد الإلكتروني / موقع الويب',
      'physicalLocation': 'الموقع الجغرافي',
      'addressHint': 'الشارع، المبنى، الشقة',
      'cityServiceArea': 'منطقة خدمة المدينة',
      'operatingHours': 'ساعات العمل',
      'storefrontBanner': 'بنر واجهة المتجر',
      'establishStore': 'إنشاء المتجر',
      'saveUpdates': 'حفظ التحديثات',
      'notBusinessOwner': 'لست صاحب عمل؟ تبديل الملف الشخصي',
      'switchToShopper': 'العودة إلى التسوق؟',
      'switchToShopperDesc': 'سيؤدي هذا إلى تحديث نوع حسابك إلى عميل.',
      'stay': 'بقاء',
      'switch_text': 'تبديل',
      'confirmDeleteProduct': 'هل أنت متأكد من أنك تريد حذف هذا المنتج؟',
      'authError': 'تعذّر تسجيل الدخول: {error}',
      'errorLoadingAuthentication': 'خطأ في تحميل بيانات المصادقة',
      'pleaseSignInToAccessThisFeature':
          'يرجى تسجيل الدخول للوصول إلى هذه الميزة',
      'signInCouldNotBeCompleted': 'تعذر إكمال تسجيل الدخول',
      'pleaseWaitWhileWeConfirmYourGoogleSession':
          'يرجى الانتظار بينما نؤكد جلسة Google الخاصة بك.',
      'signedInButCouldNotLoadSavedAccountDataYet':
          'تم تسجيل دخولك، لكن تعذر تحميل بيانات حسابك المحفوظة حالياً.',
      'couldNotFinishLoadingYourAccountAfterGoogleSignIn':
          'تعذر إكمال تحميل حسابك بعد تسجيل الدخول عبر Google.',
      'googleSignInDidNotFinishInTimePleaseTryAgain':
          'لم يكتمل تسجيل الدخول عبر Google في الوقت المحدد. يرجى المحاولة مرة أخرى.',
      'signingYouIn': 'جارٍ تسجيل دخولك...',
      'finishingYourAccountSetup': 'جارٍ إكمال إعداد حسابك...',
      'preparingYourAccount': 'جارٍ تجهيز حسابك...',
      'copyErrorDetails': 'نسخ تفاصيل الخطأ',
      'errorDetailsCopied': 'تم نسخ تفاصيل الخطأ إلى الحافظة',
      'reviews': 'المراجعات',
      'writeReview': 'اكتب مراجعة',
      'noReviewsYet': 'لا توجد مراجعات بعد',
      'storeOwnersCannotWriteReviews': 'لا يمكن لأصحاب المتاجر كتابة مراجعات.',
      'ratingLabel': 'التقييم:',
      'reviewTitleOptional': 'العنوان (اختياري)',
      'reviewTextLabel': 'المراجعة',
      'pleaseWriteAtLeastFiveCharacters': 'يرجى كتابة 5 أحرف على الأقل',
      'submitReview': 'إرسال المراجعة',
      'pleaseSignInToSubmitReview': 'يرجى تسجيل الدخول لإرسال مراجعة',
      'reviewSubmitted': 'تم إرسال المراجعة',
      'failedToSubmitReview': 'فشل إرسال المراجعة: {error}',
      'verifiedPurchase': 'عملية شراء موثقة',
      'edit': 'تعديل',
      'editReview': 'تعديل المراجعة',
      'save': 'حفظ',
      'responseFromStoreOwner': 'رد من صاحب المتجر',
      'rateYourExperience': 'قيّم تجربتك',
      'shareDetails': 'شارك التفاصيل...',
      'noText': 'لا يوجد نص',
      'next': 'التالي',
      'accountSettings': 'إعدادات الحساب',
      'notSignedIn': 'لم يتم تسجيل الدخول',
      'signInToAccessYourAccountSettingsAndManageYourOrders':
          'سجّل الدخول للوصول إلى إعدادات حسابك وإدارة طلباتك',
      'userAccount': 'حساب المستخدم',
      'noEmail': 'لا يوجد بريد إلكتروني',
      'accountType': 'نوع الحساب',
      'manageYourStoreAndReachCustomers': 'أدر متجرك واصل إلى العملاء',
      'storeDashboardSetupGuidance':
          'متجرك بقى شغال. الخطوة الجاية: ضيف أول منتج عشان تبدأ توصل لعملاء.',
      'pleaseLogInToViewAnalytics': 'سجّل دخولك عشان تشوف التحليلات',
      'manageTables': 'إدارة الطاولات',
      'browseProductsAndPlaceOrders': 'تصفح المنتجات وقدّم الطلبات',
      'switching': 'جارٍ التبديل...',
      'switchRole': 'تبديل الدور',
      'switchRoleDialogContent':
          'أنت حالياً {currentRole}.\n\nهل تريد التبديل إلى {targetRole}؟',
      'switchToRoleButton': 'التبديل إلى {role}',
      'roleSwitchedSuccessfully': 'تم تبديل الدور بنجاح!',
      'failedToSwitchRole': 'فشل تبديل الدور',
      'security': 'الأمان',
      'dangerZone': 'منطقة خطرة',
      'notSet': 'غير محدد',
      'areYouSureYouWantToSignOut': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
      'favoriteStore': 'إضافة المتجر إلى المفضلة',
      'noReviewsFound': 'لم يتم العثور على مراجعات',
      'showingStarReviews': 'عرض المراجعات ذات {stars} نجوم',
      'clearStarFilter': 'مسح فلتر {stars} نجوم',
      'best': 'الأفضل',
      'helpful': 'الأكثر فائدة',
      'loveReaction': 'إعجاب',
      'funnyReaction': 'مضحك',
      'newest': 'الأحدث',
      'lowest': 'الأقل',
      'thisFeatureIsOnlyAvailableForStoreOwners':
          'هذه الميزة متاحة فقط لأصحاب المتاجر',
      'emailLabel': 'البريد الإلكتروني',
      'selectCategoryToViewMap': 'اختر فئة لعرض الخريطة',
      'errorTitle': 'خطأ',
      'copyLink': 'نسخ الرابط',
      'shareVia': 'مشاركة عبر...',
      'showQrCode': 'عرض رمز QR',
      'linkCopied': 'تم نسخ الرابط',
      'checkThisProduct': 'اطلع على هذا المنتج',
      'enableNotifications': 'تفعيل الإشعارات',
      'notificationPermissionPrompt':
          'لتلقي التحديثات المهمة حول طلباتك ورسائلك، يرجى تفعيل الإشعارات لتطبيق MyAgora.',
      'notNow': 'ليس الآن',
      'enable': 'تفعيل',
      'notificationPermissions': 'أذونات الإشعارات',
      'notificationPermissionsRequired':
          'أذونات الإشعارات مطلوبة لتلقي التحديثات المهمة. يرجى تفعيلها من إعدادات جهازك.',
      'openSettings': 'فتح الإعدادات',
      'notificationsEnabled': 'الإشعارات مفعلة',
      'notificationsDisabled': 'الإشعارات معطلة',
      'notificationPermissionNotDetermined': 'لم يتم تحديد إذن الإشعارات',
      'provisionalNotificationsEnabled': 'الإشعارات المؤقتة مفعلة',
      'browseCuratedPicksNearby': 'تصفح اختيارات منسقة قريبة منك',
      'recommendationForYou': 'اقتراحات لك',
      'noRankingsAvailable': 'لا توجد تصنيفات متاحة',
      'agoraRatings': 'تقييمات أغورا',
      'viewAll': 'عرض الكل',
      'freshRecommendationsWillAppearHereAsNearbyStoresGoLive':
          'ستظهر التوصيات الجديدة هنا عندما تصبح المتاجر القريبة متاحة.',
      'storesUnavailable': 'المتاجر غير متاحة',
      'couldNotLoadStoreRecommendationsRightNow':
          'تعذر تحميل توصيات المتاجر حالياً.',
      'updatedSuccessfully': 'تم التحديث بنجاح',
      'orderTrackingComingSoon': 'تتبع الطلب سيتوفر قريباً',
      'orderDetailsComingSoon': 'تفاصيل الطلب ستتوفر قريباً',
      'unableToLoadOrders': 'تعذر تحميل الطلبات',
      'productNotAvailable': 'المنتج غير متاح',
      'storeUnavailable': 'المتجر غير متاح',
      'noDeliveryAddressAdded': 'لم تتم إضافة عنوان التوصيل',
      'delivery': 'توصيل',
      'pickup': 'استلام',
      'cash': 'كاش',
      'card': 'بطاقة',
      'online': 'أونلاين',
      'wallet': 'محفظة',
      'confirmed': 'تم التأكيد',
      // شاشة 1a — الترتيب (واجهة المتجر الأولى + سلم المنافسة).
      'rankedUpdatingLive': 'تحديث مباشر',
      'rankedInCity': 'الترتيب في {city}',
      'rankedLiveTitle': 'الترتيب المباشر',
      'rankedEarnedByReviews': 'مكتسب بالمراجعات، لا بالإعلانات',
      'rankedChasingTopSpot': 'المنافسة على الصدارة',
      'rankedTopCount': 'أفضل {count}',
      'rankedGoldTier': 'الفئة الذهبية',
      'rankedRatingFullStrength': 'التقييم بكامل وزنه',
      'rankedRatingBuilding': 'التقييم قيد التكوين',
      'rankedReviewCountOne': 'مراجعة واحدة',
      'rankedReviewCountOther': '{count} مراجعة',
      'rankedBuildingTrust': 'يبني الثقة',
      'rankedNotRatedYet': 'لم يُقيَّم بعد',
      'rankedJustMoved': 'تحرك للتو',
      'rankedHoldingPosition': 'يحافظ على مركزه',
      'rankedNoChallengersYet': 'لا يوجد منافسون بعد',
      'rankedNoChallengersBody':
          'هذا هو المتجر الوحيد المُرتَّب هنا حتى الآن. يمتلئ السلم كلما جمعت متاجر أخرى مراجعات.',
      'rankedBoardEmptyTitle': 'لا يوجد ترتيب هنا بعد',
      'rankedBoardEmptyBody':
          'تظهر اللوحة بمجرد أن تبدأ المتاجر في جمع المراجعات.',
      'rankedBoardUnavailable': 'الترتيب المباشر غير متاح الآن.',
      'rankedSearchTooltip': 'البحث عن المتاجر',
      'rankedFiltersTooltip': 'الترتيب والتصفية',
      'rankedKmAway': '{km} كم',
      // Screen 3a — Ranked, desktop.
      'rankedSilverTier': 'الفئة الفضية',
      'rankedReviewsTileLabel': 'مراجعات',
      'rankedActivityBonus': 'مكافأة النشاط',
      'rankedHelpfulBonus': 'مكافأة الإفادة',
      'rankedOpenStore': 'افتح المتجر',
      'rankedReviewsAction': 'المراجعات',
      'rankedSeeAll': 'عرض الكل {count}',
      'rankedShowTop': 'عرض أفضل {count}',
      'rankedSortLabel': 'الترتيب: {value}',
      'rankedSortPopularity': 'المرتبة',
      'rankedSortRating': 'التقييم',
      'rankedSortNewest': 'الأحدث',
      'rankedSortNearest': 'الأقرب',
      'rankedServiceAll': 'كل الخدمات',
      'rankedServiceDelivery': 'التوصيل',
      'rankedServiceInStore': 'في المتجر',
      // Screen 1a — the "Every store" grid under the phone board.
      'rankedGridEveryStore': 'كل المتاجر',
      'rankedGridEveryStoreIn': 'كل المتاجر في {category}',
      'categoryPageSeeAll': 'شاهد كل المتاجر في {category}',
      'categoryPageSeeAllBody':
          'صفِّ حسب المفتوح الآن، ورتّب بالمسافة أو التقييم، وقارن متجرين جنبًا إلى جنب.',
      'categoryPageLine': 'المراتب هنا تأتي من تقييمات العملاء ومراجعاتهم فقط.',
      'categoryPageLiveBoard': 'الترتيب المباشر',
      'categoryPageNearestNeedsLocation': '«الأقرب» يحتاج إلى موقعك.',
      'categoryPageSortNote': 'الأرقام تظل مرتبة كل متجر.',
      'categoryPageNotRanked': 'بدون مرتبة بعد',
      'categoryPageScore': 'النتيجة',
      'categoryPageScoreValue': 'النتيجة {score}',
      'categoryPageReviews': 'المراجعات',
      'categoryPageDistance': 'المسافة',
      'categoryPageCompareStore': 'قارن {name}',
      'categoryPageCompareRemove': 'أزل {name} من المقارنة',
      'categoryPageCompareOneMore': 'اختر متجرًا آخر للمقارنة',
      'categoryPageCompareTwo': 'قارن الاثنين',
      'categoryPageCompareClear': 'مسح',
      'categoryPageCompareMax':
          'يمكنك مقارنة متجرين في كل مرة. أزل واحدًا لتختار غيره.',
      'categoryPageCompareTitle': 'جنبًا إلى جنب',
      'categoryPageCompareNote':
          'المرتبة تأتي من التقييمات والمراجعات فقط. «مفتوح الآن» والمسافة تساعدانك على الاختيار ولا تغيّران المرتبة.',
      'categoryPageHoursUnknown': 'المواعيد غير مذكورة',
      'categoryPageLocationOff': 'الموقع غير مفعّل',
      'categoryPageNoMatch': 'لا توجد متاجر تطابق هذه التصفية',
      'settingsColorTheme': 'ألوان التطبيق',
      'colorThemeNote': 'اختار ألوان التطبيق. كل اختيار شغال في الوضع الفاتح والغامق.',
      'colorThemeMyAgora': 'MyAgora',
      'colorThemeNile': 'النيل',
      'colorThemeGarden': 'جنينة',
      'colorThemeSunset': 'غروب',
      'colorThemeRose': 'ورد',
      'colorThemeDesert': 'صحرا',
      'colorThemeLavender': 'لافندر',
      'colorThemeGraphite': 'رصاصي',
      'colorThemeCustom': 'لونك',
      'colorThemeCustomTitle': 'اعمل ألوانك',
      'colorThemeCustomNote': 'حرّك واختار لون، والتطبيق هيعمل منه ألوان فاتحة وغامقة متناسقة.',
      'colorThemeHue': 'اللون',
      'colorThemeUseCustom': 'استخدم اللون ده',
      'colorThemeReset': 'ارجع لألوان MyAgora',
      'colorThemeSignInNote': 'شاشات الترحيب وتسجيل الدخول بتفضل بألوان MyAgora.',
      'colorThemeSelected': '{name}، متختار',
      'compareInComparison': 'في المقارنة',
      'discoverNewTitle': 'جديد على أجورا',
      'discoverJoined': 'انضم {when}',
      'discoverReviewsTitle': 'مراجعات جديدة',
      'discoverReviewStars': 'تقييم {stars} من 5',
      'discoverFreshTitle': 'جديد في المحلات',
      'discoverRecentTitle': 'شفتهم مؤخرًا',
      'discoverSurpriseTitle': 'فاجئني',
      'discoverSurpriseLine': 'افتح مكان عشوائي، ويفضّل يكون فاتح دلوقتي.',
      'discoverSurpriseNone': 'لسه مفيش أماكن نعرضها.',
      'discoverSurpriseFailed': 'مقدرناش نختار مكان. اتأكد من النت وجرب تاني.',
      'compareTitle': 'قارن',
      'compareOpen': 'قارن',
      'compareClear': 'امسح',
      'compareEntryTitle': 'قارن بين الأماكن',
      'compareEntryLine': 'حط لحد 3 أماكن جنب بعض: التقييم والمواعيد والمسافة والأسعار.',
      'compareFullNote': 'تقدر تقارن لحد 3 أماكن بس. شيل واحد عشان تضيف غيره.',
      'compareAddStore': 'ضيف {name} للمقارنة',
      'compareRemoveStore': 'شيل {name} من المقارنة',
      'compareTrayPickMore': 'اختار كمان واحد للمقارنة',
      'compareTrayPickedOne': 'مكان واحد متختار',
      'compareTrayPickedTwo': 'مكانين متختارين',
      'compareTrayPickedFew': '{count} أماكن متختارة',
      'compareTrayPickedMany': '{count} مكان متختار',
      'compareTrayPickedOther': '{count} مكان متختار',
      'compareEmptyTitle': 'اختار أماكن تقارن بينها',
      'compareEmptyBody': 'ضيف لحد 3 أماكن من أي قسم: دوس على علامة المقارنة في صفحة القسم أو صفحة المكان، أو دوّر تحت.',
      'compareLoadFailed': 'مقدرناش نحمّل الأماكن دي. اتأكد من النت وجرب تاني.',
      'compareSharedNote': 'الأماكن دي جاية من لينك متشارك. اختياراتك زي ما هي.',
      'compareHonestNote': 'العلامة بتظهر بس لما الأفضل حقيقة واضحة: تقييم أعلى لما كل الأماكن ليها مراجعات، أقرب، فاتح دلوقتي، أو مرتبة أعلى في نفس الترتيب. غير كده مش بنحكم.',
      'compareAddTitle': 'ضيف مكان',
      'compareSearchHint': 'دوّر على مكان بالاسم',
      'compareSearchNoMatch': 'مفيش مكان بالاسم ده.',
      'compareRankIn': 'المرتبة {rank} في {category}',
      'compareRowHours': 'المواعيد',
      'compareRowService': 'الخدمة',
      'compareRowProducts': 'المنتجات',
      'compareRowPrices': 'الأسعار',
      'compareBetterHere': 'الأفضل في الصف ده',
      'compareOpenStore': 'افتح المكان',
      'compareChat': 'راسلهم',
      'storeFormStepBasics': 'الأساسيات',
      'storeFormStepLocation': 'الموقع',
      'storeFormStepReview': 'المراجعة',
      'storeFormSubtitle': 'شوية تفاصيل ومتجرك يبقى جاهز للزباين.',
      'storeFormEditSubtitle': 'غيّر اللي محتاجه، وبعدين احفظ.',
      'storeFormBasicsNote': 'اسمك وتصنيفك وصورتك هما أول حاجة الزباين بيشوفوها.',
      'storeFormLocationNote': 'منين الزباين يلاقوك، ومنين التوصيل بتاعك بيبدأ.',
      'storeFormHoursNote': 'الزباين هيعرفوا إنت فاتح إمتى وإزاي يكلموك.',
      'storeFormReviewNote': 'راجع بياناتك، وبعدين افتح متجرك.',
      'storeFormCategoryNote': 'اختار الأقرب ليك. ده بيعرّف الزباين إنت بتوصّل ولا هما اللي بييجوا لك.',
      'storeFormCategoryDelivered': 'بتوصّل للزباين',
      'storeFormCategoryInStore': 'الزباين بييجوا لك',
      'storeFormPhotoTitle': 'صورة المتجر',
      'storeFormPhotoNote': 'صورة واحدة لمحلك. هتبقى غلاف صفحة متجرك وصورتك في الترتيب.',
      'storeFormPhotoMissing': 'ضيف صورة لمتجرك عشان تكمّل.',
      'storeFormAddressLabel': 'العنوان',
      'storeFormCityLabel': 'المدينة',
      'storeFormPhoneLabel': 'رقم التليفون',
      'storeFormPinTitle': 'مكانك على الخريطة',
      'storeFormPinMissing': 'لسه ما حددتش مكانك. من غيره الزباين مش هيقدروا يطلبوا توصيل ولا يلاقوك على الخريطة.',
      'storeFormPinReady': 'مكانك اتحدد. الزباين يقدروا يطلبوا توصيل ويلاقوك على الخريطة.',
      'storeFormHoursWeeklyNote': 'الزباين هيشوفوا مواعيدك، وهل إنت فاتح دلوقتي ولا لأ.',
      'storeFormHoursMissing': 'حدد مواعيدك.',
      'storeFormHoursNoneOpen': 'حدد المواعيد اللي إنت فاتح فيها.',
      'storeFormHoursCopyToAll': 'نفس المواعيد لكل الأيام',
      'storeFormHoursTextLabel': 'المواعيد مكتوبة',
      'storeFormHoursTextAutoNote': 'اتكتبت من مواعيد الأسبوع. غيّرها لو عايز تضيف حاجة، زي أيام الإجازة.',
      'storeFormHoursTextOwnNote': 'إنت اللي كاتبها، فتغيير مواعيد الأسبوع مش هيغيّرها. امسحها لو عايزها تتكتب لوحدها تاني.',
      'storeFormHoursTextEmptyNote': 'حدد مواعيد الأسبوع فوق وهتتكتب هنا لوحدها.',
      'storeFormReviewHours': 'المواعيد',
      'storeFormReviewNotAdded': 'ما اتضافش',
      'storeFormReviewMissingValue': 'لسه ناقص',
      'storeFormReviewPhotoAdded': 'الصورة اتضافت',
      'storeFormReviewPinSet': 'متحدد على الخريطة',
      'storeFormReviewPinMissing': 'لسه ما اتحددش',
      'storeFormReviewMissingTitle': 'لسه فاضل',
      'storeFormReviewReady': 'كله تمام. افتح متجرك لما تكون جاهز.',
      'storeFormReviewEditField': 'عدّل {field}',
      'storeFormSubTypeSavedLater': 'متجرك اتحفظ. نوع المكان مش هيتحفظ دلوقتي، وتقدر تختاره تاني بعدين من «تعديل المتجر».',
      'storeFormFinishLaterNote': 'تقدر ترجع تكمّل من حسابك. اللي كتبته هنا مش هيتحفظ.',
      'storeSubTypeLabel': 'نوع المكان',
      'storeSubTypeNote': 'اختار الأقرب ليك. الزباين يقدروا يفلتروا بيه في صفحة القسم.',
      'storeSubTypeNotSavedYet': 'المكان اتحفظ. نوع المكان مش هيتحفظ غير لما تحديث قاعدة البيانات يتطبق.',
      'storeSubTypeSaveFailed': 'المكان اتحفظ، بس نوع المكان متحفظش. جرّب تحفظ تاني.',
      'categoryPageType': 'النوع',
      'categoryPageAllTypes': 'الكل',
      'storeAddToOrder': 'ضيف',
      'storeAddedToOrder': 'اتضاف',
      'storeAddItemLabel': 'ضيف {item} لطلبك',
      'storeItemInOrderLabel': '{item} في طلبك. بيفتح السلة.',
      'storeOrderTitle': 'طلبك',
      'navMyBusiness': 'شغلي',
      'navBackToShopping': 'ارجع للتصفح',
      'navOwnerPosts': 'المنشورات والشات',
      'navCollapse': 'صغّر القايمة',
      'navExpand': 'كبّر القايمة',
      'orderPageNotFoundTitle': 'مش لاقيين الطلب ده',
      'orderPageNotFoundBody': 'ممكن يكون تبع حساب تاني أو اتشال. كل طلباتك موجودة في طلباتي.',
      'ownerPostsTitle': 'المنشورات والشات',
      'ownerPostsIntro': 'ورّي الزباين بتقدّم إيه، وردّ على رسايلهم.',
      'ownerPostsTabPosts': 'المنشورات',
      'ownerPostsTabChat': 'الشات',
      'ownerPostsYours': 'منشوراتك',
      'ownerPostsEmptyTitle': 'لسه منشرتش منشورات',
      'ownerPostsEmptyBody': 'أول منشور ليك بيورّي الزباين بتقدّم إيه. بيظهر في المنشورات وعلى صفحتك.',
      'ownerPostsChatIntro': 'رسايل الزباين. محدش بيشوفها غيرك إنت والزبون.',
      'ownerPostsChatEmpty': 'لسه مفيش رسايل',
      'ownerPostsChatEmptyBody': 'لما زبون يكتبلك من صفحتك أو من منشور من منشوراتك، المحادثة هتظهر هنا.',
      'ownerPostsChatEmptyCta': 'اكتب منشور',
      'dashboardSellingTitle': 'إيه اللي بيتباع',
      'dashboardSellingNote': 'الأصناف من طلباتك في آخر 30 يوم، الأكتر طلبًا الأول. الطلبات الملغية مش محسوبة.',
      'dashboardSellingUnitsOne': 'اتطلب مرة واحدة',
      'dashboardSellingUnitsTwo': 'اتطلب مرتين',
      'dashboardSellingUnitsFew': 'اتطلب {count} مرات',
      'dashboardSellingUnitsMany': 'اتطلب {count} مرة',
      'dashboardSellingUnitsOther': 'اتطلب {count} مرة',
      'dashboardSellingEmptyTitle': 'مفيش طلبات في آخر 30 يوم',
      'dashboardSellingEmptyBody': 'الأصناف اللي بتتطلب أكتر هتظهر هنا.',
      'dashboardSellingNoItems': 'طلباتك في آخر 30 يوم متسجلش فيها الأصناف اللي اتطلبت.',
      'dashboardSellingRevenueNote': 'المبالغ هي أسعار الأصناف في كل طلب، من غير التوصيل.',
      'categoryPageArea': 'المنطقة',
      'categoryPageAllAreas': 'كل المناطق',
      'nearMeOpenNowEmptyShowAll': 'وريني كل اللي جنبي',
      'nearMeCategoryEmpty': 'لسه مفيش {category} جنبك.',
      'nearMeCategoryEmptyShowAll': 'وريني كل اللي جنبي',
      'homeFeedTitle': 'من الأماكن المحلية',
      'homeFeedVideo': 'فيديو',
      'homeTagline': 'خلّيك عايش، خلّيك محلي.',
      'homeIdeaLine': 'هنا المكان بيبان باللي زباينه بيقولوه عنه، مش عشان دفع في إعلانات.',
      'homeHowEarnedLink': 'المرتبة بتتكسب إزاي',
      'homeNearTitle': 'جنبك وفاتح دلوقتي',
      'homeNearPromptTitle': 'شوف اللي فاتح جنبك',
      'homeNearPromptBody': 'شارك موقعك عشان نوريك أقرب الأماكن الفاتحة دلوقتي.',
      'homeDoTitle': 'تقدر تعمل إيه هنا',
      'homeDoCompareTitle': 'قارن بين مكانين',
      'homeDoCompareLine': 'اختار قسم، وحط مكانين جنب بعض.',
      'homeDoOrderTitle': 'اطلب توصيل أو استلم بنفسك',
      'homeDoOrderLine': 'اطلب من مكان واحد وشوف الحالة اللي بيحددها.',
      'homeDoChatTitle': 'كلّم المكان',
      'homeDoChatLine': 'اسأل المكان اللي عايزه في شات.',
      'homeOrderBannerTitle': 'طلبك',
      'homeOrderBannerStatus': '{business}: {status}',
      'homeOrderBannerCta': 'شوف طلبك',
      'homeOrderBannerCtaMany': 'شوف طلباتك',
      'navDiscover': 'اكتشف',
      'ownerNavPage': 'الصفحة',
      'ownerNavOffer': 'اللي بتقدّمه',
      'ownerNavInsights': 'الأرقام',
      'earnedTitle': 'المرتبة بتتكسب إزاي',
      'earnedAnswer': 'على MyAgora، المكان بيبان باللي زباينه بيقولوه عنه.',
      'earnedStepsTitle': 'بيشتغل إزاي',
      'earnedStep1Title': 'الزباين بيقيّموا ويكتبوا مراجعات',
      'earnedStep1Body': 'مرتبة المكان في قسمه جاية بس من تقييم ومراجعات زباينه.',
      'earnedStep2Title': 'مراجعات أكتر، وزن أكبر',
      'earnedOneReview': 'مراجعة واحدة بخمس نجوم مش هتشتري المرتبة الأولى.',
      'earnedStep3Title': 'المراجعات الجديدة والمفيدة بتزوّد شوية',
      'earnedStep4Title': 'محدش يقدر يشتري مرتبة',
      'earnedStep4Body': 'لا المكان ولا أي حد. الفلوس مالهاش دخل.',
      'earnedStep5Title': 'مكشوف لكل الناس',
      'earnedStep5Body': 'صفحة كل مكان بتوري مرتبته اتبنت إزاي.',
      'earnedSeeExample': 'شوف مثال',
      'earnedExampleA': 'المكان أ',
      'earnedExampleB': 'المكان ب',
      'earnedExampleSameRating': 'نفس التقييم',
      'earnedExampleReviews': 'المراجعات',
      'earnedExampleOneReview': 'مراجعة واحدة',
      'earnedExampleManyReviews': 'مراجعات كتير',
      'earnedExampleLess': 'بيتحسب أقل دلوقتي',
      'earnedExampleMore': 'بيتحسب أكتر',
      'earnedExampleCaption': 'ده توضيح، مش أرقام حقيقية.',
      'earnedForWeight': 'التقييم بيتحسب قد إيه',
      'earnedNotCountTitle': 'اللي مش بيتحسب',
      'earnedNotCountAds': 'الإعلانات',
      'earnedNotCountPayment': 'أي فلوس بتتدفع',
      'earnedNotCountPrice': 'السعر',
      'earnedNotCountDistance': 'المسافة',
      'earnedNotCountOrders': 'الطلبات',
      'earnedNotCountFollowers': 'المتابعين على السوشيال ميديا',
      'earnedNotCountEngagement': 'اللايكات والمشاهدات والتفاعل',
      'earnedForTitle': '{business} وصل لمرتبته إزاي',
      'earnedRankIn': 'المرتبة {n} في {cat}',
      'earnedOpenBusiness': 'افتح {business}',
      'earnedMadeOf': 'النتيجة متكوّنة من إيه',
      'earnedFull': 'التقييم بيتحسب بوزنه كامل',
      'earnedBuilding': 'التقييم لسه بيتبني',
      'earnedScaleFew': 'مراجعات قليلة',
      'earnedScaleMany': 'مراجعات كتير',
      'earnedFewTitle': 'لسه المراجعات قليلة',
      'earnedFewBody': 'فتقييمه بيتحسب أقل دلوقتي.',
      'earnedForRecent': 'المراجعات الجديدة',
      'earnedActivityBonus': 'زيادة المراجعات الجديدة',
      'earnedRecentNote': 'المراجعات اللي اتكتبت في آخر 30 يوم بتزوّد شوية. المراجعات القديمة عمرها ما بتنتهي، والمكان الهادي بس بيفوّت الزيادة.',
      'earnedForHelpful': 'تصويتات مفيدة',
      'earnedHelpfulBonus': 'زيادة التصويت المفيد',
      'earnedHelpfulNote': 'المراجعات اللي زباين تانيين علّموا عليها إنها مفيدة بتزوّد شوية.',
      'earnedReadReviews': 'اقرا المراجعات',
      'earnedGeneralLink': 'المرتبة بتتكسب إزاي عمومًا',
      'storeTabPosts': 'المنشورات',
      'feedHowEarned': 'وصل لمرتبته إزاي',
      'feedSeeWhatItOffers': 'شوف بيقدّم إيه',
      'rankedGridEmptyTitle': 'لا توجد متاجر تطابق هذا العرض',
      'rankedGridEmptyBodyAll':
          'جرّب ترتيبًا أو تصفية أخرى لرؤية متاجر أكثر.',
      'rankedGridEmptyBodyCategory':
          'جرّب فئة أخرى أو أزل أحد عوامل التصفية لرؤية متاجر أكثر.',
      'rankedGridResetFilters': 'إعادة تعيين التصفية',
      'rankedGridErrorTitle': 'المتاجر غير متاحة',
      'rankedGridErrorBody':
          'تعذّر تحميل المتاجر الآن. حاول مرة أخرى بعد قليل.',
      'rankedGridServiceType': 'نوع الخدمة',
      'rankedGridLocalBusiness': 'متجر محلي',
      'rankedDeskGridScopeNote':
          'الترتيب ونوع الخدمة يسريان على هذه القائمة فقط، لا على لوحة المتاجر المرتّبة أعلاه.',
      'arFixAImageUnavailable': 'الصورة غير متاحة',
      'arFixAOrderStatusReady': 'جاهز',
      'rankedMovingNow': 'يتحرك الآن',
      'rankedMovingNowWindow': 'في آخر تحديث',
      'rankedClimbing': 'يصعد',
      'rankedSliding': 'يهبط',
      'rankedRankedTileLabel': 'مُرتَّب',
      'rankedNothingMovedBody':
          'لم يغيّر أي متجر مركزه في آخر تحديث. ثبات اللوحة هو الحالة المعتادة، لا حالة تعطل.',
      'rankedRankHash': '#{rank}',
      'rankedEarnsTitle': 'كيف يكسب المتجر مركزه',
      'rankedEarnsRating':
          'يزداد وزن التقييم كلما تراكمت المراجعات — ويكتمل وزنه عند تسع مراجعات تقريبًا، فلا تشتري مراجعة واحدة متحمسة مركز الصدارة.',
      'rankedEarnsActivity':
          'يضيف النشاط الحديث ما يصل إلى ‎+0.20‎. المراجعات القديمة لا تنتهي صلاحيتها أبدًا — المتجر الهادئ يتنازل عن المكافأة فقط.',
      'rankedEarnsHelpful':
          'المراجعات التي يصفها المتسوقون بأنها مفيدة تضيف ما يصل إلى ‎+0.30‎.',
      'rankedThisMonth': 'هذا الشهر',
      // Screen 1e — Near me, map-first.
      'nearMeSearchHint': 'ابحث عن متاجر قريبة منك',
      'nearMeSheetEyebrow': 'المتاجر حسب المرتبة',
      'nearMeStoreCountOne': 'متجر واحد',
      'nearMeStoreCountOther': '{count} متجر',
      'nearMeLeaderLegend': 'الدبوس الممتلئ يتصدر الترتيب',
      'nearMeNoDistances': 'فعّل الموقع لعرض المسافات',
      'nearMeNoMappedStores': 'لا يوجد متجر هنا له إحداثيات على الخريطة بعد',
      // Screen 4e — Near me, desktop.
      'nearMeSortBestRanked': 'الأعلى ترتيبًا',
      'nearMeOpenStore': 'افتح المتجر',
      'nearMeDirections': 'الاتجاهات',
      'nearMeZoomIn': 'تكبير',
      'nearMeZoomOut': 'تصغير',
      // Screens 9b / 8f — Near me by distance, and without a location.
      'nearMeV2ShopCountOne': 'متجر واحد',
      'nearMeV2ShopCountOther': '{count} متجر',
      'nearMeV2FromArea': 'من {area}',
      'nearMeV2SearchShops': 'ابحث في المتاجر القريبة بالاسم',
      'nearMeV2SearchHint': 'اسم المتجر',
      'nearMeV2CloseSearch': 'إغلاق البحث',
      'nearMeV2ChangeLocation': 'تغيير الموقع',
      'nearMeV2FullMap': 'الخريطة كاملة',
      'nearMeV2BackToList': 'العودة إلى القائمة',
      'nearMeV2HideMap': 'إخفاء الخريطة',
      'nearMeV2ShowMap': 'إظهار الخريطة',
      'nearMeV2MapUnavailable': 'الخريطة غير متاحة',
      'nearMeV2HoursAsWritten': 'المواعيد كما كتبها المتجر: {hours}',
      'nearMeV2NoHours': 'لم تُذكر مواعيد',
      'nearMeV2Go': 'اذهب',
      'nearMeV2GoTo': 'الاتجاهات إلى {name}',
      'nearMeV2UnitMetres': 'م',
      'nearMeV2UnitKilometres': 'كم',
      'nearMeV2MetresSpoken': '{count} متر',
      'nearMeV2KilometresSpoken': '{count} كيلومتر',
      'nearMeV2NoNameMatch': 'لا يوجد متجر قريب بهذا الاسم',
      'nearMeV2PermissionHeadline': 'فعّل الموقع\nوستتغير ثلاثة أشياء',
      'nearMeV2ReasonDistanceTitle': 'تظهر المسافات هنا',
      'nearMeV2ReasonDistanceBody': 'وحتى ذلك الحين لن نخمّن أي مسافة',
      'nearMeV2ReasonFeeTitle': 'تصبح رسوم التوصيل حقيقية',
      'nearMeV2ReasonFeeBody': 'تُحسب رسوم كل متجر من بُعده عنك',
      'nearMeV2ReasonSharedTitle': 'موقع واحد يُستخدم في كل مكان',
      'nearMeV2ReasonSharedBody': 'يستخدمه الدفع ومسافات لوحة الترتيب أيضًا',
      'nearMeV2UseMyLocation': 'استخدم موقعي',
      'nearMeV2TypeAddress': 'اكتب عنوانًا بدلًا من ذلك',
      'nearMeV2LocationDenied':
          'رُفض الوصول إلى الموقع. اسمح به من إعدادات المتصفح أو الجهاز.',
      'nearMeV2LocationServicesOff':
          'خدمات الموقع متوقفة. شغّلها لعرض المسافات.',
      'nearMeV2LocationFailed': 'لم يصل موقعك. حاول مرة أخرى.',
      'nearMeV2FallbackEyebrow': 'في الأثناء — حسب الترتيب',
      'nearMeV2NoDistance': 'بلا مسافة',
      'nearMeV2AddressTitle': 'اكتب عنوانًا',
      'nearMeV2AddressHint': 'الشارع، المنطقة، المدينة',
      'nearMeV2AddressFind': 'ابحث عن هذا العنوان',
      // Screen 2i — onboarding, role selection.
      'roleWhichSideTitle': 'في أي جانب من السوق أنت؟',
      'roleSwitchLaterBody':
          'يمكن للمتسوق أن يفتح متجراً لاحقاً من حسابه. أما صاحب المتجر فيُعدّ متجره في الخطوة التالية.',
      'roleRunStoreTitle': 'أنا صاحب متجر',
      'roleRunStoreBody':
          'اظهر للمتسوقين عبر الترتيب، وشارك منشوراتك، وأدر طلباتك من أولها إلى آخرها.',
      'roleShopTitle': 'أنا هنا للتسوق',
      'roleShopBody':
          'تابع ترتيب المتاجر القريبة، وتابع ما يعجبك منها، واطلب توصيلاً أو استلم من المتجر.',
      'roleContinueLabel': 'متابعة',
      'roleChooseOneHint': 'اختر واحداً للمتابعة.',
      'roleContinueAsShopper': 'المتابعة كمتسوق',
      'roleContinueAsStore': 'المتابعة كصاحب متجر',
      'roleNextForShopper': 'التالي: اسمك. أما الهاتف والمدينة والصورة وما تتسوّقه فاختيارية.',
      'roleNextForStore': 'التالي: اسم متجرك وتصنيفه وصورته وعنوانه وموقعه على الخريطة وساعات العمل.',
      'rolePreparingTitle': 'نجهّز حسابك',
      'rolePreparingBody': 'نتحقق من دورك المحفوظ قبل أن نسألك أي شيء.',
      'roleVerifyFailedTitle': 'تعذر التحقق من حسابك حتى الآن',
      'roleVerifyFailedBody':
          'أعد المحاولة وسنجلب ملفك مرة أخرى. لم يُحفظ أي شيء.',
      'roleWelcomeBackTitle': 'أهلاً بعودتك',
      'roleWelcomeBackBody': 'لقد اخترت من قبل. نأخذك إلى هناك الآن.',
      'roleSaveFailedTitle': 'تعذر حفظ اختيارك',
      // Screen 4h — onboarding, role selection, desktop. See the English map.
      'roleValueHeadline':
          'العلامات المحلية التي تستحق أن تعرفها — يرتّبها عملاء حقيقيون.',
      'roleValueBody':
          'ليس بالإنفاق على الإعلانات. مكان المتجر في الترتيب يأتي من تقييماته، مرجّحةً بعدد من تركوها، ومن حداثة المراجعات عليه.',
      // Plural agrees with 3–10; revisit if the confidence term changes.
      'roleValueReviewsLabel': 'مراجعات قبل أن يُحتسب التقييم بكامل وزنه',
      'roleValueRtlLabel': 'دعم كامل للكتابة من اليمين إلى اليسار',
      'roleStoreGetsRank': 'مرتبتك وكيف ترتقي فيها',
      'roleStoreGetsOrders': 'الطلبات والمنتجات',
      'roleShopGetsBoard': 'الترتيب حسب الفئة',
      'roleShopGetsNearby': 'متاجر بالقرب منك',
      // خطوة الملف الشخصي للمتسوق. انظر الخريطة الإنجليزية.
      'customerSetupTitle': 'نبذة عنك',
      'customerSetupSubtitle':
          'اسمك هو ما يراه المتجر على طلبك. وما عدا ذلك اختياري.',
      'customerSetupPhotoChange': 'تغيير الصورة',
      'customerSetupPhotoNote':
          'اختياري. يمكنك إضافتها لاحقاً من ملفك الشخصي.',
      'customerSetupPhotoFailed': 'تعذر فتح صورك.',
      'customerSetupNameRequired': 'أضف اسمك للمتابعة.',
      'customerSetupPhoneNote':
          'يُحفظ في ملفك ليتمكن المتجر من التواصل معك بشأن طلبك.',
      'customerSetupCityNote': 'اختياري — يُحفظ في ملفك الشخصي.',
      'customerSetupCategoriesTitle': 'ما الذي تتسوّقه؟',
      'customerSetupCategoriesNote':
          'اختر ما تشاء. تُحفظ في ملفك الشخصي، ولا يُرشَّح بها الترتيب ولا البحث بعد.',
      'customerSetupCta': 'إكمال الإعداد',
      'customerSetupSaving': 'نحفظ ملفك الشخصي…',
      'customerSetupUploading': 'نرفع صورتك…',
      'customerSetupSaved': 'كل شيء جاهز',
      'customerSetupSaveFailedTitle': 'تعذر حفظ ملفك الشخصي',
      'customerSetupUnconfirmed':
          'تم حفظ ملفك، لكن لم نتمكن من تأكيد إعداد حسابك. حاول مرة أخرى.',
      'customerSetupSwitchLink': 'لست متسوقاً؟ أنشئ متجراً بدلاً من ذلك',
      'customerSetupSwitchTitle': 'التحويل إلى حساب متجر؟',
      'customerSetupSwitchBody':
          'ستُعدّ متجرك بعد ذلك بدلاً من ملف المتسوق. ويمكنك الرجوع من صفحة الإعداد ما دام المتجر لم يُنشأ بعد.',
      'customerSetupSwitchConfirm': 'التحويل إلى متجر',
      'customerSetupSwitchFailed': 'تعذر تحويل حسابك الآن. حاول مرة أخرى.',
      'customerSetupSwitched': 'أصبح حسابك حساب متجر.',
      'customerSetupSettingsTitle': 'إعدادات الملف الشخصي',
      'customerSetupSettingsSubtitle': 'حدِّث بياناتك دائماً.',
      // شاشة 2b — ملف المتجر (الغلاف، بطاقات الأرقام، أزرار الإجراءات، الأقسام).
      'storeRankEyebrow': 'المرتبة',
      'storeScoreEyebrow': 'النتيجة',
      'storeDistanceEyebrow': 'المسافة',
      'storeRankedInLive': 'في {category}، مباشر',
      'storeRankedOverallLive': 'الترتيب العام، مباشر',
      'storeMovedUpThisMonth': 'صعد {count} عن الشهر الماضي',
      'storeMovedDownThisMonth': 'نزل {count} عن الشهر الماضي',
      'storeServiceDelivery': 'التوصيل متاح',
      'storeServiceInStore': 'في المتجر فقط',
      'storeChatAction': 'محادثة',
      'storeKmUnit': 'كم',
      'storeChatUnavailable': 'تعذر فتح المحادثة الآن.',
      // Screen 1c — Search (products and stores, never mixed).
      'searchSplitHint': 'ابحث في المنتجات والمتاجر',
      'searchClearQuery': 'مسح البحث',
      'searchSegmentProducts': 'المنتجات',
      'searchSegmentStores': 'المتاجر',
      'searchCountsSummary': '{products} منتج · {stores} متجر',
      'searchOrderBestRanked': 'الأعلى ترتيبًا',
      'searchOrderNewest': 'الأحدث',
      'searchOrderPriceLowHigh': 'السعر: الأقل أولاً',
      'searchOrderPriceHighLow': 'السعر: الأعلى أولاً',
      'searchOrderTooltip': 'تغيير الترتيب',
      'searchFilterPrice': 'السعر',
      'searchFilterCategory': 'الفئة',
      'searchFilterLocation': 'الموقع',
      'searchPriceUnder': 'أقل من {max} ج.م',
      'searchPriceBetween': '{min}–{max} ج.م',
      'searchClearFilter': 'إزالة {filter}',
      'searchPromotedEyebrow': 'المتجر الأعلى ترتيبًا لهذا البحث',
      'searchPromotedRankInCategory': 'في {category}',
      'searchPromotedRankOverall': 'الترتيب العام',
      'searchOpenStore': 'افتح',
      'searchStoreMatchesOne': 'منتج واحد مطابق',
      'searchStoreMatchesOther': '{count} منتج مطابق',
      'searchStoreMatchedByName': 'مطابق بالاسم',
      'searchStoreUnranked': 'غير مصنّف بعد',
      'searchNoProductsTitle': 'لا توجد منتجات مطابقة',
      'searchNoProductsBody':
          'ما زالت هناك متاجر مطابقة لهذا البحث. انتقل إلى المتاجر لمعرفتها.',
      'searchNoStoresTitle': 'لا توجد متاجر مطابقة',
      'searchNoStoresBody':
          'ما زالت هناك منتجات مطابقة لهذا البحث. انتقل إلى المنتجات لعرضها.',
      'searchNothingTitle': 'لا توجد نتائج',
      'searchNothingBody': 'جرّب كلمات أقل، أو أزل أحد المرشحات.',
      'searchResultsUnavailable': 'تعذر تحميل النتائج الآن.',
      'searchAddToCartFailed': 'تعذرت إضافة هذا المنتج إلى السلة الآن.',
      'searchAddToCartPending': 'جارٍ التحقق من جلستك…',
      // Screen 3b — the desktop filter rail.
      'searchFiltersTitle': 'المرشحات',
      'searchFiltersClearAll': 'مسح الكل',
      'searchFilterPriceEgp': 'السعر، ج.م',
      'searchFilterService': 'الخدمة',
      'searchServiceDeliveryOnly': 'يشمل البحث منتجات التوصيل فقط.',
      'searchLocationAll': 'كل المواقع',
      'searchFilterStanding': 'مرتبة المتجر',
      'searchStandingTopTen': 'أفضل 10 فقط',
      'searchStandingUnavailable': 'لا يحمل أي متجر مطابق لهذا البحث مرتبةً بعد.',
      'searchQueryHeading': '«{query}»',
      'searchAllResultsHeading': 'كل النتائج',
      // البحث 9a — المنتجات بلا ترتيب.
      'searchGridItemsOne': 'منتج واحد',
      'searchGridItemsOther': '{count} منتج',
      'searchGridStoresOne': 'متجر واحد',
      'searchGridStoresOther': '{count} متجر',
      // Counted-noun forms (see `_countPhrase`): Two is the dual and carries
      // no numeral, Few (3–10) the plural, Many (11–99) the accusative
      // singular. Other stays the plain singular for 0 and 100+.
      'rankedReviewCountTwo': 'مراجعتان',
      'rankedReviewCountFew': '{count} مراجعات',
      'rankedReviewCountMany': '{count} مراجعة',
      'nearMeStoreCountTwo': 'متجران',
      'nearMeStoreCountFew': '{count} متاجر',
      'nearMeStoreCountMany': '{count} متجرًا',
      'nearMeV2ShopCountTwo': 'متجران',
      'nearMeV2ShopCountFew': '{count} متاجر',
      'nearMeV2ShopCountMany': '{count} متجرًا',
      'searchStoreMatchesTwo': 'منتجان مطابقان',
      'searchStoreMatchesFew': '{count} منتجات مطابقة',
      'searchStoreMatchesMany': '{count} منتجًا مطابقًا',
      'searchGridItemsTwo': 'منتجان',
      'searchGridItemsFew': '{count} منتجات',
      'searchGridItemsMany': '{count} منتجًا',
      'searchGridStoresTwo': 'متجران',
      'searchGridStoresFew': '{count} متاجر',
      'searchGridStoresMany': '{count} متجرًا',
      'rankedGridStoreCountOne': 'متجر واحد',
      'rankedGridStoreCountOther': '{count} متجر',
      'rankedGridStoreCountTwo': 'متجران',
      'rankedGridStoreCountFew': '{count} متاجر',
      'rankedGridStoreCountMany': '{count} متجرًا',
      'searchGridSortTitle': 'ترتيب حسب',
      'searchGridSortCheapest': 'الأرخص أولاً',
      'searchGridSortMostExpensive': 'الأغلى أولاً',
      'searchGridSortClosest': 'الأقرب',
      'searchGridNothingMatched': 'لا شيء يطابق «{query}»',
      'searchGridNothingBody': 'جرّب كلمة أقصر، أو تحقّق من الإملاء.',
      'searchGridClearFilters': 'مسح المرشحات',
      'searchGridOfflineTitle': 'تعذّر الوصول إلى المتاجر',
      'searchGridTryAgain': 'حاول مرة أخرى',
      'storeProfileMissingTitle': 'هذا المتجر غير متاح',
      'storeProfileMissingBody': 'قد يكون الرابط قديماً، أو تمت إزالة المتجر.',
      // شاشة 4b — ملف المتجر، سطح المكتب.
      'storeChatWithStore': 'تحدث مع المتجر',
      'storeAllCategories': 'كل الفئات',
      'storeScoreTileLabel': 'النتيجة',
      // شاشة 1d — تفاصيل المنتج (الصورة، السعر، ترتيب المتجر، شريط الإجراءات).
      'productReviewsTile': 'المراجعات',
      'productFromYou': 'من موقعك',
      'productStoreCityTile': 'مدينة المتجر',
      'productBuyNow': 'اشترِ الآن',
      // Screen 4a — product detail, desktop.
      'productMoreFromStore': 'المزيد من هذا المتجر',
      'productAllProductsCount': 'كل المنتجات ({count})',
      'productInStock': 'متوفر',
      'productInStorePickup': 'استلام من المتجر',
      'productNoDescription': 'لم يكتب المتجر وصفاً لهذا المنتج بعد.',
      'productLinkCopied': 'تم نسخ الرابط',
      'productSignInToSave': 'سجّل الدخول لحفظ المنتجات.',
      'productMissingTitle': 'هذا المنتج غير متاح',
      'productMissingBody': 'قد يكون الرابط قديماً، أو تمت إزالة المنتج.',
      // إصلاحات: مفتاحا language وtheme لم يكونا في أي من الخريطتين.
      // ومفتاحا settings وmyOrders موجودان بالعربية أعلاه.
      'language': 'اللغة',
      'theme': 'المظهر',
      // شاشة 2g — حسابي (بطاقة الملف، شبكة البطاقات، المراجعات، الإعدادات).
      'youEditAction': 'تعديل',
      'youAddYourName': 'أضف اسمك',
      'youFavouritesLabel': 'المفضلة',
      'youSavedNone': 'لا شيء محفوظ بعد',
      'youSavedOne': 'عنصر محفوظ واحد',
      'youSavedMany': '{count} عناصر محفوظة',
      'youOrdersActiveNone': 'لا طلبات نشطة',
      'youOrdersActiveOne': 'طلب نشط واحد',
      'youOrdersActiveMany': '{count} طلبات نشطة',
      'youCartNone': 'السلة فارغة',
      'youCartOne': 'عنصر واحد',
      'youCartMany': '{count} عناصر',
      'youChatsNone': 'لا جديد',
      'youChatsOne': 'رسالة واحدة غير مقروءة',
      'youChatsMany': '{count} رسائل غير مقروءة',
      'youReviewsTitle': 'مراجعاتك تحرّك الترتيب',
      'youReviewsBody':
          '{reviews} · وجدها {helpful} من المتسوقين مفيدة، وهذا احتُسب في مرتبة تلك المتاجر.',
      'youReviewsBodyNoHelpful': '{reviews}، وتُحتسب في مرتبة تلك المتاجر.',
      'youReviewsOneWritten': 'مراجعة واحدة مكتوبة',
      'youReviewsManyWritten': '{count} مراجعات مكتوبة',
      'youReviewsEmptyTitle': 'المراجعات هي ما يحرّك الترتيب',
      'youReviewsEmptyBody':
          'لم تكتب واحدة بعد. مراجعة بعد الطلب تُحتسب في مرتبة ذلك المتجر.',
      'youSwitchToBusiness': 'التبديل إلى وضع الأعمال',
      'youSignOutConfirmTitle': 'تسجيل الخروج؟',
      'youSignOutConfirmBody': 'تبقى مفضلاتك وطلباتك وسلتك على حسابك.',
      'youLoadFailedTitle': 'تعذر تحميل حسابك',
      'youLoadFailedBody': 'أعد المحاولة وسنجلبه مرة أخرى. لم يتغير أي شيء.',
      // Screen 2e — cart & checkout.
      'checkoutItemsNone': 'لا عناصر',
      'checkoutItemsOne': 'عنصر واحد',
      'checkoutItemsMany': '{count} عناصر',
      'checkoutLineDelivery': 'توصيل',
      'checkoutLinePickup': 'استلام من المتجر',
      'checkoutLineQuantity': '× {count}',
      'checkoutStepContact': 'بيانات التواصل',
      'checkoutStepPayment': 'الدفع',
      'checkoutAddressHint': 'الشارع، المبنى، الدور',
      'checkoutFeeByDistance': 'رسوم التوصيل، حسب المسافة',
      'checkoutFeeStraightLine': '{km} كم بخط مستقيم',
      'checkoutFeeFromCurrentLocation': '{km} كم من موقعك الحالي، بخط مستقيم',
      'checkoutFeeLocating': 'جارٍ تحديد العنوان…',
      'checkoutAddressNotFound':
          'لم نعثر على هذا العنوان. أضف المنطقة والمدينة، أو استخدم موقعك.',
      'checkoutAddressLookupUnavailable':
          'لا يمكن تحديد العناوين المكتوبة هنا بعد. استخدم موقعك لحساب رسوم التوصيل.',
      'checkoutAddressLookupFailed':
          'تعذّر البحث عن هذا العنوان الآن. حاول مرة أخرى، أو استخدم موقعك.',
      'checkoutLocationFoundTypeStreet':
          'تم تحديد موقعك. اكتب الشارع والمبنى ليصل إليك المندوب.',
      'checkoutLocationDenied':
          'تم رفض الوصول إلى الموقع. اسمح به من إعدادات المتصفح أو الجهاز، أو اكتب عنوانك.',
      'checkoutLocationServicesOff':
          'خدمات الموقع متوقفة. شغّلها، أو اكتب عنوانك.',
      'checkoutFeeNeedsAddress':
          'أضف عنوانك وتُحتسب رسوم التوصيل حسب المسافة.',
      'checkoutFeeNoStoreLocation':
          'لا يوجد موقع مسجَّل لهذا المتجر، لذا تعذّر حساب رسوم التوصيل.',
      'checkoutFeePending': 'لم تُحتسب بعد',
      'checkoutCashOnly': 'الدفع نقداً عند الاستلام — الطريقة الوحيدة المتاحة اليوم',
      'checkoutSubtotal': 'المجموع الفرعي',
      'checkoutTotalNotFinal': 'الإجمالي ليس نهائياً حتى تُحتسب رسوم التوصيل.',
      'checkoutCourierNote':
          'تدفع للمندوب نقداً عند الاستلام. الطلب الذي يصل المتجر يسجّل قيمة المنتجات، ورسوم التوصيل تُسوّى عند الباب.',
      'checkoutPlaceOrder': 'تأكيد الطلب',
      'checkoutEmptyTitle': 'لا يوجد ما تدفع مقابله',
      'checkoutEmptyBody': 'أضف شيئاً إلى سلتك وسيظهر هنا.',
      'checkoutLoadFailedBody':
          'تعذّر تحميل سلتك. أعد المحاولة — لم يتم طلب أي شيء.',
      'checkoutOrderPlacedBody': 'الطلب {number} وصل إلى المتجر.',
      'checkoutOrderPlacedBodyNoNumber': 'وصل طلبك إلى المتجر.',
      // ── Screen 4c, Checkout on desktop ────────────────────────────────
      'checkoutDesktopHeading': '{items} من {store}',
      'checkoutSplitAllDelivery':
          'كلها للتوصيل. تُحتسب الرسوم حسب المسافة من المتجر إلى عنوانك.',
      'checkoutSplitAllPickup':
          'كلها للاستلام من المتجر، لذا لا توجد رسوم توصيل.',
      'checkoutSplitMixed':
          '{delivery} للتوصيل و{pickup} للاستلام من المتجر. تصل إلى المتجر كطلب توصيل واحد إلى عنوانك، برسوم توصيل واحدة.',
      'checkoutSubtotalItems': 'المجموع الفرعي، {items}',
      'checkoutPlacedNote':
          'عند تأكيد الطلب يظهر لك رقمه هنا، ويظهر الطلب في لوحة تحكم المتجر.',
      // ── The cart (`ui/pages/User/delivery_cart.dart`) ──────────────────
      'cartGoodsOnlyNote':
          'قيمة المنتجات فقط. تُحسب رسوم التوصيل عند الدفع حسب عنوانك.',
      'cartBlockedGeneric': 'يوجد في سلتك ما لا يمكن طلبه الآن.',
      'cartQuantityFailed': 'تعذّر تحديث الكمية. لم تتغيّر سلتك.',
      'cartIncreaseQuantity': 'إضافة واحدة',
      'cartDecreaseQuantity': 'إزالة واحدة',
      // ── Screen 2f, Orders ─────────────────────────────────────────────
      'ordersTabActive': 'نشطة',
      'ordersTabCompleted': 'مكتملة',
      'ordersStatusPreparing': 'قيد التحضير',
      'ordersStatusOnTheWay': 'في الطريق',
      'ordersStagePlaced': 'تم الطلب',
      'ordersStagePickedUp': 'تم الاستلام',
      'ordersItemsOne': 'عنصر واحد',
      'ordersItemsMany': '{count} عناصر',
      'ordersActiveEmptyTitle': 'لا توجد طلبات في الطريق',
      'ordersActiveEmptyBody': 'يظهر هنا تقدّم أي طلب تقوم به حتى يصل إليك.',
      'ordersCompletedEmptyTitle': 'لم يكتمل أي طلب بعد',
      'ordersCompletedEmptyBody':
          'تبقى الطلبات التي وصلت والتي أُلغيت هنا، مع ما دفعته.',
      'ordersDetailsTitle': 'تفاصيل الطلب',
      'ordersReferenceLabel': 'رقم الطلب',
      'ordersPaymentLabel': 'الدفع',
      'ordersNoTimelineForCancelled': 'تم إلغاء هذا الطلب.',
      'ordersNoTimelineForClosed': 'هذا الطلب مُغلق.',
      'ordersStatusRefunded': 'تم الاسترداد',
      'ordersStatusReturned': 'تم الإرجاع',
      'ordersProductUnavailable': 'المنتج غير متاح',
      'ordersDeliveryDistance': '{km} كم',
      'ordersTotalIncludesDelivery': 'يشمل التوصيل',
      // الشاشة 4f — الحساب على سطح المكتب.
      'accountBusinessCaption': 'ترتيب متجرك وطلباته ومراجعاته على الجانب الآخر.',
      // الشاشة 2h — لوحة تحكم المتجر.
      'dashboardModeEyebrow': 'وضع الأعمال',
      'dashboardSwitchToShopping': 'العودة إلى التسوق',
      'dashboardYourStore': 'متجرك',
      'dashboardRankEyebrow': 'مرتبتك',
      'dashboardRankedIn': 'في {category}',
      'dashboardRankedOverall': 'إجمالاً',
      'dashboardScoreEyebrow': 'النتيجة',
      'dashboardOutOfFive': 'من 5.0',
      'dashboardOrdersEyebrow': 'الطلبات',
      'dashboardToday': 'اليوم',
      'dashboardClimbTitle': 'كيف ترتقي من #{rank}',
      'dashboardClimbTitleUnranked': 'كيف يعمل الترتيب',
      'dashboardRatingWeightTerm': 'وزن التقييم',
      'dashboardRatingWeightNote':
          'تقييمك {score} يُحتسب بجزء من وزنه حتى تسع مراجعات — بقيت {count}.',
      'dashboardFreshnessTerm': 'مكافأة النشاط الحديث',
      'dashboardHelpfulnessTerm': 'مكافأة المراجعات المفيدة',
      'dashboardOfWord': 'من',
      'dashboardOfCap': '{value} من {cap}',
      'dashboardGainRatingWeight':
          'أكبر مكسب متبقٍ لك هو المراجعات. عند تسع مراجعات يحمل التقييم وزنه الكامل في الترتيب، وتحتاج {count} أخرى.',
      'dashboardGainHelpfulness':
          'أكبر مكسب متبقٍ لك هو مراجعات يصفها المتسوقون بأنها مفيدة. العدد وحده لن يفيد — وزن التقييم بلغ حده الأقصى عند {count} مراجعة.',
      'dashboardGainFreshness':
          'أكبر مكسب متبقٍ لك هو مراجعة مكتوبة حديثاً. العدد وحده لن يفيد — وزن التقييم بلغ حده الأقصى عند {count} مراجعة.',
      'dashboardGainNone':
          'كل مكافآت المعادلة بلغت سقفها. من هنا لا تتحرك النتيجة إلا بمتوسط تقييم أعلى.',
      'dashboardNoReviewsBody':
          'لم يُقَس شيء بعد. يبدأ الترتيب بالمراجعات، وعند تسع مراجعات يحمل التقييم وزنه الكامل — تلك هي المسافة كلها إلى المنافسة.',
      'dashboardRunTheStore': 'إدارة المتجر',
      'dashboardAddProduct': 'إضافة منتج',
      'dashboardNewPost': 'منشور جديد',
      'dashboardAnalytics': 'التحليلات',
      'dashboardEditProfile': 'تعديل الملف',
      'dashboardTables': 'الطاولات',
      'dashboardOpenOrders': '{count} قيد التنفيذ',
      'dashboardUnavailableTitle': 'تعذر تحميل متجرك',
      'dashboardUnavailableBody':
          'أعد المحاولة وسنجلبه مرة أخرى. لم يتغير أي شيء.',
      // الشاشة 3c — لوحة تحكم المتجر على سطح المكتب.
      'dashboardOverview': 'نظرة عامة',
      'dashboardRankLive': 'يتحدّث الترتيب مع وصول المراجعات',
      'dashboardOrdersTodayEyebrow': 'طلبات اليوم',
      'dashboardOpenInQueue': '{count} مفتوحة في القائمة',
      'dashboardQueueClear': 'لا شيء مفتوح',
      'dashboardOfStoresIn': 'من أصل {count} متجر في {category}',
      'dashboardOfStoresOverall': 'من أصل {count} متجر إجمالاً',
      'dashboardLiveBreakdown': 'تفصيل مباشر للنتيجة',
      'dashboardRatingWeightMaxed':
          'وزن التقييم — بلغ حده الأقصى عند {count} مراجعة',
      'dashboardFullStrength': 'بكامل وزنه',
      'dashboardOpenOrdersTitle': 'الطلبات المفتوحة',
      'dashboardNoOpenOrders':
          'لا شيء بانتظارك. تظهر الطلبات الجديدة هنا لحظة تقديمها.',
      'dashboardOrdersUnavailable': 'تعذر تحميل الطلبات الآن.',
      'dashboardAccept': 'قبول',
      'dashboardAcceptFailed': 'تعذر قبول الطلب. لم يتغير أي شيء.',
      'dashboardGoodsOnly': 'قيمة المنتجات فقط',
      'dashboardNewestReview': 'أحدث مراجعة',

      // شاشة 2c — التقييمات (تشريح الدرجة، ما يذكره الناس، «مفيد»).
      'reviewHelpfulAction': 'مفيد',
      // The signed number is wrapped in LEFT-TO-RIGHT MARKs (U+200E). Without
      // them the '+' is a bidi-neutral character at the end of an RTL run and
      // renders on the wrong side of the digits — "0.30+" instead of "+0.30",
      // which reads as a different claim.
      'reviewHelpfulLiftsRank':
          'أصوات «مفيد» ترفع مرتبة هذا المتجر، حتى ‎+0.30‎',
      'reviewsInLastThirtyDays': '{count} خلال آخر 30 يوماً',
      'reviewsFreshnessBonusEarned': 'مكافأة الحداثة مستحقة',
      'reviewsBeTheFirst': 'كن أول من يشارك تجربته',
      'reviewsSortMostHelpful': 'الأكثر فائدة',
      'reviewsSortLowestRated': 'الأقل تقييماً',
      'reviewsSortTooltip': 'ترتيب المراجعات',
      'reviewsStarBreakdown': '{stars} نجوم، {count} مراجعة',
      'reviewsMentionedIn': 'ورد في {count} مراجعة: {phrase}',

      // Screen 4g — Store reviews, desktop. The ±0.05 is wrapped in LRM marks
      // for the same reason as +0.30 above: without them the sign renders on
      // the wrong side of the digits.
      'reviewsWhatPeopleMention': 'ما يذكره الناس',
      'reviewsMentionsNote':
          'مستخلصة من صياغة المراجعات بالعربية والإنجليزية. تصف ما يقوله الناس، ولا تغيّر النتيجة.',
      'reviewReply': 'رد',
      'reviewReplyEdit': 'تعديل الرد',
      'reviewReplyDelete': 'حذف الرد',
      'reviewReplyHint': 'اكتب ردًا علنيًا على هذه المراجعة',
      'reviewReplySend': 'نشر الرد',
      'reviewReplyFromBusiness': 'رد صاحب النشاط',
      'reviewReplyPublicNote': 'الكل يقدر يقرأ ردك، ومش بيغيّر النتيجة.',
      'reviewReplySaveFailed': 'ردك ما اتحفظش. حاول تاني.',
      'reviewReplyDeleted': 'اتحذف الرد',
      'reviewOwnerCannotReview':
          'مينفعش تكتب مراجعة لنشاطك. تقدر ترد على المراجعات.',
      'productManagerCafeNote':
          'أصناف الكافيه بتتعدّل من القائمة، نفس القائمة اللي بيقرا منها الكاشير ومنيو الـQR.',
      'productAvailableToOrder': 'متاح للطلب',
      'postPublish': 'انشر',
      'productFormAddButton': 'أضف المنتج',
      'productPhotoLabel': 'الصورة',
      'productDeleteAction': 'امسح المنتج ده',
      'orderHandToCourier': 'سلّم للمندوب',
      'orderCourierTakesOver': 'تطبيق المندوب بيكمّل من هنا ويعلّم إن الطلب اتسلّم.',
      'reviewsAllStars': 'كل النجوم',
      'reviewsStarFilterTooltip': 'تصفية حسب النجوم',

      // سلّم تنفيذ الطلب لدى المتجر — شاشة 3c وصفحة تفاصيل الطلب.
      'storeOrderUpdateStatus': 'تحديث الحالة',
      'storeOrderMarkConfirmed': 'تحديد كمؤكَّد',
      'storeOrderMarkPreparing': 'تحديد كقيد التحضير',
      'storeOrderMarkOutForDelivery': 'تحديد كخارج للتوصيل',
      'storeOrderMarkDelivered': 'تحديد كتم التسليم',
      'storeOrderMarkCollected': 'تحديد كتم الاستلام',
      'storeOrderCancelAction': 'إلغاء الطلب',
      'storeOrderCancelTitle': 'إلغاء هذا الطلب؟',
      'storeOrderCancelBody':
          'سيتم إبلاغ المشتري بإلغاء الطلب، ولا يمكن التراجع عن ذلك.',
      'storeOrderKeepOrder': 'الإبقاء على الطلب',
      'storeOrderStatusUpdated': 'تم تحديث حالة الطلب',
      'storeOrderStatusFailed': 'تعذّر تحديث حالة الطلب',
      'storeOrderNoNextStep': 'لا توجد خطوة تالية لهذا الطلب هنا.',
      'orderGoodsSubtotal': 'إجمالي البضاعة',
      'orderGoodsOnlyNote':
          'لم تُسجَّل رسوم توصيل على هذا الطلب، لذا هذا ثمن البضاعة وحدها.',
      'dashboardInclDelivery': 'شامل التوصيل',

      // ── نماذج محتوى المتجر ───────────────────────────────────────────────
      'productFormTitle': 'أضف منتجاً',
      'productFormSubtitle':
          'هذا ما يراه المتسوقون على لوحة الترتيب وفي البحث وعلى صفحة متجرك.',
      'productSectionBasics': 'المنتج',
      'productSectionBasicsNote':
          'الاسم والوصف كلاهما يدخل في البحث، فاكتبهما بالطريقة التي يسأل بها المتسوق عن المنتج.',
      'productSectionPricing': 'السعر والمخزون',
      'productSectionPricingNote':
          'كلاهما يصل إلى المتسوق مباشرة: السعر هو ما يُحصّل عند الدفع، والمخزون هو ما تسمح به صفحة المنتج والسلة.',
      'productSectionCategory': 'أين يُصنَّف',
      'productSectionCategoryNote':
          'مجموعات كتالوجك أنت. هي تبويبات مدير المنتجات وأقسام صفحة متجرك.',
      'productSectionMedia': 'الصورة',
      'productSectionMediaNote':
          'صورة واحدة. هي المنتج في كل مكان يظهر فيه: الشبكة ونتيجة البحث وسطر السلة.',
      'productSectionOffer': 'العرض',
      'productSectionOfferNote': 'شارة اختيارية تُرسم على بطاقة المنتج.',
      'productStockLabel': 'الوحدات المتوفرة',
      'productStockNote':
          'يُحفظ في مستوى المخزون الذي تقرأه كل الشاشات. تحت 5 تذكر صفحة المنتج كم بقي، وعند 0 يظهر المنتج كنافد.',
      'productNameHint': 'مثال: قميص كتان',
      'productOfferToggle': 'عرض خاص',
      'productOfferToggleNote': 'يرسم شارة على بطاقة المنتج.',
      'productOfferTextLabel': 'نص العرض',
      'productOfferTextHint': 'مثال: خصم 20%',
      'productCategoryLabel': 'مجموعة المنتج',
      'productCategoryMissing': 'اختر المجموعة التي ينتمي إليها هذا المنتج.',
      'productCategoryNone':
          'لم تسمِّ أي مجموعات منتجات بعد. سمِّها أولاً ليمكن تصنيف هذا المنتج ضمن إحداها.',
      'productCategoryAction': 'إدارة مجموعاتك',
      'productFulfilmentLabel': 'طريقة الاستلام',
      'productFulfilmentDelivery': 'يُوصَّل إلى المتسوق',
      'productFulfilmentInStore': 'يُستلم من المتجر',
      'productFulfilmentFromStore':
          'تحددها فئة متجرك، {category}. وهي التي تقرر إن كان هذا المنتج ينتقل إلى عنوان أم يُستلم شخصياً.',
      'productMediaOptionalNote':
          'اختيارية، لكن المنتج بلا صورة يظهر كمربع فارغ في كل شبكة.',
      'productSavingUpload': 'جارٍ رفع الصورة',
      'productSavingRecord': 'جارٍ حفظ المنتج',
      'productManagerTitle': 'منتجاتك',
      'productManagerSubtitle': 'كل ما أدرجه متجرك.',
      'productManagerSearch': 'ابحث في منتجاتك',
      'productManagerAll': 'الكل',
      'productManagerEmptyNote':
          'لا شيء في هذه المجموعة يطابق. جرّب مجموعة أخرى أو امسح البحث.',
      'productEditorSubtitle': 'تصل التغييرات إلى المتسوقين فور حفظها.',
      'productEditorLivePreview': 'كيف سيظهر',
      'productEditorMediaOnFile':
          'هناك صورة محفوظة بالفعل. اختر صورة جديدة لتحل محلها.',
      'productChangesSaved': 'تم حفظ تغييراتك',
      'productSaveFailed': 'تعذّر حفظ تغييراتك',
      'productDeleted': 'تم حذف المنتج',
      'productDeleteFailed': 'تعذّر حذف هذا المنتج',
      'productMediaUploadFailed': 'تعذّر رفع الصورة. لم يتغير أي شيء آخر.',
      'productNameRequired': 'اسم المنتج يجب ألا يقل عن 4 أحرف',
      'productPriceRequired': 'أدخل سعراً أكبر من 0',
      'productStockRequired': 'أدخل عدد الوحدات المتوفرة',
      'productStockSoldOut': 'نفدت الكمية',
      'productStockUnits': '{count} متوفرة',
      'postComposeSubtitle':
          'تظهر منشوراتك لكل من يتابع متجرك.',
      'postSectionMedia': 'صورة أو فيديو',
      'postSectionMediaNote': 'مطلوبة: يُبنى المنشور حول وسائطه.',
      'postSectionWords': 'ما تريد قوله',
      'postSectionWordsNote': 'التعليق أسفل الوسائط.',
      'postMediaReadyPhoto': 'الصورة جاهزة للنشر',
      'postMediaReadyVideo': 'الفيديو جاهز للنشر',
      'postMediaAdd': 'أضف صورة أو فيديو',
      'postMediaChange': 'غيّر الملف',
      'postPreviewNote': 'لم يُنشر بعد. هكذا سيُقرأ التعليق.',
      'postUploading': 'جارٍ رفع الوسائط',
      'postPublishing': 'جارٍ النشر',
      'productTypesTitle': 'مجموعات منتجاتك',
      'productTypesSubtitle': 'كيف ينقسم كتالوجك.',
      'productTypesSection': 'المجموعات',
      'productTypesSectionNote':
          'هي تبويبات صفحة متجرك، وكل منتج ضمن واحدة منها.',
      'productTypesHintFirst': 'مثال: قمصان',
      'productTypesSaved': 'تم حفظ مجموعات منتجاتك',
      'productTypesSaveFailed': 'تعذّر حفظ مجموعات منتجاتك',
      'productGroupsAddLabel':
          'مجموعة جديدة',
      'productGroupsAddAction':
          'أضف مجموعة',
      'productGroupsLimit':
          'لديك {max} مجموعة، وهو الحد الأقصى للمتجر.',
      'productGroupsNameLength':
          'استخدم من 2 إلى 40 حرفاً',
      'productGroupsNameTaken':
          'لديك مجموعة بهذا الاسم بالفعل',
      'productGroupsRename':
          'إعادة التسمية',
      'productGroupsRenameNote':
          'تنتقل منتجاتها معها إلى الاسم الجديد.',
      'productGroupsMoveUp':
          'نقل لأعلى',
      'productGroupsDeleteTitle':
          'حذف {name}؟',
      'productGroupsDeleteEmptyNote':
          'لا توجد منتجات في هذه المجموعة.',
      'productGroupsDeleteMoveNote':
          'تحتاج منتجاتها إلى مجموعة أخرى: {items}.',
      'productGroupsMoveTo':
          'انقلها إلى',
      'productTypesNextStep': 'التالي: أدرج منتجك الأول.',
      'productTypesModelDelivery': 'متجر توصيل',
      'productTypesModelInStore': 'داخل المتجر',
      'productTypesModelNote':
          'فئة متجرك هي التي تحدد ذلك، لا هذه المجموعات. وهي ما يخبر صفحة الدفع إن كان الطلب ينتقل إلى عنوان.',
      // ── Messaging and notifications ──────────────────────────────────────
      'notificationsToday': 'اليوم',
      'notificationsYesterday': 'أمس',
      'notificationsUnreadOne': 'إشعار واحد غير مقروء',
      'notificationsUnreadOther': '{count} إشعار غير مقروء',
      'notificationsUnreadTwo': 'إشعاران غير مقروءين',
      'notificationsUnreadFew': '{count} إشعارات غير مقروءة',
      'notificationsUnreadMany': '{count} إشعارًا غير مقروء',
      'notificationsAllReadNote': 'لا جديد لقراءته.',
      'notificationsEmptyBody': 'تصل هنا الطلبات والرسائل وتحديثات المتاجر.',
      'notificationsLoadFailed': 'تعذّر تحميل الإشعارات.',
      'notificationsFilteredEmptyTitle': 'لا شيء يطابق هذه المرشحات',
      'notificationsFilteredEmptyBody': 'أعد تفعيل فئة لعرض البقية.',
      'notificationNewOrderTitle': 'طلب جديد {order}',
      'notificationNewOrderBody': 'قدّم {customer} طلباً بقيمة {amount} ج.م.',
      'notificationNewMessageFrom': 'رسالة جديدة من {name}',
      'notificationNewMessageTitle': 'رسالة جديدة',
      'notificationNewMessageBody': 'لديك رسالة جديدة.',
      'notificationOrderStatusTitle': 'تحديث الطلب {order}',
      'notificationOrderStatusBody': 'حالة طلبك الآن: {status}.',
      'notificationTestBody': 'إشعار تجريبي أُرسل من هذا الجهاز.',
      'chatMessagesTitle': 'الرسائل',
      'chatNoMessagesYet': 'لا توجد رسائل بعد',
      'chatPickConversation': 'اختر محادثة',
      'chatPickConversationBody': 'اختر محادثة من القائمة لقراءتها هنا.',
      'chatRoomUnavailable':
          'لم تعد هذه المحادثة متاحة. افتحها مرة أخرى من رسائلك.',
      'chatSendLabel': 'إرسال',
      'chatMessageNotSent': 'تعذّر إرسال الرسالة. حاول مرة أخرى.',
      'chatFavoriteStoreTooltip': 'أضف هذا المتجر إلى المفضلة',
      'chatLoadFailed': 'تعذّر تحميل المحادثات.',
      'chatThreadLoadFailed': 'تعذّر تحميل هذه المحادثة.',

      // The account satellites — favourites, settings, edit profile.
      'favouritesUnavailable': 'تعذّر عرض المفضلة',
      'favouritesUnavailableBody':
          'تعذّر تحميل ما حفظته. تحقق من اتصالك وحاول مرة أخرى.',
      'favouritesProductsEmptyBody': 'اضغط على القلب في أي منتج وسينتظرك هنا.',
      'favouritesBrowseProducts': 'تصفح المنتجات',
      'favouritesStoresEmptyTitle': 'لا توجد متاجر محفوظة بعد',
      'favouritesStoresEmptyBody':
          'اضغط على القلب في أي متجر وسينتظرك هنا، مع مرتبته على اللوحة.',
      'favouritesBrowseStores': 'افتح اللوحة',
      'favouritesSaveStore': 'احفظ هذا المتجر',
      'favouritesRemoveStore': 'إزالة من المفضلة',
      'settingsLanguageResetDone': 'أصبحت اللغة تتبع جهازك',
      'editProfileSaved': 'تم حفظ الملف الشخصي',
      'editProfileSaveFailed': 'تعذّر حفظ ملفك الشخصي. حاول مرة أخرى.',
      'editProfilePhotoAction': 'تغيير الصورة',
      'tableEditorCreateTitle': 'طاولة جديدة',
      'tableEditorEditTitle': 'تعديل الطاولة',
      'tableEditorSubtitle': 'رقمها ومقاعدها ورمز QR الذي يمسحه ضيوفك.',
      'tableEditorIdentitySection': 'الطاولة',
      'tableEditorIdentityNote':
          'الرقم المطبوع على رمز QR والظاهر على كل طلب يأتي من هذه الطاولة.',
      'tableEditorPlacementSection': 'مكانها',
      'tableEditorPlacementNote': 'لطاقم الصالة. لا يرى الضيوف أيًا منها.',
      'tableStatusLabel': 'الحالة',
      'tableStatusNote':
          'ما يراه طاقم الصالة قبل أن يجلس أحد. الطلب المفتوح يجعل الطاولة مشغولة من تلقاء نفسه.',
      'tableNumberHint': 'مثال: 1، 2، A1، B2',
      'tableNumberRequired': 'أدخل رقم الطاولة',
      'tableCapacityHint': 'عدد المقاعد',
      'tableLocationHint': 'مثال: بالداخل، التراس، بجانب النافذة',
      'tableNotesHint': 'أي شيء ينبغي أن يعرفه طاقم الصالة',
      'tableCreateAction': 'إنشاء الطاولة',
      'tableUpdateAction': 'حفظ التغييرات',
      'tableCreatedSuccess': 'تم إنشاء الطاولة',
      'tableUpdatedSuccess': 'تم حفظ الطاولة',
      'tableUpdateFailed': 'تعذّر حفظ الطاولة',
      'tableDeleteTitle': 'حذف هذه الطاولة؟',
      'tableDeleteBody':
          'يتوقف رمز QR الخاص بها عن العمل فور حذفها، بما في ذلك أي نسخة مطبوعة وموضوعة على الطاولة بالفعل. لا يمكن التراجع عن هذا.',
      'tableDeletedSuccess': 'تم حذف الطاولة',
      'tableDeleteFailed': 'تعذّر حذف الطاولة',
      'tableQrSection': 'رمز QR',
      'tableQrNote':
          'اطبع هذا وضعه على الطاولة. مسحه يفتح قائمتك الخاصة بهذه الطاولة.',
      'tableQrHideAction': 'إخفاء رمز QR',
      'tableQrScanCaption': 'امسح لعرض القائمة',
      'tableQrUrlLabel': 'الرابط خلف الرمز',
      'tableQrDownloadAction': 'تنزيل',
      'tableQrDownloaded': 'تم تنزيل رمز QR',
      'tableQrDownloadFailed': 'تعذّر تنزيل رمز QR',
      'tableQrSaveFailed': 'تعذّر حفظ رمز QR',
      'tableQrShared': 'تمت مشاركة رمز QR',
      'tableQrShareFailed': 'تعذّرت مشاركة رمز QR',
      'tableQrLinkCopied': 'تم نسخ الرابط',
      'tableQrLinkCopyFailed': 'تعذّر نسخ الرابط',
      'tableGoToMenuAction': 'افتح القائمة',
      'tableQrSavedTo': 'تم حفظ رمز QR في {path}',
      'tableQrShareSubject': 'رمز QR للطاولة {number}',
      'tableQrShareBody': 'رمز QR للطاولة {number}\n\nامسح لعرض القائمة: {url}',
      'tableNoCapacityRecorded': 'لم يُسجَّل عدد المقاعد',
      'tableEditorSaveFailed': 'تعذّر حفظ الطاولة. حاول مرة أخرى.',
      // ── The café floor (POS) ────────────────────────────────────────────
      // The Arabic half of the block added to the 'en' map above. Every key
      // there has an entry here; the counts must stay equal.
      'posFloorWallOn': 'شاشة الحائط',
      'posFloorWallOff': 'مغادرة شاشة الحائط',
      'posFloorAddTable': 'إضافة طاولة',
      'posFloorEmptyTitle': 'لا توجد طاولات بعد',
      'posFloorEmptyBody':
          'أضف طاولة ورمز QR الخاص بها، وستصل الطلبات من ذلك المقعد إلى هنا.',
      'posFloorEmptyAction': 'أضف أول طاولة',
      'posFloorLoadFailed': 'تعذّر تحميل الصالة',
      'posFloorTableNumber': 'طاولة {number}',
      'posFloorUnnumbered': 'طاولة بلا رقم',
      'posFloorDeleteTitle': 'حذف هذه الطاولة؟',
      'posFloorDeleteBody':
          'ستُحذف الطاولة {number} ورمز QR الخاص بها نهائياً، ولا يمكن التراجع عن ذلك.',
      'posFloorDeleted': 'تم حذف الطاولة {number}',
      'posFloorDeleteFailed': 'تعذّر حذف الطاولة',
      'posFloorUrgentTitle': 'انتظار ٣٠ دقيقة أو أكثر',
      'posFloorWaiting': 'بالانتظار {minutes} دقيقة',
      'posFloorPriorityUrgent': 'عاجل',
      'posFloorPriorityHigh': 'مرتفع',
      'posFloorPriorityMedium': 'متوسط',
      'posFloorActiveCount': '{count} نشط',
      'posFloorClearTable': 'إخلاء الطاولة',
      'posFloorClearBody':
          'ستُعلَّم كل الطلبات النشطة على هذه الطاولة كمكتملة وتعود الطاولة إلى متاحة. هل تريد المتابعة؟',
      'posFloorCleared': 'تم إخلاء الطاولة، وطلباتها في السجل.',
      'posFloorClearFailed': 'تعذّر إخلاء الطاولة',
      'posFloorNoActiveBody': 'الطلبات المقدَّمة من هذه الطاولة تظهر هنا.',
      'posFloorNoHistory': 'لا توجد طلبات بعد',
      'posFloorNoHistoryBody': 'الطلبات المكتملة تظهر هنا.',
      'posFloorHistoryFailed': 'تعذّر تحميل السجل',
      'posFloorOrdersFailed': 'تعذّر تحميل الطلبات',
      'posFloorOrderNumber': 'طلب {id}',
      'posFloorAssignWaiter': 'تعيين نادل',
      'posFloorWaiterName': 'اسم النادل',
      'posFloorAssign': 'تعيين',
      'posFloorSplit': 'تقسيم',
      'posFloorSplitCreated': 'تم إنشاء الطلب المقسَّم {id}',
      'posFloorOrderDetails': 'تفاصيل الطلب',
      'posFloorPlaced': 'وقت الطلب',
      'posFloorStatusUpdated': 'تم تعليم الطلب {status}',
      'posFloorOrderCompleted': 'اكتمل الطلب وانتقل إلى السجل',
      'posFloorStatusFailed': 'تعذّر تحديث الطلب',
      'posFloorSeatsCount': '{count} مقاعد',
      'posWallTitle': 'شاشة المطبخ',
      'posWallNoStore': 'لا يوجد متجر مفتوح على هذا الجهاز',
      'posWallNoStoreBody':
          'تعرض هذه الشاشة المتجر الذي دخلته عبر رمز QR، أو المتجر الذي يملكه هذا الحساب. سجّل الدخول بحساب المالك، أو افتح قائمة طاولة من رمزها.',
      'posWallBack': 'العودة إلى الصالة',
      'posWallCaughtUp': 'لا شيء ينتظر',
      'posWallNoItems': 'لا شيء في هذا الطلب',
      'posWallTableSummary': '{orders} طلبات · {items} عناصر',
      'posWallClearTitle': 'إخلاء هذه الطلبات؟',
      'posWallClearBody': 'ستُعلَّم {count} طلبات كمكتملة.',
      'posWallMarked': 'تم تعليم {count} طلبات {status}',
      'posWallUpdateFailed': 'تعذّر تحديث الطلبات',
      'posWallOrderStatus': 'حالة الطلب',
      'posWallOpenCount': '{count} مفتوح',
      'posStatusPreparing': 'قيد التحضير',
      'posStatusReady': 'جاهز',
      'posStatusCompleted': 'مكتمل',
      'posMarkComplete': 'إنهاء',
      'posClear': 'إخلاء',
      'posHistory': 'السجل',
      'posNoActiveOrders': 'لا توجد طلبات نشطة',
      'posViewOrders': 'عرض الطلبات',
      // ── POS · in-store ordering (menu / table order / order) ──────────────
      'posMenuLinkInvalidTitle': 'رابط القائمة غير مكتمل',
      'posMenuLinkInvalidBody':
          'الرابط ينقصه المتجر أو الطاولة. امسح رمز الطاولة مرة أخرى.',
      'posMenuGoHome': 'العودة إلى الرئيسية',
      'posMenuCategoryAll': 'الكل',
      'posMenuNoCategories': 'لا توجد أقسام بعد',
      'posMenuCategoriesUnavailable': 'الأقسام غير متاحة',
      'posMenuEmptyTitle': 'لا توجد أصناف في هذه القائمة بعد',
      'posMenuEmptyBody': 'تظهر الأصناف هنا بمجرد أن يضيفها المتجر.',
      'posMenuLoadFailed': 'تعذّر تحميل القائمة',
      'posMenuThisRoundTitle': 'هذه الجولة',
      'posMenuThisRoundBody':
          'ما أضفته في هذه الشاشة. طلب الطاولة كاملاً في الشاشة التالية.',
      'posMenuThisRoundEmpty': 'اضغط على صنف للبدء.',
      'posMenuReviewOrder': 'مراجعة الطلب',
      'posOpenOrder': 'فتح الطلب',
      'posRoundTotal': 'إجمالي الجولة',
      'posItemSignInRequired': 'سجّل الدخول لإضافة أصناف إلى هذه الطاولة.',
      'posItemAddFailed': 'تعذّر إضافة هذا الصنف. حاول مرة أخرى.',
      'posCartTitle': 'طلب الطاولة',
      'posCartSignInTitle': 'سجّل الدخول لإرسال هذا الطلب',
      'posCartSignInBody': 'يجب ربط الطلب بحساب قبل إرساله إلى المطبخ.',
      'posCartEmptyTitle': 'لا يوجد شيء على هذه الطاولة بعد',
      'posCartEmptyBody': 'أضف أصنافاً من القائمة لبدء طلب هذه الطاولة.',
      'posCartBrowseMenu': 'تصفّح القائمة',
      'posCartLoadFailed': 'تعذّر تحميل أصناف هذه الطاولة',
      'posCartDineInAt': 'تناول الطعام في',
      'posCartUpdateFailed': 'تعذّر تحديث الكمية. حاول مرة أخرى.',
      'posCartRemoveFailed': 'تعذّر إزالة هذا الصنف. حاول مرة أخرى.',
      'posCartOrderTotal': 'إجمالي الطلب',
      'posCartTotalNote':
          'الأصناف فقط. لا يسجّل هذا النظام ضريبة أو خدمة أو توصيلاً.',
      'posCartSendToKitchen': 'إرسال إلى المطبخ',
      'posCartSendFailed': 'تعذّر إرسال الطلب. حاول مرة أخرى.',
      'posCartSendFailedSync':
          'تعذّر إتمام مزامنة هذا الطلب. يُرجى المحاولة مرة أخرى.',
      'posCartDetailsTitle': 'قبل الإرسال',
      'posCartCustomerName': 'اسم العميل',
      'posCartCustomerNameHint': 'اختياري',
      'posCartNotesHint': 'الحساسية، بدون سكر، أو أي ملاحظة للمطبخ',
      'posCartSend': 'إرسال',
      'posEatIn': 'تناول في المكان',
      'posOrderNoIdBody':
          'لا يحتوي هذا الرابط على طلب. افتح الطاولة من القائمة بدلاً من ذلك.',
      'posOrderGoneBody': 'ربما تم إتمامه أو إلغاؤه.',
      'posOrderDetailsHeading': 'تفاصيل الطلب',
      'posOrderItemsHeading': 'الأصناف',
      'posOrderNoLines': 'لا توجد أصناف مسجّلة في هذا الطلب.',
      'posOrderCancelledBanner':
          'تم إلغاء هذا الطلب. تحدّث مع الكاشير إذا احتجت مساعدة.',
      'posOrderBranch': 'الفرع',
      'posOrderType': 'نوع الطلب',
      'posOrderWaiter': 'النادل',
      'posOrderOpenInMaps': 'افتح في خرائط جوجل',
      'posOrderMapsNoAddress': 'لا يوجد عنوان مسجّل لهذا المتجر.',
      'posOrderMapsFailed': 'تعذّر فتح خرائط جوجل.',
      'posOrderItemsColumn': 'الأصناف والكمية',
      'posOrderRecordedTotal': 'الإجمالي المسجّل للطلب',
      'posOrderTotalMismatch':
          'مجموع الأصناف أعلاه لا يساوي الإجمالي المسجّل. الإجمالي المسجّل هو الرقم المحفوظ في النظام.',
      'posOrderStageSent': 'أُرسل إلى الكاشير',
      'posOrderStageReceived': 'تم الاستلام',
      'posOrderStagePreparing': 'في المطبخ',
      'posOrderStageReady': 'جاهز',
      'posOrderStageCollected': 'تم التسليم',
      'posOrderOpenMenu': 'فتح القائمة',
      'posStatusPending': 'تم الإرسال',
      'posStatusReceived': 'تم الاستلام',
      'fixBStoreOrdersTitle': 'طلبات المتجر',
      'arFixBLoadingImage': 'جارٍ تحميل الصورة...',
      'arFixBFailedToLoadImage': 'تعذّر تحميل الصورة',
      'arFixBProfileGuidance':
          'ساعد المتاجر المحلية في الوصول إليك! حدّث ملفك الشخصي لإتمام الطلب أسرع والحصول على عروض تناسبك.',
      'arFixBNotProvided': 'غير متوفر',
      'arFixBInvalidLocationData': 'بيانات الموقع غير صالحة',
      'arFixBLocationCoordinatesInvalid': 'إحداثيات الموقع غير صالحة',
      'arFixBLocationNavigateFailed': 'تعذّر فتح الموقع',
      'arFixBNoFavoriteCustomers': 'لم يحفظ أي عميل هذا المتجر بعد.',
      'arFixBFavoriteCustomersLoadFailed':
          'تعذّر تحميل العملاء الذين حفظوا المتجر الآن.',
      'arFixBRemoveFavorite': 'إزالة من المفضلة',
      'arFixBAddFavorite': 'إضافة إلى المفضلة',
      'arFixCSavedBy': 'محفوظ لدى {count}',
      'arFixCStoreFavoritesTitle': 'عملاء حفظوا {store}',
      'arFixCCustomersSavedOne': 'عميل واحد حفظ هذا المتجر',
      'arFixCCustomersSavedOther': 'عدد العملاء الذين حفظوا هذا المتجر: {count}',
      'arFixBCompressingVideo': 'جارٍ ضغط الفيديو...',
      'arFixBDatabaseNotSetup':
          'قاعدة البيانات غير مُعدّة! شغّل "supabase/migrations/20260314_init_schema.sql" في محرر SQL في Supabase لتفعيل تخزين البيانات.',
      // 2026-09-14 fix pass — MediaUploader (platform).
      'mediaUploaderFileTooLarge':
          'هذا الملف أكبر من {mb} ميجابايت. اختر ملفًا أصغر.',
      'mediaUploaderProcessingVideo': 'جارٍ تجهيز الفيديو...',
      'mediaUploaderProcessingImage': 'جارٍ تجهيز الصورة...',
      'mediaUploaderFileFailed': 'تعذر فتح هذا الملف. جرّب ملفًا آخر.',
      'mediaUploaderVideoFailed': 'تعذر تجهيز هذا الفيديو. جرّب ملفًا آخر.',
      'mediaUploaderImageFailed': 'تعذر تجهيز هذه الصورة. جرّب صورة أخرى.',
      'mediaUploaderVideoSelected': 'تمت إضافة الفيديو.',
      'mediaUploaderImageSelected': 'تمت إضافة الصورة.',
      'mediaUploaderCropCancelled': 'أُلغي القص. لم تُضف أي صورة.',
      'mediaUploaderCropTitle': 'قص الصورة',
      // 2026-09-14 fix pass — the Ranked board's error state (discovery).
      'rankedBoardUnavailableBody':
          'تعذّر تحميل الترتيب. تحقّق من اتصالك وحاول مرة أخرى.',
      // 2026-09-14 fix pass — favourites and the profile save (accounts).
      'favoriteAdded': 'تمت الإضافة إلى المفضلة',
      'favoriteAddedNamed': 'تمت إضافة {name} إلى المفضلة',
      'favoriteRemoved': 'تمت الإزالة من المفضلة',
      'favoriteRemovedNamed': 'تمت إزالة {name} من المفضلة',
      'favoriteUpdateFailed': 'تعذّر تحديث المفضلة الآن.',
      'favoriteSignInToManage': 'سجّل الدخول لإدارة المفضلة.',
      'profilePhotoUploadFailed':
          'تعذّر رفع صورتك، لذلك لم يُحفظ شيء. حاول مرة أخرى.',
      // 2026-09-14 fix pass — cart and checkout blocks and failures (commerce).
      'cartBlockedStoreClosed': 'هذا المتجر لا يستقبل طلبات الآن.',
      'cartBlockedMixedStores':
          'سلتك فيها منتجات من أكثر من متجر. اطلب من متجر واحد في كل مرة.',
      'cartBlockedProductUnavailable': 'هذا المنتج لم يعد متاحًا.',
      'cartBlockedOnlyLeftOne': 'بقيت قطعة واحدة فقط في المخزون.',
      'cartBlockedOnlyLeftTwo': 'بقيت قطعتان فقط في المخزون.',
      'cartBlockedOnlyLeftFew': 'بقيت {count} قطع فقط في المخزون.',
      'cartBlockedOnlyLeftMany': 'بقيت {count} قطعة فقط في المخزون.',
      'cartBlockedOnlyLeftOther': 'بقيت {count} قطعة فقط في المخزون.',
      'checkoutQueuedForRetry':
          'لا يوجد اتصال. طلبك محفوظ على هذا الجهاز وسيُرسل عند عودة الاتصال، فلا تُكرر الطلب.',
      'checkoutFailedOutOfStock':
          'أحد المنتجات في طلبك لم يعد متوفرًا بالكمية المطلوبة. راجع سلتك وحاول مرة أخرى.',
      'checkoutFailedPriceChanged':
          'تغيّر سعر قبل إتمام طلبك. راجع الإجمالي الجديد وأكّد الطلب مرة أخرى.',
      // 2026-09-14 fix pass — the notification test page (messaging).
      'notificationTestNoActiveStore':
          'لا يوجد متجر نشط لهذا الحساب، لذلك لا يوجد متجر يُرسل إليه إشعار الطلب الجديد.',
      'notificationTestNotSent':
          'لم يُرسَل شيء: ليس لهذا المتجر حساب مالك صالح.',
      'notificationTestSendFailed': 'تعذّر إرسال الإشعار. التفاصيل في السجل.',
      'notificationTestSavedToInbox':
          '4. يُحفظ كل إشعار في صندوق إشعاراتك، فيبقى بعد إعادة التشغيل',
    }
  };

  // Map-based translations
  String _translate(String key) {
    final langMap = _localizedValues[deviceLanguage] ?? _localizedValues['en'];
    return langMap?[key] ?? '';
  }

  String get fixBStoreOrdersTitle => _translate('fixBStoreOrdersTitle');
  String get arFixBLoadingImage => _translate('arFixBLoadingImage');
  String get arFixBFailedToLoadImage => _translate('arFixBFailedToLoadImage');
  String get arFixBProfileGuidance => _translate('arFixBProfileGuidance');
  String get arFixBNotProvided => _translate('arFixBNotProvided');
  String get arFixBInvalidLocationData =>
      _translate('arFixBInvalidLocationData');
  String get arFixBLocationCoordinatesInvalid =>
      _translate('arFixBLocationCoordinatesInvalid');
  String get arFixBLocationNavigateFailed =>
      _translate('arFixBLocationNavigateFailed');
  String get arFixBNoFavoriteCustomers =>
      _translate('arFixBNoFavoriteCustomers');
  String get arFixBFavoriteCustomersLoadFailed =>
      _translate('arFixBFavoriteCustomersLoadFailed');
  String get arFixBRemoveFavorite => _translate('arFixBRemoveFavorite');
  String get arFixBAddFavorite => _translate('arFixBAddFavorite');
  String arFixCSavedBy(int count) =>
      _translate('arFixCSavedBy').replaceAll('{count}', '$count');
  String arFixCStoreFavoritesTitle(String store) =>
      _translate('arFixCStoreFavoritesTitle').replaceAll('{store}', store);
  // The Arabic "Other" form puts the number after a label, which reads
  // correctly for every count without separate plural forms.
  String arFixCCustomersSaved(int count) => count == 1
      ? _translate('arFixCCustomersSavedOne')
      : _translate('arFixCCustomersSavedOther')
          .replaceAll('{count}', '$count');
  String get arFixBCompressingVideo => _translate('arFixBCompressingVideo');
  String get arFixBDatabaseNotSetup => _translate('arFixBDatabaseNotSetup');
  String get validatingForm => _translate('validatingForm');
  String get pleaseSelectPhoto => _translate('pleaseSelectPhoto');
  String get uploadingIdentity => _translate('uploadingIdentity');
  String get pinpointingLocation => _translate('pinpointingLocation');
  String get launchingStore => _translate('launchingStore');
  String get identityUploadFailed => _translate('identityUploadFailed');
  String get invalidBusinessName => _translate('invalidBusinessName');
  String get invalidPhoneFormat => _translate('invalidPhoneFormat');
  String get pleaseProvideFullAddress => _translate('pleaseProvideFullAddress');
  String get cityNameTooShort => _translate('cityNameTooShort');
  String get workingHoursFormatIncorrect =>
      _translate('workingHoursFormatIncorrect');
  String get invalidEmailWebsite => _translate('invalidEmailWebsite');
  String get correctHighlightedErrors => _translate('correctHighlightedErrors');
  String get successStoreLaunched => _translate('successStoreLaunched');

  // The business-setup step of onboarding. See the block comments in the 'en'
  // and 'ar' maps.
  String get storeSetupTitle => _translate('storeSetupTitle');
  String get storeSetupSubtitle => _translate('storeSetupSubtitle');
  String get storeSetupSubmit => _translate('storeSetupSubmit');
  String get storeSetupFootnote => _translate('storeSetupFootnote');
  String get storeSetupSectionStore => _translate('storeSetupSectionStore');
  String get storeSetupSectionStoreNote =>
      _translate('storeSetupSectionStoreNote');
  String get storeSetupSectionPlace => _translate('storeSetupSectionPlace');
  String get storeSetupSectionPlaceNote =>
      _translate('storeSetupSectionPlaceNote');
  String get storeSetupSectionReach => _translate('storeSetupSectionReach');
  String get storeSetupSectionReachNote =>
      _translate('storeSetupSectionReachNote');
  String get storeSetupNameLabel => _translate('storeSetupNameLabel');
  String get storeSetupPhoneHint => _translate('storeSetupPhoneHint');
  String get storeSetupEmailHint => _translate('storeSetupEmailHint');
  String get storeSetupOptional => _translate('storeSetupOptional');
  String get storeSetupRequired => _translate('storeSetupRequired');
  String get storeSetupCategoryLabel => _translate('storeSetupCategoryLabel');
  String get storeSetupCategoryPick => _translate('storeSetupCategoryPick');
  String get storeSetupCategoryNote => _translate('storeSetupCategoryNote');
  String get storeSetupCategoryDelivered =>
      _translate('storeSetupCategoryDelivered');
  String get storeSetupCategoryInStore =>
      _translate('storeSetupCategoryInStore');
  String get storeSetupCategoryMissing =>
      _translate('storeSetupCategoryMissing');
  String get storeSetupPinMissing => _translate('storeSetupPinMissing');
  String get storeSetupPinReady => _translate('storeSetupPinReady');
  String get storeSetupPinDenied => _translate('storeSetupPinDenied');
  String get storeSetupPinBlocked => _translate('storeSetupPinBlocked');
  String get storeSetupPinServicesOff =>
      _translate('storeSetupPinServicesOff');
  String get storeSetupPinUpdate => _translate('storeSetupPinUpdate');
  String get storeSetupPinRetryPermission =>
      _translate('storeSetupPinRetryPermission');
  String get storeSetupPinEnable => _translate('storeSetupPinEnable');
  String get storeSetupPinOpenSettings =>
      _translate('storeSetupPinOpenSettings');
  String get storeSetupPinSettingsFailed =>
      _translate('storeSetupPinSettingsFailed');
  String get storeSetupPhotoNote => _translate('storeSetupPhotoNote');
  String get storeSetupPhotoAdd => _translate('storeSetupPhotoAdd');
  String get storeSetupPhotoChange => _translate('storeSetupPhotoChange');
  String get storeSetupPhotoSelected => _translate('storeSetupPhotoSelected');
  String get storeSetupPhotoRemove => _translate('storeSetupPhotoRemove');
  String get storeSetupPhotoOnFile => _translate('storeSetupPhotoOnFile');
  String get storeSetupPreparing => _translate('storeSetupPreparing');
  String get storeSetupSavingUpdates => _translate('storeSetupSavingUpdates');
  String get storeSetupAuthLost => _translate('storeSetupAuthLost');
  String get storeSetupConfirmFailed => _translate('storeSetupConfirmFailed');
  String get storeSetupSwitchFailed => _translate('storeSetupSwitchFailed');
  String get storeSetupUserMissing => _translate('storeSetupUserMissing');

  String get digitalIdentity => _translate('digitalIdentity');
  String get setupStorefrontMinutes => _translate('setupStorefrontMinutes');
  String get synchronizingUpdates => _translate('synchronizingUpdates');
  String get businessIdentity => _translate('businessIdentity');
  String get businessNameExample => _translate('businessNameExample');
  String get storeContact => _translate('storeContact');
  String get emailWebAddress => _translate('emailWebAddress');
  String get physicalLocation => _translate('physicalLocation');
  String get addressHint => _translate('addressHint');
  String get cityServiceArea => _translate('cityServiceArea');
  String get operatingHours => _translate('operatingHours');
  String get storefrontBanner => _translate('storefrontBanner');
  String get establishStore => _translate('establishStore');
  String get saveUpdates => _translate('saveUpdates');
  String get notBusinessOwner => _translate('notBusinessOwner');
  String get switchToShopper => _translate('switchToShopper');
  String get switchToShopperDesc => _translate('switchToShopperDesc');
  String get stay => _translate('stay');
  String get switch_text => _translate('switch_text');

  // Common Getters
  String get welcome => _translate('welcome');
  String get welcomeTitle => _translate('welcomeTitle');
  String get welcomeSignUp => _translate('welcomeSignUp');
  String get welcomeToAgroa => _translate('welcomeToAgroa');
  String get welcomeSubtitle1 => _translate('welcomeSubtitle1');
  String get welcomeSubtitle2 => _translate('welcomeSubtitle2');
  String get signInIntroBody => _translate('signInIntroBody');
  String get signInFeatureDiscover => _translate('signInFeatureDiscover');
  String get signInFeatureSave => _translate('signInFeatureSave');
  String get signInFeatureCheckout => _translate('signInFeatureCheckout');
  String get signInFooter => _translate('signInFooter');
  String get signInWhyBody => _translate('signInWhyBody');
  String get signInCanOrder => _translate('signInCanOrder');
  String get signInCanReview => _translate('signInCanReview');
  String get signInCanFollow => _translate('signInCanFollow');
  String get signInGoogleOnlyNote => _translate('signInGoogleOnlyNote');
  String get openingGoogleSignIn => _translate('openingGoogleSignIn');
  String get googleSignInOpenFailed => _translate('googleSignInOpenFailed');
  String get errorPrefix => _translate('errorPrefix');
  String get welcomeCustomer => _translate('welcomeCustomer');
  String get welcomeStoreOwner => _translate('welcomeStoreOwner');
  String get customerDesc => _translate('customerDesc');
  String get storeOwnerDesc => _translate('storeOwnerDesc');
  String get choose => _translate('choose');
  String get loginAsCustomer => _translate('loginAsCustomer');
  String get loginAsStore => _translate('loginAsStore');
  String get joinCommunityAndExplore => _translate('joinCommunityAndExplore');
  String get continueWithGoogle => _translate('continueWithGoogle');
  String get defineYourJourney => _translate('defineYourJourney');
  String get selectRoleDescription => _translate('selectRoleDescription');
  String get becomeAShopper => _translate('becomeAShopper');
  String get igniteYourBusiness => _translate('igniteYourBusiness');
  String get shopperDescription => _translate('shopperDescription');
  String get businessDescription => _translate('businessDescription');
  String get personalFeed => _translate('personalFeed');
  String get directChat => _translate('directChat');
  String get nearMeDeals => _translate('nearMeDeals');
  String get secureCheckout => _translate('secureCheckout');
  String get zeroCommission => _translate('zeroCommission');
  String get businessAnalytics => _translate('businessAnalytics');
  String get inventoryManagement => _translate('inventoryManagement');
  String get instantStoreUrl => _translate('instantStoreUrl');
  String get continueToProfileSetup => _translate('continueToProfileSetup');
  String get step1of2 => _translate('step1of2');
  String get step2of2 => _translate('step2of2');
  String get step3of3 => _translate('step3of3');
  String get addPhoto => _translate('addPhoto');
  String get completeProfile => _translate('completeProfile');
  String get skipForNow => _translate('skipForNow');
  String get saveAndContinue => _translate('saveAndContinue');
  String get profileSavedSuccessfully => _translate('profileSavedSuccessfully');
  String get errorSavingProfile => _translate('errorSavingProfile');
  String get egp => _translate('egp');
  String get searchHint => _translate('searchHint');
  String get searchForProductsBrandsCategories =>
      _translate('searchForProductsBrandsCategories');
  String get searchStoresHint => _translate('searchStoresHint');
  String get categories => _translate('categories');
  String get fashion => _translate('fashion');
  String get techStores => _translate('techStores');
  String get pets => _translate('pets');
  String get cinema => _translate('cinema');
  String get hotAndNew => _translate('hotAndNew');
  String get healthMedical => _translate('healthMedical');
  String get homeRepair => _translate('homeRepair');
  String get hotelTravel => _translate('hotelTravel');
  String get localFlavor => _translate('localFlavor');
  String get restaurant => _translate('restaurant');
  String get eventPlanning => _translate('eventPlanning');

  /// The stored category token → the key of its display label.
  ///
  /// Keys are the exact strings stored on `stores.categories` and offered by
  /// the store-owner dropdown (lib/core/constants/store_categories.dart), plus
  /// the pseudo-category 'All' that the discover rail uses. They are the
  /// values every query filters on, so nothing here may be "corrected". The
  /// old stored spelling 'Hoteles & Travel' is kept as an alias.
  static const Map<String, String> _categoryLabelKeys = <String, String>{
    'All': 'categoryNameAll',
    'shopping': 'categoryNameShopping',
    'Fashion': 'categoryNameFashion',
    'Tech Stores': 'categoryNameTechStores',
    'Coffee Shops': 'categoryNameCoffeeShops',
    'Local & Flavor': 'categoryNameLocalFlavor',
    'Cinema': 'categoryNameCinema',
    'Art & Entertainment': 'categoryNameArtEntertainment',
    'Event Planning & Services': 'categoryNameEventPlanning',
    'Beauty & Spa': 'categoryNameBeautySpa',
    'Health & Medical': 'categoryNameHealthMedical',
    'Active Life': 'categoryNameActiveLife',
    'Home Services': 'categoryNameHomeServices',
    'Hotels & Travel': 'categoryNameHotelsTravel',
    'Hoteles & Travel': 'categoryNameHotelsTravel',
    'Pets': 'categoryNamePets',
    'General': 'categoryNameGeneral',
    'Electronic': 'categoryNameElectronic',
    'Grocery': 'categoryNameGrocery',
    'Restaurants': 'categoryNameRestaurants',
  };

  /// The display name for a store or product category.
  ///
  /// Categories render as raw English everywhere today — a Near me chip reads
  /// "Coffee Shops" in an otherwise Arabic interface — because the category is
  /// a stored token that was being printed straight to the screen. This
  /// translates the *label* and leaves the token alone; callers keep passing
  /// and comparing the stored English value.
  ///
  /// An unknown category (an older token, or one a migration adds later) is
  /// returned verbatim rather than blanked. That is the house rule: show what
  /// the data actually says instead of an empty chip. The same guard catches a
  /// label whose Arabic entry ever goes missing.
  ///
  /// Aliasing ('Beauty & Spas' → 'Beauty & Spa', 'Restaurants' → 'Local &
  /// Flavor', …) is *not* done here. It lives in `_normalizeCategoryKey` in
  /// lib/ui/pages/explore/category_theme.dart, alongside the colour and icon
  /// lookup that uses it; call `localizedCategoryTitle` there to get both.
  String categoryLabel(String category) {
    final trimmed = category.trim();
    // Case-insensitive second pass. `stores.categories` holds the token
    // exactly as the dropdown wrote it, but the product filter sheet runs its
    // values through `TextNormalizer.toTitleCase` first, which turns the
    // stored 'shopping' into 'Shopping'. Both must find the same label.
    final key = _categoryLabelKeys[trimmed] ??
        _categoryLabelKeysLower[trimmed.toLowerCase()];
    if (key == null) return category;
    final label = _translate(key);
    return label.isEmpty ? category : label;
  }

  static final Map<String, String> _categoryLabelKeysLower = _categoryLabelKeys
      .map((token, key) => MapEntry(token.toLowerCase(), key));

  String get featured => _translate('featured');
  String get featuredProduct => _translate('featuredProduct');
  String get amazingDealOnTopBrands => _translate('amazingDealOnTopBrands');
  String get loginRequired => _translate('loginRequired');
  String get loginMessage => _translate('loginMessage');
  String get cancel => _translate('cancel');
  String get loginSignUp => _translate('loginSignUp');
  String get settings => _translate('settings');
  String get theme => _translate('theme');
  String get system => _translate('system');
  String get light => _translate('light');
  String get dark => _translate('dark');
  String get language => _translate('language');
  String get resetLanguageToDevice => _translate('resetLanguageToDevice');
  String get reset => _translate('reset');
  String get notifications => _translate('notifications');
  String get noNotifications => _translate('noNotifications');
  String get noNotificationsMessage => _translate('noNotificationsMessage');
  String get markAllAsRead => _translate('markAllAsRead');
  String get markAllRead => _translate('markAllRead');
  String get filters => _translate('filters');
  String get notificationSettings => _translate('notificationSettings');
  String get notificationTypes => _translate('notificationTypes');
  String get notificationPreferences => _translate('notificationPreferences');
  String get newOrders => _translate('newOrders');
  String get newOrdersSubtitle => _translate('newOrdersSubtitle');
  String get newMessages => _translate('newMessages');
  String get newMessagesSubtitle => _translate('newMessagesSubtitle');
  String get orderStatusUpdates => _translate('orderStatusUpdates');
  String get orderStatusUpdatesSubtitle =>
      _translate('orderStatusUpdatesSubtitle');
  String get dailySummary => _translate('dailySummary');
  String get dailySummarySubtitle => _translate('dailySummarySubtitle');
  String get dailySummaryTitle => _translate('dailySummaryTitle');
  String get dailySummaries => _translate('dailySummaries');
  String get sound => _translate('sound');
  String get soundSubtitle => _translate('soundSubtitle');
  String get vibration => _translate('vibration');
  String get vibrationSubtitle => _translate('vibrationSubtitle');
  String get readNotifications => _translate('readNotifications');
  String get filterNotifications => _translate('filterNotifications');
  String get date => _translate('date');
  String get totalOrders => _translate('totalOrders');
  String get totalMessages => _translate('totalMessages');
  String get allNotificationsMarkedAsRead =>
      _translate('allNotificationsMarkedAsRead');
  String get commentsComingSoon => _translate('commentsComingSoon');
  String get shareComingSoon => _translate('shareComingSoon');
  String get liked => _translate('liked');
  String get moreOptionsComingSoon => _translate('moreOptionsComingSoon');
  String get pleaseEnterYourName => _translate('pleaseEnterYourName');
  String get pleaseEnterYourPhoneNumber =>
      _translate('pleaseEnterYourPhoneNumber');
  String get pleaseEnterYourDeliveryAddress =>
      _translate('pleaseEnterYourDeliveryAddress');
  String get userNotAuthenticated => _translate('userNotAuthenticated');
  String get orderPlacedSuccessfully => _translate('orderPlacedSuccessfully');
  String get orderPlacedSuccessfullyWithNumber =>
      _translate('orderPlacedSuccessfullyWithNumber');
  String get item => _translate('item');
  String get items => _translate('items');
  String get totalAmountEGP => _translate('totalAmountEGP');
  String get noCheckoutDataFound => _translate('noCheckoutDataFound');
  String get youHaveAlreadyPlacedOrderForProduct =>
      _translate('youHaveAlreadyPlacedOrderForProduct');
  String get failedToPlaceOrder => _translate('failedToPlaceOrder');
  String get errorPlacingOrder => _translate('errorPlacingOrder');
  String get gettingCurrentLocation => _translate('gettingCurrentLocation');
  String get locationFound => _translate('locationFound');
  String get failedToGetLocation => _translate('failedToGetLocation');
  String get deliveryInformation => _translate('deliveryInformation');
  String get distanceLabel => _translate('distanceLabel');
  String get deliveryFeeLabel => _translate('deliveryFeeLabel');
  String get enterYourName => _translate('enterYourName');
  String get nameIsRequired => _translate('nameIsRequired');
  String get name => _translate('name');
  String get phoneNumber => _translate('phoneNumber');
  String get enterYourPhoneNumber => _translate('enterYourPhoneNumber');
  String get checkOutTitle => _translate('checkOutTitle');
  String get products => _translate('products');
  String get confirm => _translate('confirm');
  String get confirmOrder => _translate('confirmOrder');
  String get itemsOrder => _translate('itemsOrder');
  String get singleItemOrder => _translate('singleItemOrder');
  String get enterYourDeliveryAddress => _translate('enterYourDeliveryAddress');
  String get enterYourCompleteAddress => _translate('enterYourCompleteAddress');
  String get clearAddress => _translate('clearAddress');
  String get useCurrentLocation => _translate('useCurrentLocation');
  String get pleaseEnterYourAddress => _translate('pleaseEnterYourAddress');
  String get totalAmount => _translate('totalAmount');
  String get pleaseCompleteFollowingSteps =>
      _translate('pleaseCompleteFollowingSteps');
  String get orderSummary => _translate('orderSummary');
  String get productPrice => _translate('productPrice');
  String get deliveryFee => _translate('deliveryFee');
  String get distance => _translate('distance');
  String get cardHolderName => _translate('cardHolderName');
  String get pleaseEnterCardHolderName =>
      _translate('pleaseEnterCardHolderName');
  String get cardNumber => _translate('cardNumber');
  String get pleaseEnterCardNumber => _translate('pleaseEnterCardNumber');
  String get validUntil => _translate('validUntil');
  String get pleaseEnterExpiryDate => _translate('pleaseEnterExpiryDate');
  String get cvc => _translate('cvc');
  String get pleaseEnterCvc => _translate('pleaseEnterCvc');
  String get saveCardDataForFuturePayments =>
      _translate('saveCardDataForFuturePayments');
  String get personalInformation => _translate('personalInformation');
  String get fullName => _translate('fullName');
  String get deliveryAddress => _translate('deliveryAddress');
  String get viewOnMap => _translate('viewOnMap');
  String get confirmedAddress => _translate('confirmedAddress');
  String get estimatedDistance => _translate('estimatedDistance');
  String get proceedToConfirm => _translate('proceedToConfirm');
  String get noProductsFound => _translate('noProductsFound');
  String get productPriceLabel => _translate('productPriceLabel');
  String get errorLoadingProductPrice => _translate('errorLoadingProductPrice');
  String get notificationTest => _translate('notificationTest');
  String get localNotificationSystemTest =>
      _translate('localNotificationSystemTest');
  String get loggedInAs => _translate('loggedInAs');
  String get testNewOrderNotification => _translate('testNewOrderNotification');
  String get testNewMessageNotification =>
      _translate('testNewMessageNotification');
  String get testOrderStatusUpdate => _translate('testOrderStatusUpdate');
  String get instructions => _translate('instructions');
  String get tapAnyTestButton => _translate('tapAnyTestButton');
  String get checkDeviceForNotification =>
      _translate('checkDeviceForNotification');
  String get tapNotificationToTestNavigation =>
      _translate('tapNotificationToTestNavigation');
  String get notificationsSavedToFirestore =>
      _translate('notificationsSavedToFirestore');
  String get pleaseLogInToTestNotifications =>
      _translate('pleaseLogInToTestNotifications');
  String get newOrderNotificationSent => _translate('newOrderNotificationSent');
  String get newMessageNotificationSent =>
      _translate('newMessageNotificationSent');
  String get orderStatusUpdateNotificationSent =>
      _translate('orderStatusUpdateNotificationSent');
  String get addToCart => _translate('addToCart');
  String get noStoresFound => _translate('noStoresFound');
  String get about => _translate('about');
  String get share => _translate('share');
  String get noAboutInfoAvailable => _translate('noAboutInfoAvailable');
  String get review => _translate('review');
  String get location => _translate('location');
  String get order => _translate('order');
  String get from => _translate('from');
  String get deliveryTo => _translate('deliveryTo');
  String get trackOrder => _translate('trackOrder');
  String get details => _translate('details');
  String get shoppingFeed => _translate('shoppingFeed');
  String get shoppingFeedGuidance => _translate('shoppingFeedGuidance');
  String get exploreAction => _translate('exploreAction');
  String get searchAction => _translate('searchAction');

  // ── Feed, spec screen 2a ──────────────────────────────────────────────────
  String get feedTabForYou => _translate('feedTabForYou');
  String get feedTabFollowing => _translate('feedTabFollowing');
  String get feedTabTopRanked => _translate('feedTabTopRanked');
  String get followStore => _translate('followStore');
  String get followingStore => _translate('followingStore');
  String get unfollowStore => _translate('unfollowStore');
  String get shopThisPost => _translate('shopThisPost');
  String get followingFeedEmpty => _translate('followingFeedEmpty');
  String get followingFeedSignedOut => _translate('followingFeedSignedOut');

  // Screen 4d, the desktop feed's rails.
  String get storesYouFollow => _translate('storesYouFollow');
  String get newStoresWorthALook => _translate('newStoresWorthALook');

  /// [formattedCount] is already a Western-digit string: review counts do not
  /// take the locale's digits, the same rule the rank plates follow.
  String newStoreReviewsSoFar(String formattedCount) =>
      _translate('newStoreReviewsSoFar')
          .replaceAll('{count}', formattedCount);
  String get openTheBoard => _translate('openTheBoard');

  String get captionMore => _translate('captionMore');
  String get captionLess => _translate('captionLess');

  // Both keys existed in the en and ar maps with no getter, so nothing could
  // reach them.
  String get youAreOffline => _translate('youAreOffline');
  String get offlineConnectMessage => _translate('offlineConnectMessage');
  String get retryConnection => _translate('retryConnection');
  String get backToFeed => _translate('backToFeed');
  String get loadingOptimizedVideo => _translate('loadingOptimizedVideo');
  String get videoFailedToPlay => _translate('videoFailedToPlay');
  String get originalAudio => _translate('originalAudio');
  String get follow => _translate('follow');
  String get more => _translate('more');
  String get selectARatingToContinue => _translate('selectARatingToContinue');
  String get ratingPoor => _translate('ratingPoor');
  String get ratingFair => _translate('ratingFair');
  String get ratingGood => _translate('ratingGood');
  String get ratingVeryGood => _translate('ratingVeryGood');
  String get ratingExcellent => _translate('ratingExcellent');
  String get editYourReview => _translate('editYourReview');
  String get editingExistingReview => _translate('editingExistingReview');
  String get reviewUpdated => _translate('reviewUpdated');
  String get youCannotReviewYourOwnStore =>
      _translate('youCannotReviewYourOwnStore');
  String reviewStepOf(int current, int total) => _translate('reviewStepOf')
      .replaceAll('{current}', '$current')
      .replaceAll('{total}', '$total');
  String ratingStarsLabel(int count) =>
      _translate('ratingStarsLabel').replaceAll('{count}', '$count');
  String reviewTooLong(int max) =>
      _translate('reviewTooLong').replaceAll('{max}', '$max');
  String get reviewQuestionStep2 => _translate('reviewQuestionStep2');
  String get reviewTitleHint => _translate('reviewTitleHint');
  String get reviewChangeRating => _translate('reviewChangeRating');
  String get reviewToneNote => _translate('reviewToneNote');
  String get navRanked => _translate('navRanked');
  String get navFeed => _translate('navFeed');
  String get navNearMe => _translate('navNearMe');
  String get navYou => _translate('navYou');
  String get navBusiness => _translate('navBusiness');
  String get ownerStorefrontBadge => _translate('ownerStorefrontBadge');
  String get ownerEditStore => _translate('ownerEditStore');
  String get ownerAccount => _translate('ownerAccount');
  String get outOfStock => _translate('outOfStock');
  String get addedToCart => _translate('addedToCart');
  String get addToWishlist => _translate('addToWishlist');
  String get removeFromWishlist => _translate('removeFromWishlist');
  String onlyNLeft(int count) =>
      _translate('onlyNLeft').replaceAll('{count}', '$count');
  String percentOff(int percent) =>
      _translate('percentOff').replaceAll('{percent}', '$percent');
  String wasPrice(String price) =>
      _translate('wasPrice').replaceAll('{price}', price);
  String get likePost => _translate('likePost');
  String get unlikePost => _translate('unlikePost');
  String get sharePost => _translate('sharePost');
  String get checkOutThisPost => _translate('checkOutThisPost');
  String get monthlyMovers => _translate('monthlyMovers');
  String get monthlyMoversSubtitle => _translate('monthlyMoversSubtitle');
  String get monthlyMoversEmpty => _translate('monthlyMoversEmpty');
  String monthlyMoversClimbed(int count) =>
      _translate('monthlyMoversClimbed').replaceAll('{count}', '$count');
  String monthlyMoversFell(int count) =>
      _translate('monthlyMoversFell').replaceAll('{count}', '$count');
  String get orders => _translate('orders');
  String get myOrder => _translate('myOrder');
  String get myOrders => _translate('myOrders');
  String get cart => _translate('cart');
  String get myCart => _translate('myCart');
  String get cartEmpty => _translate('cartEmpty');
  String get favorite => _translate('favorite');
  String get chats => _translate('chats');
  String get chatList => _translate('chatList');
  String get typeMessage => _translate('typeMessage');
  String get noMessages => _translate('noMessages');
  String get dashboard => _translate('dashboard');
  String get editProfile => _translate('editProfile');
  String get addProduct => _translate('addProduct');
  String get addProducts => _translate('addProducts');
  String get manageTables => _translate('manageTables');
  String get editProduct => _translate('editProduct');
  String get saveProduct => _translate('saveProduct');
  String get deleteProduct => _translate('deleteProduct');
  String get post => _translate('post');
  String get addPost => _translate('addPost');
  String get editPost => _translate('editPost');
  String get savePost => _translate('savePost');
  String get deletePost => _translate('deletePost');
  String get preview => _translate('preview');
  String get retry => _translate('retry');
  String get refresh => _translate('refresh');
  String get dismiss => _translate('dismiss');
  String get error => _translate('error');
  String get errorLoading => _translate('errorLoading');
  String get errorOccurred => _translate('errorOccurred');
  String get somethingWentWrong => _translate('somethingWentWrong');
  String get close => _translate('close');
  String get ok => _translate('ok');
  String get privacyPolicy => _translate('privacyPolicy');
  String get signOut => _translate('signOut');
  String get signedOutSuccessfully => _translate('signedOutSuccessfully');
  String get done => _translate('done');
  String get reviews => _translate('reviews');
  String get writeReview => _translate('writeReview');
  String get noReviewsYet => _translate('noReviewsYet');
  String get storeOwnersCannotWriteReviews =>
      _translate('storeOwnersCannotWriteReviews');
  String get ratingLabel => _translate('ratingLabel');
  String get reviewTitleOptional => _translate('reviewTitleOptional');
  String get reviewTextLabel => _translate('reviewTextLabel');
  String get pleaseWriteAtLeastFiveCharacters =>
      _translate('pleaseWriteAtLeastFiveCharacters');
  String get submitReview => _translate('submitReview');
  String get pleaseSignInToSubmitReview =>
      _translate('pleaseSignInToSubmitReview');
  String get reviewSubmitted => _translate('reviewSubmitted');
  String get verifiedPurchase => _translate('verifiedPurchase');
  String get edit => _translate('edit');
  String get editReview => _translate('editReview');
  String get save => _translate('save');
  String get responseFromStoreOwner => _translate('responseFromStoreOwner');
  String get rateYourExperience => _translate('rateYourExperience');
  String get shareDetails => _translate('shareDetails');
  String get noText => _translate('noText');
  String get next => _translate('next');
  String get accountSettings => _translate('accountSettings');
  String get notSignedIn => _translate('notSignedIn');
  String get signInToAccessYourAccountSettingsAndManageYourOrders =>
      _translate('signInToAccessYourAccountSettingsAndManageYourOrders');
  String get userAccount => _translate('userAccount');
  String get user => _translate('user');
  String get noEmail => _translate('noEmail');
  String get accountType => _translate('accountType');
  String get manageYourStoreAndReachCustomers =>
      _translate('manageYourStoreAndReachCustomers');
  String get browseProductsAndPlaceOrders =>
      _translate('browseProductsAndPlaceOrders');
  String get switching => _translate('switching');
  String get switchRole => _translate('switchRole');
  String get roleSwitchedSuccessfully => _translate('roleSwitchedSuccessfully');
  String get failedToSwitchRole => _translate('failedToSwitchRole');
  String get security => _translate('security');
  String get dangerZone => _translate('dangerZone');
  String get notSet => _translate('notSet');
  String get areYouSureYouWantToSignOut =>
      _translate('areYouSureYouWantToSignOut');
  String get favoriteStore => _translate('favoriteStore');
  String get noReviewsFound => _translate('noReviewsFound');
  String get best => _translate('best');
  String get helpful => _translate('helpful');
  String get loveReaction => _translate('loveReaction');
  String get funnyReaction => _translate('funnyReaction');
  String get newest => _translate('newest');
  String get lowest => _translate('lowest');
  String get thisFeatureIsOnlyAvailableForStoreOwners =>
      _translate('thisFeatureIsOnlyAvailableForStoreOwners');
  String get emailLabel => _translate('emailLabel');
  String get selectCategoryToViewMap => _translate('selectCategoryToViewMap');
  String get errorTitle => _translate('errorTitle');
  String get copyLink => _translate('copyLink');
  String get shareVia => _translate('shareVia');
  String get showQrCode => _translate('showQrCode');
  String get linkCopied => _translate('linkCopied');
  String get checkThisProduct => _translate('checkThisProduct');
  String get enableNotifications => _translate('enableNotifications');
  String get notificationPermissionPrompt =>
      _translate('notificationPermissionPrompt');
  String get notNow => _translate('notNow');
  String get enable => _translate('enable');
  String get notificationPermissions => _translate('notificationPermissions');
  String get notificationPermissionsRequired =>
      _translate('notificationPermissionsRequired');
  String get openSettings => _translate('openSettings');
  String get notificationsEnabled => _translate('notificationsEnabled');
  String get notificationsDisabled => _translate('notificationsDisabled');
  String get notificationPermissionNotDetermined =>
      _translate('notificationPermissionNotDetermined');
  String get provisionalNotificationsEnabled =>
      _translate('provisionalNotificationsEnabled');
  String get browseCuratedPicksNearby => _translate('browseCuratedPicksNearby');
  String get recommendationForYou => _translate('recommendationForYou');
  String get noRankingsAvailable => _translate('noRankingsAvailable');
  String get agoraRatings => _translate('agoraRatings');
  String get viewAll => _translate('viewAll');
  String get errorLoadingProfile => _translate('errorLoadingProfile');
  String get noStoresMatchYourSearch => _translate('noStoresMatchYourSearch');
  String get noStoresAvailable => _translate('noStoresAvailable');
  String get freshRecommendationsWillAppearHereAsNearbyStoresGoLive =>
      _translate('freshRecommendationsWillAppearHereAsNearbyStoresGoLive');
  String get storesUnavailable => _translate('storesUnavailable');
  String get couldNotLoadStoreRecommendationsRightNow =>
      _translate('couldNotLoadStoreRecommendationsRightNow');
  String get updatedSuccessfully => _translate('updatedSuccessfully');
  String get orderTrackingComingSoon => _translate('orderTrackingComingSoon');
  String get orderDetailsComingSoon => _translate('orderDetailsComingSoon');
  String get unableToLoadOrders => _translate('unableToLoadOrders');
  String get productNotAvailable => _translate('productNotAvailable');
  String get storeUnavailable => _translate('storeUnavailable');
  String get noDeliveryAddressAdded => _translate('noDeliveryAddressAdded');
  String get delivery => _translate('delivery');
  String get pickup => _translate('pickup');
  String get cash => _translate('cash');
  String get card => _translate('card');
  String get online => _translate('online');
  String get wallet => _translate('wallet');
  String get processing => _translate('processing');
  String get confirmed => _translate('confirmed');
  String get delivered => _translate('delivered');
  String get cancelled => _translate('cancelled');
  String get inStoreOrder => _translate('inStoreOrder');
  String get orderInformationIsMissing =>
      _translate('orderInformationIsMissing');
  String get couldNotLoadThisOrder => _translate('couldNotLoadThisOrder');
  String get thisOrderIsNoLongerAvailable =>
      _translate('thisOrderIsNoLongerAvailable');
  String get backToMenu => _translate('backToMenu');
  String get addMoreItems => _translate('addMoreItems');
  String get tableLabel => _translate('tableLabel');
  String get total => _translate('total');
  String get invalidTable => _translate('invalidTable');
  String get invalidLink => _translate('invalidLink');
  String get missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain =>
      _translate('missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain');
  String get tableLoading => _translate('tableLoading');
  String get tableNotFound => _translate('tableNotFound');
  String get thisTableMayHaveBeenRemovedOrTheLinkIsInvalid =>
      _translate('thisTableMayHaveBeenRemovedOrTheLinkIsInvalid');
  String get connectionError => _translate('connectionError');
  String get unableToLoadTableInformationPleaseCheckYourConnection =>
      _translate('unableToLoadTableInformationPleaseCheckYourConnection');
  String get loadingMenu => _translate('loadingMenu');
  String get goBack => _translate('goBack');
  String get scanThisTablesQrCodeToOrder =>
      _translate('scanThisTablesQrCodeToOrder');
  String get redirectingToMenu => _translate('redirectingToMenu');
  String get pleaseWaitAMoment => _translate('pleaseWaitAMoment');
  String get moreOptions => _translate('moreOptions');
  String get seats => _translate('seats');
  String get totalTables => _translate('totalTables');
  String get available => _translate('available');
  String get occupied => _translate('occupied');
  String get reserved => _translate('reserved');
  String get outOfOrder => _translate('outOfOrder');
  String get tableNumberLabel => _translate('tableNumberLabel');
  String get capacity => _translate('capacity');
  String get notes => _translate('notes');
  String get refineResults => _translate('refineResults');
  String get errorLoadingCategories => _translate('errorLoadingCategories');
  String get errorLoadingLocations => _translate('errorLoadingLocations');
  String get priceRange => _translate('priceRange');
  String get sortBy => _translate('sortBy');
  String get newestFirst => _translate('newestFirst');
  String get oldestFirst => _translate('oldestFirst');
  String get priceLowToHigh => _translate('priceLowToHigh');
  String get priceHighToLow => _translate('priceHighToLow');
  String get nameAToZ => _translate('nameAToZ');
  String get nameZToA => _translate('nameZToA');
  String get discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed =>
      _translate(
          'discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed');
  String get viewMap => _translate('viewMap');
  String get clearCartQuestion => _translate('clearCartQuestion');
  String get clearCart => _translate('clearCart');
  String get clearCartConfirmationMessage =>
      _translate('clearCartConfirmationMessage');
  String get cartClearedSuccessfully => _translate('cartClearedSuccessfully');
  String get logInOrSignUpToContinueToCheckout =>
      _translate('logInOrSignUpToContinueToCheckout');
  String get productMissingIdCannotBeAdded =>
      _translate('productMissingIdCannotBeAdded');
  String get productAlreadyInCartMessage =>
      _translate('productAlreadyInCartMessage');
  String get removeFromCart => _translate('removeFromCart');
  String get analyticsDashboard => _translate('analyticsDashboard');
  String get storeDashboardSetupGuidance =>
      _translate('storeDashboardSetupGuidance');
  String get pleaseLogInToViewAnalytics =>
      _translate('pleaseLogInToViewAnalytics');
  String get storeIdNotFoundPleaseLogInAgain =>
      _translate('storeIdNotFoundPleaseLogInAgain');
  String get completeSomeOrdersToSeeAnalytics =>
      _translate('completeSomeOrdersToSeeAnalytics');
  String get errorLoadingAnalytics => _translate('errorLoadingAnalytics');
  String get todaysPerformance => _translate('todaysPerformance');
  String get todayRevenue => _translate('todayRevenue');
  String get todayOrders => _translate('todayOrders');
  String get totalRevenueLabel => _translate('totalRevenueLabel');
  String get totalOrdersLabel => _translate('totalOrdersLabel');
  String get avgOrderValueLabel => _translate('avgOrderValueLabel');
  String get avgOrderTimeLabel => _translate('avgOrderTimeLabel');
  String get peakHourLabel => _translate('peakHourLabel');
  String get revenueOverview => _translate('revenueOverview');
  String get mostOrderedItems => _translate('mostOrderedItems');
  String get ordersOverTime => _translate('ordersOverTime');
  String get notAvailableShort => _translate('notAvailableShort');

  // Analytics — the café/POS dashboard, `systems/analytics_dashboard.dart`.
  // Every count and amount arrives pre-formatted as a String: figures on that
  // screen stay Western digits in both languages (`orderPriceNumerals`), and a
  // raw `int` interpolated here would take the locale's digits instead.
  String get analyticsRevenueByDay => _translate('analyticsRevenueByDay');
  String get analyticsSinceFirstOrder => _translate('analyticsSinceFirstOrder');
  String get analyticsAllCancelledTitle =>
      _translate('analyticsAllCancelledTitle');
  String get analyticsAllCancelledBody =>
      _translate('analyticsAllCancelledBody');
  String get analyticsNoItemBreakdown => _translate('analyticsNoItemBreakdown');
  String get analyticsNoRevenueInWindow =>
      _translate('analyticsNoRevenueInWindow');
  String get analyticsUnnamedItem => _translate('analyticsUnnamedItem');

  String analyticsSincePeriod(String date) =>
      _translate('analyticsSincePeriod').replaceAll('{date}', date);

  String analyticsRecentOrdersOnly(String count) =>
      _translate('analyticsRecentOrdersOnly').replaceAll('{count}', count);

  String analyticsLastDays(String count) =>
      _translate('analyticsLastDays').replaceAll('{count}', count);

  String analyticsBusiestDay(String date, String amount) =>
      _translate('analyticsBusiestDay')
          .replaceAll('{date}', date)
          .replaceAll('{amount}', amount);

  String analyticsPeakHourBasis(String hour, String count) =>
      _translate('analyticsPeakHourBasis')
          .replaceAll('{hour}', hour)
          .replaceAll('{count}', count);

  String analyticsCancelledExcluded(String count) =>
      _translate('analyticsCancelledExcluded').replaceAll('{count}', count);

  String analyticsOrderMix(String inStore, String delivery) =>
      _translate('analyticsOrderMix')
          .replaceAll('{inStore}', inStore)
          .replaceAll('{delivery}', delivery);

  String analyticsSoldCount(String count) =>
      _translate('analyticsSoldCount').replaceAll('{count}', count);
  String get copyErrorDetails => _translate('copyErrorDetails');
  String get errorDetailsCopied => _translate('errorDetailsCopied');
  String get errorLoadingAuthentication =>
      _translate('errorLoadingAuthentication');
  String get pleaseSignInToAccessThisFeature =>
      _translate('pleaseSignInToAccessThisFeature');
  String get signInCouldNotBeCompleted =>
      _translate('signInCouldNotBeCompleted');
  String get pleaseWaitWhileWeConfirmYourGoogleSession =>
      _translate('pleaseWaitWhileWeConfirmYourGoogleSession');
  String get signedInButCouldNotLoadSavedAccountDataYet =>
      _translate('signedInButCouldNotLoadSavedAccountDataYet');
  String get couldNotFinishLoadingYourAccountAfterGoogleSignIn =>
      _translate('couldNotFinishLoadingYourAccountAfterGoogleSignIn');
  String get googleSignInDidNotFinishInTimePleaseTryAgain =>
      _translate('googleSignInDidNotFinishInTimePleaseTryAgain');
  String get signingYouIn => _translate('signingYouIn');
  String get finishingYourAccountSetup =>
      _translate('finishingYourAccountSetup');
  String get preparingYourAccount => _translate('preparingYourAccount');
  String get productName => _translate('productName');
  String get productDescription => _translate('productDescription');
  String get enterDescription => _translate('enterDescription');
  String get price => _translate('price');
  String get enterPrice => _translate('enterPrice');
  String get quantity => _translate('quantity');
  String get enterQuantity => _translate('enterQuantity');
  String get businessName => _translate('businessName');
  String get businessPhone => _translate('businessPhone');
  String get businessAddress => _translate('businessAddress');
  String get city => _translate('city');
  String get workingHours => _translate('workingHours');
  String get enterWeb => _translate('enterWeb');
  String get website => _translate('webAddress');
  String get selectProductCategory => _translate('selectProductCategory');
  String get list => _translate('list');
  String get map => _translate('map');
  String get storesLabel => _translate('storesLabel');
  String get locateMe => _translate('locateMe');
  String get noProductsAvailable => _translate('noProductsAvailable');
  String get noName => _translate('noName');
  String get noPrice => _translate('noPrice');
  String get noDescription => _translate('noDescription');
  String get noInfo => _translate('noInfo');
  String get active => _translate('active');
  String get pleaseEnterValidBusinessName =>
      _translate('pleaseEnterValidBusinessName');
  String get pleaseEnterValidPhoneNumber =>
      _translate('pleaseEnterValidPhoneNumber');
  String get pleaseEnterValidBusinessAddress =>
      _translate('pleaseEnterValidBusinessAddress');
  String get pleaseEnterValidCityName => _translate('pleaseEnterValidCityName');
  String get pleaseEnterValidWorkingHours =>
      _translate('pleaseEnterValidWorkingHours');
  String get pleaseUploadBusinessPhoto =>
      _translate('pleaseUploadBusinessPhoto');
  String get pleaseEnterValidWebsiteURL =>
      _translate('pleaseEnterValidWebsiteURL');
  String get pleaseFillAllRequiredFieldsCorrectly =>
      _translate('pleaseFillAllRequiredFieldsCorrectly');
  String get businessSavedSuccessfully =>
      _translate('businessSavedSuccessfully');
  String get enterbusinessdetails => _translate('enterbusinessdetails');
  String get enterPhone => _translate('enterPhone');
  String get enterAddress => _translate('enterAddress');
  String get enterCity => _translate('enterCity');
  String get enterHours => _translate('enterHours');
  String get authenticationRequired => _translate('authenticationRequired');
  String get signIn => _translate('signIn');
  String get noDataAvailable => _translate('noDataAvailable');
  String get recentActivity => _translate('recentActivity');
  String get loading => _translate('loading');
  String get noStoreDataAvailable => _translate('noStoreDataAvailable');
  String get noPostsFound => _translate('noPostsFound');
  String get shopWorldsBestBrands => _translate('shopWorldsBestBrands');
  String get missingRequiredChatData => _translate('missingRequiredChatData');
  String get signUpWithGoogle => _translate('signUpWithGoogle');
  String get pleaseEnterDescription => _translate('pleaseEnterDescription');
  String get pleaseSelectMedia => _translate('pleaseSelectMedia');
  String get postCreatedSuccessfully => _translate('postCreatedSuccessfully');
  String get errorCreatingPost => _translate('errorCreatingPost');
  String get discoverStores => _translate('discoverStores');
  String get storesAvailableCount => _translate('storesAvailableCount');
  String get loadingStores => _translate('loadingStores');
  String get errorLoadingStores => _translate('errorLoadingStores');
  String get storeProfile => _translate('storeProfile');
  String get open => _translate('open');
  String get closed => _translate('closed');
  String get customer => _translate('customer');
  String get storeOwner => _translate('storeOwner');
  String get remove => _translate('remove');
  String get totalItems => _translate('totalItems');
  String get totalPrice => _translate('totalPrice');
  String get checkout => _translate('checkout');
  String get itemRemovedFromCart => _translate('itemRemovedFromCart');
  String get failedToRemoveItem => _translate('failedToRemoveItem');
  String get productCartOtherStore => _translate('productCartOtherStore');
  String get productCartQueued => _translate('productCartQueued');
  String get checkoutPlaceOrderQueued =>
      _translate('checkoutPlaceOrderQueued');
  String get productsLoadFailedBody => _translate('productsLoadFailedBody');
  String get rankedSheetScopeNote => _translate('rankedSheetScopeNote');
  String posCartOrderStartedNew(String orderNumber) =>
      _translate('posCartOrderStartedNew').replaceAll('{orderNumber}', orderNumber);
  String get posOrderErrorUnauthorized => _translate('posOrderErrorUnauthorized');
  String get posOrderErrorEmpty => _translate('posOrderErrorEmpty');
  String get posOrderErrorInvalidRequest => _translate('posOrderErrorInvalidRequest');
  String get posOrderErrorInvalidItem => _translate('posOrderErrorInvalidItem');
  String posOrderErrorInvalidItemNamed(String itemName) =>
      _translate('posOrderErrorInvalidItemNamed').replaceAll('{itemName}', itemName);
  String get posOrderErrorStoreNotFound => _translate('posOrderErrorStoreNotFound');
  String get posOrderErrorStoreClosed => _translate('posOrderErrorStoreClosed');
  String get posOrderErrorTableNotFound => _translate('posOrderErrorTableNotFound');
  String get posOrderErrorProductUnavailable => _translate('posOrderErrorProductUnavailable');
  String posOrderErrorProductUnavailableNamed(String itemName) =>
      _translate('posOrderErrorProductUnavailableNamed').replaceAll('{itemName}', itemName);
  String get posOrderErrorInternal => _translate('posOrderErrorInternal');
  String get posOrderScanTableCode => _translate('posOrderScanTableCode');
  String get ordersCancelBody => _translate('ordersCancelBody');
  String get ordersCancelDone => _translate('ordersCancelDone');
  String get ordersCancelFailed => _translate('ordersCancelFailed');
  String get ordersCancelTooLate => _translate('ordersCancelTooLate');
  String notificationOrderCancelledTitle(String order) =>
      _translate('notificationOrderCancelledTitle').replaceAll('{order}', order);
  String get notificationOrderCancelledBody => _translate('notificationOrderCancelledBody');
  String get feedLoadMoreFailed => _translate('feedLoadMoreFailed');
  String get feedEndOfFeed => _translate('feedEndOfFeed');
  String get youOpenStoreAction => _translate('youOpenStoreAction');
  String get youOpenStoreCaption => _translate('youOpenStoreCaption');
  String get youOpenStoreConfirmTitle => _translate('youOpenStoreConfirmTitle');
  String get youOpenStoreConfirmBody => _translate('youOpenStoreConfirmBody');
  String get youEditStoreAction => _translate('youEditStoreAction');
  String get youEditPersonalAction => _translate('youEditPersonalAction');
  String get checkoutAreaLabel => _translate('checkoutAreaLabel');
  String get checkoutAreaRequired => _translate('checkoutAreaRequired');
  String get storeDescriptionLabel => _translate('storeDescriptionLabel');
  String get storeDescriptionHint => _translate('storeDescriptionHint');
  String get storeDescriptionTooLong => _translate('storeDescriptionTooLong');
  String get storeEditSave => _translate('storeEditSave');
  String get postEditCaption => _translate('postEditCaption');
  String get postDeleteConfirmBody => _translate('postDeleteConfirmBody');
  String get postDeleted => _translate('postDeleted');
  String get postDeleteFailed => _translate('postDeleteFailed');
  String get postCaptionSaved => _translate('postCaptionSaved');
  String get postCaptionSaveFailed => _translate('postCaptionSaveFailed');
  String storeHoursOpenClosesAt(String time) =>
      _translate('storeHoursOpenClosesAt').replaceAll('{time}', time);
  String storeHoursClosedOpensAt(String time) =>
      _translate('storeHoursClosedOpensAt').replaceAll('{time}', time);
  String storeHoursClosedOpensDayAt(String day, String time) =>
      _translate('storeHoursClosedOpensDayAt').replaceAll('{day}', day).replaceAll('{time}', time);
  String get storeHoursOpen24h => _translate('storeHoursOpen24h');
  String get storeHoursClosed => _translate('storeHoursClosed');
  String get storeHoursWeeklyTitle => _translate('storeHoursWeeklyTitle');
  String get storeHoursWeeklyNote => _translate('storeHoursWeeklyNote');
  String get storeHoursSetWeekly => _translate('storeHoursSetWeekly');
  String get storeHoursRemoveWeekly => _translate('storeHoursRemoveWeekly');
  String get storeHoursSameEveryDay => _translate('storeHoursSameEveryDay');
  String get storeHoursEveryDay => _translate('storeHoursEveryDay');
  String get storeHoursSetTimes => _translate('storeHoursSetTimes');
  String get storeHoursAddTimes => _translate('storeHoursAddTimes');
  String get storeHoursOpensAt => _translate('storeHoursOpensAt');
  String get storeHoursClosesAt => _translate('storeHoursClosesAt');
  String storeHoursUntilNextDay(String time) =>
      _translate('storeHoursUntilNextDay').replaceAll('{time}', time);
  String get storeHoursIssueOverlap => _translate('storeHoursIssueOverlap');
  String get storeHoursIssueSameTime => _translate('storeHoursIssueSameTime');
  String get storeHoursIssueTooMany => _translate('storeHoursIssueTooMany');
  String get storeHoursIssueNoneOpen => _translate('storeHoursIssueNoneOpen');
  String get storeHoursInvalid => _translate('storeHoursInvalid');
  String get storeHoursNotSavedYet => _translate('storeHoursNotSavedYet');
  String get storeHoursSaveFailed => _translate('storeHoursSaveFailed');
  String get searchLoadMoreFailed => _translate('searchLoadMoreFailed');
  String get searchEndOfResults => _translate('searchEndOfResults');
  String get searchStoresMayBeIncomplete => _translate('searchStoresMayBeIncomplete');
  String get nearMeOpenNowChip => _translate('nearMeOpenNowChip');
  String get nearMeOpenNowEmpty => _translate('nearMeOpenNowEmpty');
  String get storeSetupSectionHours => _translate('storeSetupSectionHours');
  String get storeSetupMoreDetails => _translate('storeSetupMoreDetails');
  String storeFormThingsLeft(int count, String formattedCount) =>
      _countPhrase('storeFormThingsLeft', count, formattedCount);
  String get storeHoursFillFromWeekly => _translate('storeHoursFillFromWeekly');
  String get storeHoursFillOverwriteTitle => _translate('storeHoursFillOverwriteTitle');
  String get storeHoursFillOverwriteBody => _translate('storeHoursFillOverwriteBody');
  String get searchFilterOpeningHours => _translate('searchFilterOpeningHours');
  String get searchOpenNowNote => _translate('searchOpenNowNote');
  String get searchOpenNowEmptyTitle => _translate('searchOpenNowEmptyTitle');
  String get searchOpenNowTurnOff => _translate('searchOpenNowTurnOff');
  String get checkoutDeliveryLocationRequired => _translate('checkoutDeliveryLocationRequired');
  String get posStatusErrorClosed => _translate('posStatusErrorClosed');
  String get posStatusErrorStoreOnly => _translate('posStatusErrorStoreOnly');
  String posWallMarkedPartial(String done, String total, String status, String reason) =>
      _translate('posWallMarkedPartial').replaceAll('{done}', done).replaceAll('{total}', total).replaceAll('{status}', status).replaceAll('{reason}', reason);
  String posFloorClearPartial(String done, String total, String reason) =>
      _translate('posFloorClearPartial').replaceAll('{done}', done).replaceAll('{total}', total).replaceAll('{reason}', reason);
  String searchCategoriesSampledNote(String count) =>
      _translate('searchCategoriesSampledNote').replaceAll('{count}', count);
  String get youResumeStoreAction => _translate('youResumeStoreAction');
  String get youResumeStoreCaption => _translate('youResumeStoreCaption');
  String get storeSetupFinishLater => _translate('storeSetupFinishLater');
  String get storeSetupFinishLaterNote => _translate('storeSetupFinishLaterNote');
  String get cafeFloorTitle => _translate('cafeFloorTitle');
  String get cafeOpenTabs => _translate('cafeOpenTabs');
  String get cafeCoversIn => _translate('cafeCoversIn');
  String get cafeOnTheFloor => _translate('cafeOnTheFloor');
  String get cafeFindTab => _translate('cafeFindTab');
  String get cafeNewTab => _translate('cafeNewTab');
  String get cafeNewTabWhichTable => _translate('cafeNewTabWhichTable');
  String get cafeNoFreeTables => _translate('cafeNoFreeTables');
  String cafeNoMatches(String query) =>
      _translate('cafeNoMatches').replaceAll('{query}', query);
  String get cafeSeatGuests => _translate('cafeSeatGuests');
  String get cafeOpenTheTab => _translate('cafeOpenTheTab');
  String get cafeMarkServed => _translate('cafeMarkServed');
  String get cafeMarkedServed => _translate('cafeMarkedServed');
  String get cafeMarkServedFailed => _translate('cafeMarkServedFailed');
  String get cafeServed => _translate('cafeServed');
  String get cafeStateLate => _translate('cafeStateLate');
  String cafeMinutesShort(String count) =>
      _translate('cafeMinutesShort').replaceAll('{count}', count);
  String cafeOrderedAt(String time) =>
      _translate('cafeOrderedAt').replaceAll('{time}', time);
  String cafeOpenedAt(String time) =>
      _translate('cafeOpenedAt').replaceAll('{time}', time);
  String cafeRoundSentAt(String time) =>
      _translate('cafeRoundSentAt').replaceAll('{time}', time);
  String cafeRoundNumber(String number) =>
      _translate('cafeRoundNumber').replaceAll('{number}', number);
  String get cafeAnotherRound => _translate('cafeAnotherRound');
  String get cafeEarlierToday => _translate('cafeEarlierToday');
  String get cafeTotalDue => _translate('cafeTotalDue');
  String get cafeCloseCash => _translate('cafeCloseCash');
  String get cafeCloseCashBody => _translate('cafeCloseCashBody');
  String get cafeMoveTab => _translate('cafeMoveTab');
  String get cafeSplitTab => _translate('cafeSplitTab');
  String get cafeSlip => _translate('cafeSlip');
  String get cafeNotBuiltYet => _translate('cafeNotBuiltYet');
  String get cafeAddServer => _translate('cafeAddServer');
  String get cafeOrderedByQr => _translate('cafeOrderedByQr');
  String get cafeNoTabOpen => _translate('cafeNoTabOpen');
  String get cafeNoTabOpenBody => _translate('cafeNoTabOpenBody');
  String get cafeNoTabsClosedToday => _translate('cafeNoTabsClosedToday');
  String cafeZoneSeated(String seated, String total) =>
      _translate('cafeZoneSeated').replaceAll('{seated}', seated).replaceAll('{total}', total);
  String get cafeZoneUnzoned => _translate('cafeZoneUnzoned');
  String get cafeOutOfOrderNoReason => _translate('cafeOutOfOrderNoReason');
  String cafeExtraTabsNote(String count) =>
      _translate('cafeExtraTabsNote').replaceAll('{count}', count);
  String get cafeRoundsNotOnBody => _translate('cafeRoundsNotOnBody');
  String get cafeTableCode => _translate('cafeTableCode');
  String get cafeQrLive => _translate('cafeQrLive');
  String get cafeQrOff => _translate('cafeQrOff');
  String get cafeQrNone => _translate('cafeQrNone');
  String get cafeQrPrint => _translate('cafeQrPrint');
  String get cafeQrSwitchOff => _translate('cafeQrSwitchOff');
  String get cafeQrSwitchOn => _translate('cafeQrSwitchOn');
  String get cafeQrSwitchedOff => _translate('cafeQrSwitchedOff');
  String get cafeQrSwitchedOn => _translate('cafeQrSwitchedOn');
  String get cafeQrReplace => _translate('cafeQrReplace');
  String get cafeQrReplaceTitle => _translate('cafeQrReplaceTitle');
  String get cafeQrReplaceBody => _translate('cafeQrReplaceBody');
  String get cafeQrReplaced => _translate('cafeQrReplaced');
  String get cafeQrFailed => _translate('cafeQrFailed');
  String get cafeTabTill => _translate('cafeTabTill');
  String get cafeTabSlips => _translate('cafeTabSlips');
  String get cafeTabTrade => _translate('cafeTabTrade');
  /// Late is always a count of minutes that passed, never an estimate
  /// (cafe spec section 8).
  String cafeWaitingMinutes(int count, String formattedCount) =>
      _countPhrase('cafeWaitingMinutes', count, formattedCount);

  String get cafeTillSendToBar => _translate('cafeTillSendToBar');
  String get cafeTillRoundEmpty => _translate('cafeTillRoundEmpty');
  String get cafeTillPickTab => _translate('cafeTillPickTab');
  String get cafeTillPickTabBody => _translate('cafeTillPickTabBody');
  String get cafeTillNoOpenTabs => _translate('cafeTillNoOpenTabs');
  String cafeTillPendingUnits(String count) =>
      _translate('cafeTillPendingUnits').replaceAll('{count}', count);
  String get cafeTillProvisionalTotal => _translate('cafeTillProvisionalTotal');
  String get cafeTillClearRound => _translate('cafeTillClearRound');
  String get cafeTillSent => _translate('cafeTillSent');
  String get cafeTillNavMenu => _translate('cafeTillNavMenu');
  String get cafeSlipNotAReceipt => _translate('cafeSlipNotAReceipt');
  String get cafeSlipPayAtCounter => _translate('cafeSlipPayAtCounter');
  String get cafeSlipServer => _translate('cafeSlipServer');
  String get cafeSlipKitchenNote => _translate('cafeSlipKitchenNote');
  String get cafeSlipRunningTab => _translate('cafeSlipRunningTab');
  String cafeSlipAlreadyServed(String rounds) =>
      _translate('cafeSlipAlreadyServed').replaceAll('{rounds}', rounds);
  String get cafeSlipNothingServedYet => _translate('cafeSlipNothingServedYet');
  String get cafeSlipServedUnknown => _translate('cafeSlipServedUnknown');
  String get cafeSlipPrintUnavailable => _translate('cafeSlipPrintUnavailable');
  String get cafeMenuOffNow => _translate('cafeMenuOffNow');
  String get cafeMenuPutThemAllBack => _translate('cafeMenuPutThemAllBack');
  String get cafeMenuNothingOff => _translate('cafeMenuNothingOff');
  String get cafeMenuReasonsNotRecorded => _translate('cafeMenuReasonsNotRecorded');
  String cafeMenuOffSince(String time) =>
      _translate('cafeMenuOffSince').replaceAll('{time}', time);
  String cafeMenuOffSinceReason(String time, String reason) =>
      _translate('cafeMenuOffSinceReason').replaceAll('{time}', time).replaceAll('{reason}', reason);
  String get cafeMenuSayWhy => _translate('cafeMenuSayWhy');
  String get cafeMenuReasonTitle => _translate('cafeMenuReasonTitle');
  String get cafeMenuReasonHint => _translate('cafeMenuReasonHint');
  String get cafeMenuOn => _translate('cafeMenuOn');
  String get cafeMenuOff => _translate('cafeMenuOff');
  String get cafeMenuNeedsStock => _translate('cafeMenuNeedsStock');
  String get cafeMenuTurnedOff => _translate('cafeMenuTurnedOff');
  String get cafeMenuTurnedOn => _translate('cafeMenuTurnedOn');
  String cafeMenuBackPartial(String done, String total) =>
      _translate('cafeMenuBackPartial').replaceAll('{done}', done).replaceAll('{total}', total);
  String get cafeMenuChangeFailed => _translate('cafeMenuChangeFailed');
  String get cafeMenuNoGroup => _translate('cafeMenuNoGroup');
  String get posWallOnTheBar => _translate('posWallOnTheBar');
  String get posWallReadyRunItOut => _translate('posWallReadyRunItOut');
  String get cafeItemPanelEyebrow => _translate('cafeItemPanelEyebrow');
  String get cafeItemGroup => _translate('cafeItemGroup');
  String get cafeItemGroupsOnStoreForm => _translate('cafeItemGroupsOnStoreForm');
  String get cafeItemGuestDescription => _translate('cafeItemGuestDescription');
  String get cafeItemStockIsTheSwitch => _translate('cafeItemStockIsTheSwitch');
  String get cafeItemBackOnWithStock => _translate('cafeItemBackOnWithStock');
  String get cafeItemStockUp => _translate('cafeItemStockUp');
  String get cafeItemStockDown => _translate('cafeItemStockDown');
  String get cafeItemOptionsTitle => _translate('cafeItemOptionsTitle');
  String get cafeItemOptionsNotOn => _translate('cafeItemOptionsNotOn');
  String get cafeItemKindSize => _translate('cafeItemKindSize');
  String get cafeItemKindMilk => _translate('cafeItemKindMilk');
  String get cafeItemKindAddon => _translate('cafeItemKindAddon');
  String get cafeItemDefault => _translate('cafeItemDefault');
  String get cafeItemMakeDefault => _translate('cafeItemMakeDefault');
  String get cafeItemOnlyDefault => _translate('cafeItemOnlyDefault');
  String get cafeItemAddOption => _translate('cafeItemAddOption');
  String get cafeItemOptionNeedsName => _translate('cafeItemOptionNeedsName');
  String get cafeItemOptionNameHint => _translate('cafeItemOptionNameHint');
  String get cafeItemPriceOnTop => _translate('cafeItemPriceOnTop');
  String get cafeItemOptionExists => _translate('cafeItemOptionExists');
  String get cafeItemNoChanges => _translate('cafeItemNoChanges');
  String get cafeItemSaved => _translate('cafeItemSaved');
  String get cafeGuestWrongTable => _translate('cafeGuestWrongTable');
  String get cafeGuestOrderingFor => _translate('cafeGuestOrderingFor');
  String get cafeGuestCashAtCounter => _translate('cafeGuestCashAtCounter');
  String get cafeGuestSeeMenu => _translate('cafeGuestSeeMenu');
  String get cafeOptionSize => _translate('cafeOptionSize');
  String get cafeOptionMilk => _translate('cafeOptionMilk');
  String get cafeOptionExtras => _translate('cafeOptionExtras');
  String cafeOptionExtra(String price) =>
      _translate('cafeOptionExtra').replaceAll('{price}', price);
  String get cafeTradeTakings => _translate('cafeTradeTakings');
  String get cafeTradeTabsClosed => _translate('cafeTradeTabsClosed');
  String get cafeTradeAverageTab => _translate('cafeTradeAverageTab');
  String get cafeTradeClosedOnly => _translate('cafeTradeClosedOnly');
  String get cafeTradeNothingToday => _translate('cafeTradeNothingToday');
  String get cafeTradeByHour => _translate('cafeTradeByHour');
  String get cafeTradeByHourOpened => _translate('cafeTradeByHourOpened');
  String get cafeTradeToday => _translate('cafeTradeToday');
  String cafeTradeShapeCaption(String day) =>
      _translate('cafeTradeShapeCaption').replaceAll('{day}', day);
  String cafeTradeNoComparison(String day) =>
      _translate('cafeTradeNoComparison').replaceAll('{day}', day);
  String get cafeTradeOrderToTable => _translate('cafeTradeOrderToTable');
  String get cafeTradeMinutesAndSeconds => _translate('cafeTradeMinutesAndSeconds');
  String cafeTradeMedianFrom(String count) =>
      _translate('cafeTradeMedianFrom').replaceAll('{count}', count);
  String cafeTradeMedianThin(String count) =>
      _translate('cafeTradeMedianThin').replaceAll('{count}', count);
  String get cafeTradeMedianNone => _translate('cafeTradeMedianNone');
  String get cafeTradeMedianNoRounds => _translate('cafeTradeMedianNoRounds');
  String cafeTradeMedianPeriod(String period) =>
      _translate('cafeTradeMedianPeriod').replaceAll('{period}', period);
  String get cafeTradeZoneTitle => _translate('cafeTradeZoneTitle');
  String get cafeTradeZoneClosed => _translate('cafeTradeZoneClosed');
  String get cafeTradeZoneOpen => _translate('cafeTradeZoneOpen');
  String get cafeTradeZoneUnplaced => _translate('cafeTradeZoneUnplaced');
  String get cafeTradeZoneNothingYet => _translate('cafeTradeZoneNothingYet');
  String get cafeTradePartial => _translate('cafeTradePartial');
  String get cafeTradeLoadFailed => _translate('cafeTradeLoadFailed');
  String get cafeTradeStoreOnly => _translate('cafeTradeStoreOnly');
  String cafeSlipServerNamed(String name) =>
      _translate('cafeSlipServerNamed').replaceAll('{name}', name);
  String get deleteAccountAction => _translate('deleteAccountAction');
  String get deleteAccountRowCaption => _translate('deleteAccountRowCaption');
  String get deleteAccountTitle => _translate('deleteAccountTitle');
  String get deleteAccountLead => _translate('deleteAccountLead');
  String get deleteAccountGoesTitle => _translate('deleteAccountGoesTitle');
  String get deleteAccountGoesBody => _translate('deleteAccountGoesBody');
  String get deleteAccountStaysTitle => _translate('deleteAccountStaysTitle');
  String get deleteAccountStaysBody => _translate('deleteAccountStaysBody');
  String get deleteAccountStoreNote => _translate('deleteAccountStoreNote');
  String get deleteAccountUnderstand => _translate('deleteAccountUnderstand');
  String get deleteAccountWorking => _translate('deleteAccountWorking');
  String get deleteAccountStoresTitle => _translate('deleteAccountStoresTitle');
  String get deleteAccountStoresBody => _translate('deleteAccountStoresBody');
  String get deleteAccountStoresAction => _translate('deleteAccountStoresAction');
  String get deleteAccountUnnamedStore => _translate('deleteAccountUnnamedStore');
  String get deleteAccountOpenOrdersTitle => _translate('deleteAccountOpenOrdersTitle');
  String get deleteAccountOpenOrdersBody => _translate('deleteAccountOpenOrdersBody');
  String get deleteAccountFailedTitle => _translate('deleteAccountFailedTitle');
  String get deleteAccountFailedBody => _translate('deleteAccountFailedBody');
  String get deleteAccountSessionGoneTitle => _translate('deleteAccountSessionGoneTitle');
  String get deleteAccountSessionGoneBody => _translate('deleteAccountSessionGoneBody');
  String get deleteAccountDone => _translate('deleteAccountDone');
  String get deleteAccountDoneOpenOrders => _translate('deleteAccountDoneOpenOrders');
  String get cafeStepPreparing => _translate('cafeStepPreparing');
  String get cafeStepReady => _translate('cafeStepReady');
  String get cafeCancelTab => _translate('cafeCancelTab');
  String get cafeCancelTabBody => _translate('cafeCancelTabBody');
  String get cafeTabClosed => _translate('cafeTabClosed');
  String get cafeTabCancelled => _translate('cafeTabCancelled');
  String cafeTabsWithoutTableNote(String count) =>
      _translate('cafeTabsWithoutTableNote').replaceAll('{count}', count);
  String get cafeNoTableGroup => _translate('cafeNoTableGroup');
  String get cafeNoTableGroupBody => _translate('cafeNoTableGroupBody');
  String get posOrderTabClosedTitle => _translate('posOrderTabClosedTitle');
  String get posOrderTabClosedBody => _translate('posOrderTabClosedBody');
  String get cafeTakePayment => _translate('cafeTakePayment');
  String get cafePayDiscount => _translate('cafePayDiscount');
  String get cafePayDiscountTooBig => _translate('cafePayDiscountTooBig');
  String get cafePayNet => _translate('cafePayNet');
  String get cafePayHow => _translate('cafePayHow');
  String get cafePaySplit => _translate('cafePaySplit');
  String get cafePayOneMethod => _translate('cafePayOneMethod');
  String get cafePayRest => _translate('cafePayRest');
  String get cafePaySplitInvalid => _translate('cafePaySplitInvalid');
  String get cafePaySameMethod => _translate('cafePaySameMethod');
  String get cafePayCashGiven => _translate('cafePayCashGiven');
  String get cafePayCashShort => _translate('cafePayCashShort');
  String get cafePayExact => _translate('cafePayExact');
  String get cafePayChange => _translate('cafePayChange');
  String get cafePayConfirm => _translate('cafePayConfirm');
  String get cafePayAmountChanged => _translate('cafePayAmountChanged');
  String get cafePayNotRecordedNote => _translate('cafePayNotRecordedNote');
  String get cafePayPaidTitle => _translate('cafePayPaidTitle');
  String get cafePayAlreadyClosed => _translate('cafePayAlreadyClosed');
  String get cafePayTableStillOpen => _translate('cafePayTableStillOpen');
  String get cafePayTabWasCancelled => _translate('cafePayTabWasCancelled');
  String get cafePayFailed => _translate('cafePayFailed');
  String get cafePayRetrySafe => _translate('cafePayRetrySafe');
  String get cafeCancelReasonLabel => _translate('cafeCancelReasonLabel');
  String get cafeCancelReasonWalkedOut => _translate('cafeCancelReasonWalkedOut');
  String get cafeCancelReasonMistake => _translate('cafeCancelReasonMistake');
  String get cafeCancelReasonChangedMind => _translate('cafeCancelReasonChangedMind');
  String get cafeCancelReasonHint => _translate('cafeCancelReasonHint');
  String get cafeCancelReasonNotRecorded => _translate('cafeCancelReasonNotRecorded');
  String get cafeCancelFailed => _translate('cafeCancelFailed');
  String get cafeTillOptionAdd => _translate('cafeTillOptionAdd');
  String get cafeTillExtrasNotCharged => _translate('cafeTillExtrasNotCharged');
  String get tableOutOfOrderReasonLabel => _translate('tableOutOfOrderReasonLabel');
  String get tableOutOfOrderReasonHint => _translate('tableOutOfOrderReasonHint');
  String get tableOutOfOrderReasonRequired => _translate('tableOutOfOrderReasonRequired');
  String get tableOutOfOrderQrNote => _translate('tableOutOfOrderQrNote');
  String get tableBackInServiceTitle => _translate('tableBackInServiceTitle');
  String get tableBackInServiceBody => _translate('tableBackInServiceBody');
  String get tableBackInServiceKeepOff => _translate('tableBackInServiceKeepOff');
  String get tableBackInServiceSwitchOn => _translate('tableBackInServiceSwitchOn');
  String get tableReservedNoteLabel => _translate('tableReservedNoteLabel');
  String get tableReservedNoteHint => _translate('tableReservedNoteHint');
  String get tableZoneLabel => _translate('tableZoneLabel');
  String get tableZoneHint => _translate('tableZoneHint');
  String get tableZoneHelper => _translate('tableZoneHelper');
  String get tableDeleteHasOpenTab => _translate('tableDeleteHasOpenTab');
  String get tableDeleteCheckFailed => _translate('tableDeleteCheckFailed');
  String get tableCreatedShowCode => _translate('tableCreatedShowCode');
  String get cafeGuestExtrasFreeForNow => _translate('cafeGuestExtrasFreeForNow');
  String get posItemSignInBody => _translate('posItemSignInBody');
  String get cafeQrSaveOrShare => _translate('cafeQrSaveOrShare');
  String get notificationOrderStatusPlaced => _translate('notificationOrderStatusPlaced');
  String get notificationOrderStatusConfirmed => _translate('notificationOrderStatusConfirmed');
  String get notificationOrderStatusPreparing => _translate('notificationOrderStatusPreparing');
  String get notificationOrderStatusReady => _translate('notificationOrderStatusReady');
  String get notificationOrderStatusOnTheWay => _translate('notificationOrderStatusOnTheWay');
  String get notificationOrderStatusDelivered => _translate('notificationOrderStatusDelivered');
  String get notificationOrderStatusCompleted => _translate('notificationOrderStatusCompleted');
  String get notificationOrderStatusTabClosed => _translate('notificationOrderStatusTabClosed');
  String get notificationOrderStatusCancelled => _translate('notificationOrderStatusCancelled');
  String get notificationOrderCancelledByStore => _translate('notificationOrderCancelledByStore');
  String get notificationOrderCancelledByYou => _translate('notificationOrderCancelledByYou');
  String notificationOrderStatusRef(String order) =>
      _translate('notificationOrderStatusRef').replaceAll('{order}', order);
  String get notificationNewOrderTitlePlain => _translate('notificationNewOrderTitlePlain');
  String notificationNewOrderBodyFrom(String customer) =>
      _translate('notificationNewOrderBodyFrom').replaceAll('{customer}', customer);
  String notificationNewOrderBodyTotal(String amount) =>
      _translate('notificationNewOrderBodyTotal').replaceAll('{amount}', amount);
  String get notificationOrderUpdateTitlePlain => _translate('notificationOrderUpdateTitlePlain');
  String get notificationOrderCancelledTitlePlain => _translate('notificationOrderCancelledTitlePlain');
  String notificationNewMessagesFrom(String name) =>
      _translate('notificationNewMessagesFrom').replaceAll('{name}', name);
  String get notificationCafeTabOpenedTitle => _translate('notificationCafeTabOpenedTitle');
  String get notificationCafeRoundTitle => _translate('notificationCafeRoundTitle');
  String notificationNewMessagesCount(int count, String formattedCount) =>
      _countPhrase('notificationNewMessages', count, formattedCount);
  String get notificationAlertsIntro => _translate('notificationAlertsIntro');
  String get notificationAlertsTitle => _translate('notificationAlertsTitle');
  String get notificationAlertsMyOrders => _translate('notificationAlertsMyOrders');
  String get notificationAlertsMyOrdersNote => _translate('notificationAlertsMyOrdersNote');
  String get notificationAlertsStoreOrders => _translate('notificationAlertsStoreOrders');
  String get notificationAlertsStoreOrdersNote => _translate('notificationAlertsStoreOrdersNote');
  String get notificationAlertsMessages => _translate('notificationAlertsMessages');
  String get notificationAlertsMessagesNote => _translate('notificationAlertsMessagesNote');
  String get notificationAlertsTables => _translate('notificationAlertsTables');
  String get notificationAlertsTablesNote => _translate('notificationAlertsTablesNote');
  String get notificationAlertsEverythingElse => _translate('notificationAlertsEverythingElse');
  String get notificationAlertsEverythingElseNote => _translate('notificationAlertsEverythingElseNote');
  String get notificationQuietHours => _translate('notificationQuietHours');
  String get notificationQuietHoursNote => _translate('notificationQuietHoursNote');
  String get notificationQuietHoursKeptNote => _translate('notificationQuietHoursKeptNote');
  String get notificationQuietFrom => _translate('notificationQuietFrom');
  String get notificationQuietTo => _translate('notificationQuietTo');
  String get tableQrRegenerateAction => _translate('tableQrRegenerateAction');
  String get tableQrRegenerateTitle => _translate('tableQrRegenerateTitle');
  String get tableQrRegenerateBody => _translate('tableQrRegenerateBody');
  String get tableQrRegenerateConfirm => _translate('tableQrRegenerateConfirm');
  String get tableQrRegenerateFailed => _translate('tableQrRegenerateFailed');
  String get tableQrReady => _translate('tableQrReady');
  String get tableQrDisableAction => _translate('tableQrDisableAction');
  String get tableQrDisableTitle => _translate('tableQrDisableTitle');
  String get tableQrDisableBody => _translate('tableQrDisableBody');
  String get tableQrDisableConfirm => _translate('tableQrDisableConfirm');
  String get tableQrEnableAction => _translate('tableQrEnableAction');
  String get tableQrDisabledDone => _translate('tableQrDisabledDone');
  String get tableQrEnabledDone => _translate('tableQrEnabledDone');
  String get tableQrToggleFailed => _translate('tableQrToggleFailed');
  String get tableQrOffNote => _translate('tableQrOffNote');
  String get tableQrMissingNote => _translate('tableQrMissingNote');
  String get tableQrMakeAction => _translate('tableQrMakeAction');
  String get tableQrPrepareFailed => _translate('tableQrPrepareFailed');
  String get noOrdersYet => _translate('noOrdersYet');
  String get visitStore => _translate('visitStore');
  String get back => _translate('back');
  String get productAlreadyInCart => _translate('productAlreadyInCart');
  String get defaultCity => _translate('defaultCity');
  String get areYouSureYouWantToDeleteThisProduct =>
      _translate('areYouSureYouWantToDeleteThisProduct');
  String get delete => _translate('delete');
  String get addressNotFound => _translate('addressNotFound');
  String get selectDeliveryLocation => _translate('selectDeliveryLocation');
  String get selectedLocation => _translate('selectedLocation');
  String get storeLocation => _translate('storeLocation');
  String get noData => _translate('noData');
  String get shopSmart => _translate('shopSmart');
  String get noStores => _translate('noStores');
  String get tryAgain => _translate('tryAgain');
  String get noNotificationsYet => _translate('noNotificationsYet');
  String get markAsRead => _translate('markAsRead');
  String get orderNotifications => _translate('orderNotifications');
  String get newOrder => _translate('newOrder');
  String get orderStatus => _translate('orderStatus');
  String get communication => _translate('communication');
  String get newMessage => _translate('newMessage');
  String get summaryNotifications => _translate('summaryNotifications');
  String get resetToDefaults => _translate('resetToDefaults');
  String get testNotificationSent => _translate('testNotificationSent');
  String get errorSendingTestNotification =>
      _translate('errorSendingTestNotification');
  String get testFCMNotification => _translate('testFCMNotification');
  String get hoursAgo => _translate('hoursAgo');
  String get daysAgo => _translate('daysAgo');
  String get minutesAgo => _translate('minutesAgo');
  String get justNow => _translate('justNow');
  String get mark_read => _translate('mark_read');
  String get testNotification => _translate('testNotification');
  String get priceRequired => _translate('priceRequired');
  String get priceValidNumber => _translate('priceValidNumber');
  String get quantityValidInteger => _translate('quantityValidInteger');
  String get noProductDataFound => _translate('noProductDataFound');
  String get incompleteProductData => _translate('incompleteProductData');
  String get missingFieldsLabel => _translate('missingFieldsLabel');
  String get fillMissingInfo => _translate('fillMissingInfo');
  String get createOffer => _translate('createOffer');
  String get offerDetails => _translate('offerDetails');
  String get describeOfferHint => _translate('describeOfferHint');
  String get imageUploadFailed => _translate('imageUploadFailed');
  String get storeUpdatedSuccessfully => _translate('storeUpdatedSuccessfully');
  String get failedToUpdateProduct => _translate('failedToUpdateProduct');
  String get noChangesToUpdate => _translate('noChangesToUpdate');
  String get editBusinessDetails => _translate('editBusinessDetails');
  String get updateStore => _translate('updateStore');
  String get savingProduct => _translate('savingProduct');
  String get productSavedSuccessfully => _translate('productSavedSuccessfully');
  String get fillFields => _translate('fillFields');
  String get comingSoon => _translate('comingSoon');
  String get weAreWorkingHard => _translate('weAreWorkingHard');
  String get stayTuned => _translate('stayTuned');
  String get view => _translate('view');
  String get noPostsYet => _translate('noPostsYet');
  String get startSharingToAppearHere => _translate('startSharingToAppearHere');
  String get learnMore => _translate('learnMore');
  String get connectionIssue => _translate('connectionIssue');
  String get checkYourConnection => _translate('checkYourConnection');
  String get youNeedToCompleteYourProfileToPost =>
      _translate('youNeedToCompleteYourProfileToPost');
  String get oops => _translate('oops');
  String get accessDenied => _translate('accessDenied');
  String get exploreProducts => _translate('exploreProducts');
  String get startShopping => _translate('startShopping');
  String get browseAsGuest => _translate('browseAsGuest');
  String get viewDeals => _translate('viewDeals');
  String get readyToStartSelling => _translate('readyToStartSelling');
  String get importProducts => _translate('importProducts');
  String get shareFirstPost => _translate('shareFirstPost');
  String get createPost => _translate('createPost');
  String get tips => _translate('tips');
  String get browseStoresMessage => _translate('browseStoresMessage');
  String get loginToSeeCart => _translate('loginToSeeCart');
  String get viewMoreDeals => _translate('viewMoreDeals');
  String get saveItemsYouLove => _translate('saveItemsYouLove');
  String get noFavoritesYet => _translate('noFavoritesYet');
  String get allCaughtUp => _translate('allCaughtUp');
  String get noNewNotifications => _translate('noNewNotifications');
  String get noResultsFound => _translate('noResultsFound');
  String get tryDifferentKeywords => _translate('tryDifferentKeywords');
  String get noConversationsYet => _translate('noConversationsYet');
  String get startConversationMessage => _translate('startConversationMessage');
  String get findStores => _translate('findStores');
  String get noFeedPostsMessage => _translate('noFeedPostsMessage');
  String get couldNotLoadPostsMessage =>
      _translate('couldNotLoadPostsMessage');
  String get customerOrderHistoryHint => _translate('customerOrderHistoryHint');
  String get storeNoOrdersHint => _translate('storeNoOrdersHint');
  String get noStoresCategoryHint => _translate('noStoresCategoryHint');
  String get offlineBannerMessage => _translate('offlineBannerMessage');
  String get feed => _translate('feed');
  String get confirmDeleteProduct => _translate('confirmDeleteProduct');

  // 2026-09-14 fix pass — MediaUploader (platform).
  String mediaUploaderFileTooLarge(String mb) =>
      _translate('mediaUploaderFileTooLarge').replaceAll('{mb}', mb);
  String get mediaUploaderProcessingVideo =>
      _translate('mediaUploaderProcessingVideo');
  String get mediaUploaderProcessingImage =>
      _translate('mediaUploaderProcessingImage');
  String get mediaUploaderFileFailed => _translate('mediaUploaderFileFailed');
  String get mediaUploaderVideoFailed => _translate('mediaUploaderVideoFailed');
  String get mediaUploaderImageFailed => _translate('mediaUploaderImageFailed');
  String get mediaUploaderVideoSelected =>
      _translate('mediaUploaderVideoSelected');
  String get mediaUploaderImageSelected =>
      _translate('mediaUploaderImageSelected');
  String get mediaUploaderCropCancelled =>
      _translate('mediaUploaderCropCancelled');
  String get mediaUploaderCropTitle => _translate('mediaUploaderCropTitle');

  // 2026-09-14 fix pass — the Ranked board's error state (discovery).
  String get rankedBoardUnavailableBody =>
      _translate('rankedBoardUnavailableBody');

  // 2026-09-14 fix pass — favourites and the profile save (accounts).
  String get favoriteAdded => _translate('favoriteAdded');
  String favoriteAddedNamed(String name) =>
      _translate('favoriteAddedNamed').replaceAll('{name}', name);
  String get favoriteRemoved => _translate('favoriteRemoved');
  String favoriteRemovedNamed(String name) =>
      _translate('favoriteRemovedNamed').replaceAll('{name}', name);
  String get favoriteUpdateFailed => _translate('favoriteUpdateFailed');
  String get favoriteSignInToManage => _translate('favoriteSignInToManage');
  String get profilePhotoUploadFailed =>
      _translate('profilePhotoUploadFailed');

  // 2026-09-14 fix pass — cart and checkout blocks and failures (commerce).
  String get cartBlockedStoreClosed => _translate('cartBlockedStoreClosed');
  String get cartBlockedMixedStores => _translate('cartBlockedMixedStores');
  String get cartBlockedProductUnavailable =>
      _translate('cartBlockedProductUnavailable');
  String cartBlockedOnlyLeft(int count, String formattedCount) =>
      _countPhrase('cartBlockedOnlyLeft', count, formattedCount);
  String get checkoutQueuedForRetry => _translate('checkoutQueuedForRetry');
  String get checkoutFailedOutOfStock => _translate('checkoutFailedOutOfStock');
  String get checkoutFailedPriceChanged =>
      _translate('checkoutFailedPriceChanged');

  // 2026-09-14 fix pass — the notification test page (messaging).
  String get notificationTestNoActiveStore =>
      _translate('notificationTestNoActiveStore');
  String get notificationTestNotSent => _translate('notificationTestNotSent');
  String get notificationTestSendFailed =>
      _translate('notificationTestSendFailed');
  String get notificationTestSavedToInbox =>
      _translate('notificationTestSavedToInbox');

  // Dynamic strings
  String authErrorMessage(String error) {
    return _translate('authError').replaceAll('{error}', error);
  }

  String failedToSubmitReviewMessage(String error) {
    return _translate('failedToSubmitReview').replaceAll('{error}', error);
  }

  String switchRoleDialogContent(String currentRole, String targetRole) {
    return _translate('switchRoleDialogContent')
        .replaceAll('{currentRole}', currentRole)
        .replaceAll('{targetRole}', targetRole);
  }

  String switchToRoleButton(String role) {
    return _translate('switchToRoleButton').replaceAll('{role}', role);
  }

  String showingStarReviews(int stars) {
    return _translate('showingStarReviews')
        .replaceAll('{stars}', stars.toString());
  }

  String clearStarFilter(int stars) {
    return _translate('clearStarFilter')
        .replaceAll('{stars}', stars.toString());
  }

  String plusMoreItems(int count) {
    if (deviceLanguage == 'ar') {
      return '+$count أخرى';
    }
    return '+$count more';
  }

  String qtyShort(int count) {
    if (deviceLanguage == 'ar') {
      return 'الكمية $count';
    }
    return 'Qty $count';
  }

  String orderLabelWithNumber(String number) {
    if (deviceLanguage == 'ar') {
      return 'طلب #$number';
    }
    return 'Order #$number';
  }

  String welcomeToTableLabel(String tableNumber) {
    return _translate('welcomeToTable')
        .replaceAll('{tableNumber}', tableNumber);
  }

  String tableWithNumber(String tableNumber) {
    if (deviceLanguage == 'ar') {
      return 'طاولة $tableNumber';
    }
    return 'Table $tableNumber';
  }

  String seatsLabel(int count) {
    if (deviceLanguage == 'ar') {
      return '$count $seats';
    }
    return '$count $seats';
  }

  String amountWithCurrency(String amount) {
    if (deviceLanguage == 'ar') {
      return '$amount $egp';
    }
    return '$amount $egp';
  }

  String averageOrderValueSummary(String amount) {
    if (deviceLanguage == 'ar') {
      return '$avgOrderValueLabel: ${amountWithCurrency(amount)}';
    }
    return '$avgOrderValueLabel: ${amountWithCurrency(amount)}';
  }

  String ordersCountSummary(int count) {
    if (deviceLanguage == 'ar') {
      return '$count $orders';
    }
    return '$count orders';
  }

  String minutesValue(String value) {
    if (deviceLanguage == 'ar') {
      return '$value دقيقة';
    }
    return '$value min';
  }

  String peakHourValue(int hour) {
    if (deviceLanguage == 'ar') {
      return '$hour:00';
    }
    return '$hour:00';
  }

  String unreadNotificationsCount(int count) {
    if (count == 1) {
      return _translate('unreadNotification');
    } else {
      return _translate('unreadNotifications')
          .replaceAll('{count}', count.toString());
    }
  }

  String orderNumberPlacedSuccessfully(String number) {
    return _translate('orderPlacedSuccessfullyWithNumber')
        .replaceAll('{orderNumber}', number);
  }

  // ── Screen 1a — Ranked ────────────────────────────────────────────────────

  String get rankedUpdatingLive => _translate('rankedUpdatingLive');
  String get rankedLiveTitle => _translate('rankedLiveTitle');
  String get rankedEarnedByReviews => _translate('rankedEarnedByReviews');
  String get rankedChasingTopSpot => _translate('rankedChasingTopSpot');
  String get rankedGoldTier => _translate('rankedGoldTier');
  String get rankedRatingFullStrength => _translate('rankedRatingFullStrength');
  String get rankedRatingBuilding => _translate('rankedRatingBuilding');
  String get rankedBuildingTrust => _translate('rankedBuildingTrust');
  String get rankedNotRatedYet => _translate('rankedNotRatedYet');
  String get rankedJustMoved => _translate('rankedJustMoved');
  String get rankedHoldingPosition => _translate('rankedHoldingPosition');
  String get rankedNoChallengersYet => _translate('rankedNoChallengersYet');
  String get rankedNoChallengersBody => _translate('rankedNoChallengersBody');
  String get rankedBoardEmptyTitle => _translate('rankedBoardEmptyTitle');
  String get rankedBoardEmptyBody => _translate('rankedBoardEmptyBody');
  String get rankedBoardUnavailable => _translate('rankedBoardUnavailable');
  String get rankedSearchTooltip => _translate('rankedSearchTooltip');
  String get rankedFiltersTooltip => _translate('rankedFiltersTooltip');

  // Screen 3a — Ranked, desktop.
  String get rankedSilverTier => _translate('rankedSilverTier');
  String get rankedReviewsTileLabel => _translate('rankedReviewsTileLabel');
  String get rankedActivityBonus => _translate('rankedActivityBonus');
  String get rankedHelpfulBonus => _translate('rankedHelpfulBonus');
  String get rankedOpenStore => _translate('rankedOpenStore');
  String get rankedReviewsAction => _translate('rankedReviewsAction');
  String get rankedSortPopularity => _translate('rankedSortPopularity');
  String get rankedSortRating => _translate('rankedSortRating');
  String get rankedSortNewest => _translate('rankedSortNewest');
  String get rankedSortNearest => _translate('rankedSortNearest');
  String get rankedServiceAll => _translate('rankedServiceAll');
  String get rankedServiceDelivery => _translate('rankedServiceDelivery');
  String get rankedServiceInStore => _translate('rankedServiceInStore');
  String get rankedMovingNow => _translate('rankedMovingNow');
  String get rankedMovingNowWindow => _translate('rankedMovingNowWindow');
  String get rankedClimbing => _translate('rankedClimbing');
  String get rankedSliding => _translate('rankedSliding');
  String get rankedRankedTileLabel => _translate('rankedRankedTileLabel');
  String get rankedNothingMovedBody => _translate('rankedNothingMovedBody');
  String get rankedEarnsTitle => _translate('rankedEarnsTitle');
  String get rankedEarnsRating => _translate('rankedEarnsRating');
  String get rankedEarnsActivity => _translate('rankedEarnsActivity');
  String get rankedEarnsHelpful => _translate('rankedEarnsHelpful');
  String get rankedThisMonth => _translate('rankedThisMonth');

  String rankedSeeAll(String count) =>
      _translate('rankedSeeAll').replaceAll('{count}', count);

  String rankedShowTop(String count) =>
      _translate('rankedShowTop').replaceAll('{count}', count);

  String rankedSortLabel(String value) =>
      _translate('rankedSortLabel').replaceAll('{value}', value);

  // Screen 1a — the "Every store" grid under the phone board.
  String get rankedGridEveryStore => _translate('rankedGridEveryStore');
  String rankedGridEveryStoreIn(String category) =>
      _translate('rankedGridEveryStoreIn').replaceAll('{category}', category);
  String categoryPageSeeAll(String category) =>
      _translate('categoryPageSeeAll').replaceAll('{category}', category);
  String get categoryPageSeeAllBody => _translate('categoryPageSeeAllBody');
  String get categoryPageLine => _translate('categoryPageLine');
  String get categoryPageLiveBoard => _translate('categoryPageLiveBoard');
  String get categoryPageNearestNeedsLocation =>
      _translate('categoryPageNearestNeedsLocation');
  String get categoryPageSortNote => _translate('categoryPageSortNote');
  String get categoryPageNotRanked => _translate('categoryPageNotRanked');
  String get categoryPageScore => _translate('categoryPageScore');
  String categoryPageScoreValue(String score) =>
      _translate('categoryPageScoreValue').replaceAll('{score}', score);
  String get categoryPageReviews => _translate('categoryPageReviews');
  String get categoryPageDistance => _translate('categoryPageDistance');
  String categoryPageCompareStore(String name) =>
      _translate('categoryPageCompareStore').replaceAll('{name}', name);
  String categoryPageCompareRemove(String name) =>
      _translate('categoryPageCompareRemove').replaceAll('{name}', name);
  String get categoryPageCompareOneMore =>
      _translate('categoryPageCompareOneMore');
  String get categoryPageCompareTwo => _translate('categoryPageCompareTwo');
  String get categoryPageCompareClear => _translate('categoryPageCompareClear');
  String get categoryPageCompareMax => _translate('categoryPageCompareMax');
  String get categoryPageCompareTitle => _translate('categoryPageCompareTitle');
  String get categoryPageCompareNote => _translate('categoryPageCompareNote');
  String get categoryPageHoursUnknown => _translate('categoryPageHoursUnknown');
  String get categoryPageLocationOff => _translate('categoryPageLocationOff');
  String compareTrayPicked(int count, String formattedCount) =>
      _countPhrase('compareTrayPicked', count, formattedCount);
  String get categoryPageNoMatch => _translate('categoryPageNoMatch');
  String get settingsColorTheme => _translate('settingsColorTheme');
  String get colorThemeNote => _translate('colorThemeNote');
  String get colorThemeMyAgora => _translate('colorThemeMyAgora');
  String get colorThemeNile => _translate('colorThemeNile');
  String get colorThemeGarden => _translate('colorThemeGarden');
  String get colorThemeSunset => _translate('colorThemeSunset');
  String get colorThemeRose => _translate('colorThemeRose');
  String get colorThemeDesert => _translate('colorThemeDesert');
  String get colorThemeLavender => _translate('colorThemeLavender');
  String get colorThemeGraphite => _translate('colorThemeGraphite');
  String get colorThemeCustom => _translate('colorThemeCustom');
  String get colorThemeCustomTitle => _translate('colorThemeCustomTitle');
  String get colorThemeCustomNote => _translate('colorThemeCustomNote');
  String get colorThemeHue => _translate('colorThemeHue');
  String get colorThemeUseCustom => _translate('colorThemeUseCustom');
  String get colorThemeReset => _translate('colorThemeReset');
  String get colorThemeSignInNote => _translate('colorThemeSignInNote');
  String colorThemeSelected(String name) =>
      _translate('colorThemeSelected').replaceAll('{name}', name);
  String get compareInComparison => _translate('compareInComparison');
  String get discoverNewTitle => _translate('discoverNewTitle');
  String discoverJoined(String when) =>
      _translate('discoverJoined').replaceAll('{when}', when);
  String get discoverReviewsTitle => _translate('discoverReviewsTitle');
  String discoverReviewStars(int stars) =>
      _translate('discoverReviewStars').replaceAll('{stars}', stars.toString());
  String get discoverFreshTitle => _translate('discoverFreshTitle');
  String get discoverRecentTitle => _translate('discoverRecentTitle');
  String get discoverSurpriseTitle => _translate('discoverSurpriseTitle');
  String get discoverSurpriseLine => _translate('discoverSurpriseLine');
  String get discoverSurpriseNone => _translate('discoverSurpriseNone');
  String get discoverSurpriseFailed => _translate('discoverSurpriseFailed');
  String get compareTitle => _translate('compareTitle');
  String get compareOpen => _translate('compareOpen');
  String get compareClear => _translate('compareClear');
  String get compareEntryTitle => _translate('compareEntryTitle');
  String get compareEntryLine => _translate('compareEntryLine');
  String get compareFullNote => _translate('compareFullNote');
  String compareAddStore(String name) =>
      _translate('compareAddStore').replaceAll('{name}', name);
  String compareRemoveStore(String name) =>
      _translate('compareRemoveStore').replaceAll('{name}', name);
  String get compareTrayPickMore => _translate('compareTrayPickMore');
  String get compareEmptyTitle => _translate('compareEmptyTitle');
  String get compareEmptyBody => _translate('compareEmptyBody');
  String get compareLoadFailed => _translate('compareLoadFailed');
  String get compareSharedNote => _translate('compareSharedNote');
  String get compareHonestNote => _translate('compareHonestNote');
  String get compareAddTitle => _translate('compareAddTitle');
  String get compareSearchHint => _translate('compareSearchHint');
  String get compareSearchNoMatch => _translate('compareSearchNoMatch');
  String compareRankIn(String rank, String category) =>
      _translate('compareRankIn').replaceAll('{rank}', rank).replaceAll('{category}', category);
  String get compareRowHours => _translate('compareRowHours');
  String get compareRowService => _translate('compareRowService');
  String get compareRowProducts => _translate('compareRowProducts');
  String get compareRowPrices => _translate('compareRowPrices');
  String get compareBetterHere => _translate('compareBetterHere');
  String get compareOpenStore => _translate('compareOpenStore');
  String get compareChat => _translate('compareChat');
  String get storeFormStepBasics => _translate('storeFormStepBasics');
  String get storeFormStepLocation => _translate('storeFormStepLocation');
  String get storeFormStepReview => _translate('storeFormStepReview');
  String get storeFormSubtitle => _translate('storeFormSubtitle');
  String get storeFormEditSubtitle => _translate('storeFormEditSubtitle');
  String get storeFormBasicsNote => _translate('storeFormBasicsNote');
  String get storeFormLocationNote => _translate('storeFormLocationNote');
  String get storeFormHoursNote => _translate('storeFormHoursNote');
  String get storeFormReviewNote => _translate('storeFormReviewNote');
  String get storeFormCategoryNote => _translate('storeFormCategoryNote');
  String get storeFormCategoryDelivered => _translate('storeFormCategoryDelivered');
  String get storeFormCategoryInStore => _translate('storeFormCategoryInStore');
  String get storeFormPhotoTitle => _translate('storeFormPhotoTitle');
  String get storeFormPhotoNote => _translate('storeFormPhotoNote');
  String get storeFormPhotoMissing => _translate('storeFormPhotoMissing');
  String get storeFormAddressLabel => _translate('storeFormAddressLabel');
  String get storeFormCityLabel => _translate('storeFormCityLabel');
  String get storeFormPhoneLabel => _translate('storeFormPhoneLabel');
  String get storeFormPinTitle => _translate('storeFormPinTitle');
  String get storeFormPinMissing => _translate('storeFormPinMissing');
  String get storeFormPinReady => _translate('storeFormPinReady');
  String get storeFormHoursWeeklyNote => _translate('storeFormHoursWeeklyNote');
  String get storeFormHoursMissing => _translate('storeFormHoursMissing');
  String get storeFormHoursNoneOpen => _translate('storeFormHoursNoneOpen');
  String get storeFormHoursCopyToAll => _translate('storeFormHoursCopyToAll');
  String get storeFormHoursTextLabel => _translate('storeFormHoursTextLabel');
  String get storeFormHoursTextAutoNote => _translate('storeFormHoursTextAutoNote');
  String get storeFormHoursTextOwnNote => _translate('storeFormHoursTextOwnNote');
  String get storeFormHoursTextEmptyNote => _translate('storeFormHoursTextEmptyNote');
  String get storeFormReviewHours => _translate('storeFormReviewHours');
  String get storeFormReviewNotAdded => _translate('storeFormReviewNotAdded');
  String get storeFormReviewMissingValue => _translate('storeFormReviewMissingValue');
  String get storeFormReviewPhotoAdded => _translate('storeFormReviewPhotoAdded');
  String get storeFormReviewPinSet => _translate('storeFormReviewPinSet');
  String get storeFormReviewPinMissing => _translate('storeFormReviewPinMissing');
  String get storeFormReviewMissingTitle => _translate('storeFormReviewMissingTitle');
  String get storeFormReviewReady => _translate('storeFormReviewReady');
  String storeFormReviewEditField(String field) =>
      _translate('storeFormReviewEditField').replaceAll('{field}', field);
  String get storeFormSubTypeSavedLater => _translate('storeFormSubTypeSavedLater');
  String get storeFormFinishLaterNote => _translate('storeFormFinishLaterNote');
  String get storeSubTypeLabel => _translate('storeSubTypeLabel');
  String get storeSubTypeNote => _translate('storeSubTypeNote');
  String get storeSubTypeNotSavedYet => _translate('storeSubTypeNotSavedYet');
  String get storeSubTypeSaveFailed => _translate('storeSubTypeSaveFailed');
  String get categoryPageType => _translate('categoryPageType');
  String get categoryPageAllTypes => _translate('categoryPageAllTypes');
  String get storeAddToOrder => _translate('storeAddToOrder');
  String get storeAddedToOrder => _translate('storeAddedToOrder');
  String storeAddItemLabel(String item) =>
      _translate('storeAddItemLabel').replaceAll('{item}', item);
  String storeItemInOrderLabel(String item) =>
      _translate('storeItemInOrderLabel').replaceAll('{item}', item);
  String get storeOrderTitle => _translate('storeOrderTitle');
  String dashboardSellingUnits(int count, String formattedCount) =>
      _countPhrase('dashboardSellingUnits', count, formattedCount);
  String get navMyBusiness => _translate('navMyBusiness');
  String get navBackToShopping => _translate('navBackToShopping');
  String get navOwnerPosts => _translate('navOwnerPosts');
  String get navCollapse => _translate('navCollapse');
  String get navExpand => _translate('navExpand');
  String get orderPageNotFoundTitle => _translate('orderPageNotFoundTitle');
  String get orderPageNotFoundBody => _translate('orderPageNotFoundBody');
  String get ownerPostsTitle => _translate('ownerPostsTitle');
  String get ownerPostsIntro => _translate('ownerPostsIntro');
  String get ownerPostsTabPosts => _translate('ownerPostsTabPosts');
  String get ownerPostsTabChat => _translate('ownerPostsTabChat');
  String get ownerPostsYours => _translate('ownerPostsYours');
  String get ownerPostsEmptyTitle => _translate('ownerPostsEmptyTitle');
  String get ownerPostsEmptyBody => _translate('ownerPostsEmptyBody');
  String get ownerPostsChatIntro => _translate('ownerPostsChatIntro');
  String get ownerPostsChatEmpty => _translate('ownerPostsChatEmpty');
  String get ownerPostsChatEmptyBody => _translate('ownerPostsChatEmptyBody');
  String get ownerPostsChatEmptyCta => _translate('ownerPostsChatEmptyCta');
  String get dashboardSellingTitle => _translate('dashboardSellingTitle');
  String get dashboardSellingNote => _translate('dashboardSellingNote');
  String get dashboardSellingEmptyTitle => _translate('dashboardSellingEmptyTitle');
  String get dashboardSellingEmptyBody => _translate('dashboardSellingEmptyBody');
  String get dashboardSellingNoItems => _translate('dashboardSellingNoItems');
  String get dashboardSellingRevenueNote => _translate('dashboardSellingRevenueNote');
  String get categoryPageArea => _translate('categoryPageArea');
  String get categoryPageAllAreas => _translate('categoryPageAllAreas');
  String get nearMeOpenNowEmptyShowAll => _translate('nearMeOpenNowEmptyShowAll');
  String nearMeCategoryEmpty(String category) =>
      _translate('nearMeCategoryEmpty').replaceAll('{category}', category);
  String get nearMeCategoryEmptyShowAll => _translate('nearMeCategoryEmptyShowAll');
  String get homeFeedTitle => _translate('homeFeedTitle');
  String get homeFeedVideo => _translate('homeFeedVideo');
  String get homeTagline => _translate('homeTagline');
  String get homeIdeaLine => _translate('homeIdeaLine');
  String get homeHowEarnedLink => _translate('homeHowEarnedLink');
  String get homeNearTitle => _translate('homeNearTitle');
  String get homeNearPromptTitle => _translate('homeNearPromptTitle');
  String get homeNearPromptBody => _translate('homeNearPromptBody');
  String get homeDoTitle => _translate('homeDoTitle');
  String get homeDoCompareTitle => _translate('homeDoCompareTitle');
  String get homeDoCompareLine => _translate('homeDoCompareLine');
  String get homeDoOrderTitle => _translate('homeDoOrderTitle');
  String get homeDoOrderLine => _translate('homeDoOrderLine');
  String get homeDoChatTitle => _translate('homeDoChatTitle');
  String get homeDoChatLine => _translate('homeDoChatLine');
  String get homeOrderBannerTitle => _translate('homeOrderBannerTitle');
  String homeOrderBannerStatus(String business, String status) =>
      _translate('homeOrderBannerStatus').replaceAll('{business}', business).replaceAll('{status}', status);
  String get homeOrderBannerCta => _translate('homeOrderBannerCta');
  String get homeOrderBannerCtaMany => _translate('homeOrderBannerCtaMany');
  String get navDiscover => _translate('navDiscover');
  String get ownerNavPage => _translate('ownerNavPage');
  String get ownerNavOffer => _translate('ownerNavOffer');
  String get ownerNavInsights => _translate('ownerNavInsights');
  String get earnedTitle => _translate('earnedTitle');
  String get earnedAnswer => _translate('earnedAnswer');
  String get earnedStepsTitle => _translate('earnedStepsTitle');
  String get earnedStep1Title => _translate('earnedStep1Title');
  String get earnedStep1Body => _translate('earnedStep1Body');
  String get earnedStep2Title => _translate('earnedStep2Title');
  String get earnedOneReview => _translate('earnedOneReview');
  String get earnedStep3Title => _translate('earnedStep3Title');
  String get earnedStep4Title => _translate('earnedStep4Title');
  String get earnedStep4Body => _translate('earnedStep4Body');
  String get earnedStep5Title => _translate('earnedStep5Title');
  String get earnedStep5Body => _translate('earnedStep5Body');
  String get earnedSeeExample => _translate('earnedSeeExample');
  String get earnedExampleA => _translate('earnedExampleA');
  String get earnedExampleB => _translate('earnedExampleB');
  String get earnedExampleSameRating => _translate('earnedExampleSameRating');
  String get earnedExampleReviews => _translate('earnedExampleReviews');
  String get earnedExampleOneReview => _translate('earnedExampleOneReview');
  String get earnedExampleManyReviews => _translate('earnedExampleManyReviews');
  String get earnedExampleLess => _translate('earnedExampleLess');
  String get earnedExampleMore => _translate('earnedExampleMore');
  String get earnedExampleCaption => _translate('earnedExampleCaption');
  String get earnedForWeight => _translate('earnedForWeight');
  String get earnedNotCountTitle => _translate('earnedNotCountTitle');
  String get earnedNotCountAds => _translate('earnedNotCountAds');
  String get earnedNotCountPayment => _translate('earnedNotCountPayment');
  String get earnedNotCountPrice => _translate('earnedNotCountPrice');
  String get earnedNotCountDistance => _translate('earnedNotCountDistance');
  String get earnedNotCountOrders => _translate('earnedNotCountOrders');
  String get earnedNotCountFollowers => _translate('earnedNotCountFollowers');
  String get earnedNotCountEngagement => _translate('earnedNotCountEngagement');
  String earnedForTitle(String business) =>
      _translate('earnedForTitle').replaceAll('{business}', business);
  String earnedRankIn(int n, String cat) =>
      _translate('earnedRankIn').replaceAll('{n}', n.toString()).replaceAll('{cat}', cat);
  String earnedOpenBusiness(String business) =>
      _translate('earnedOpenBusiness').replaceAll('{business}', business);
  String get earnedMadeOf => _translate('earnedMadeOf');
  String get earnedFull => _translate('earnedFull');
  String get earnedBuilding => _translate('earnedBuilding');
  String get earnedScaleFew => _translate('earnedScaleFew');
  String get earnedScaleMany => _translate('earnedScaleMany');
  String get earnedFewTitle => _translate('earnedFewTitle');
  String get earnedFewBody => _translate('earnedFewBody');
  String get earnedForRecent => _translate('earnedForRecent');
  String get earnedActivityBonus => _translate('earnedActivityBonus');
  String get earnedRecentNote => _translate('earnedRecentNote');
  String get earnedForHelpful => _translate('earnedForHelpful');
  String get earnedHelpfulBonus => _translate('earnedHelpfulBonus');
  String get earnedHelpfulNote => _translate('earnedHelpfulNote');
  String get earnedReadReviews => _translate('earnedReadReviews');
  String get earnedGeneralLink => _translate('earnedGeneralLink');
  String get storeTabPosts => _translate('storeTabPosts');
  String get feedHowEarned => _translate('feedHowEarned');
  String get feedSeeWhatItOffers => _translate('feedSeeWhatItOffers');
  String get rankedGridEmptyTitle => _translate('rankedGridEmptyTitle');
  String get rankedGridEmptyBodyAll => _translate('rankedGridEmptyBodyAll');
  String get rankedGridEmptyBodyCategory =>
      _translate('rankedGridEmptyBodyCategory');
  String get rankedGridResetFilters => _translate('rankedGridResetFilters');
  String get rankedGridErrorTitle => _translate('rankedGridErrorTitle');
  String get rankedGridErrorBody => _translate('rankedGridErrorBody');
  String get rankedGridServiceType => _translate('rankedGridServiceType');
  String get rankedGridLocalBusiness => _translate('rankedGridLocalBusiness');
  String get rankedDeskGridScopeNote => _translate('rankedDeskGridScopeNote');
  String get arFixAImageUnavailable => _translate('arFixAImageUnavailable');
  String get arFixAOrderStatusReady => _translate('arFixAOrderStatusReady');

  String rankedRankHash(String rank) =>
      _translate('rankedRankHash').replaceAll('{rank}', rank);

  // Screen 2i — onboarding, role selection.
  String get roleWhichSideTitle => _translate('roleWhichSideTitle');
  String get roleSwitchLaterBody => _translate('roleSwitchLaterBody');
  String get roleRunStoreTitle => _translate('roleRunStoreTitle');
  String get roleRunStoreBody => _translate('roleRunStoreBody');
  String get roleShopTitle => _translate('roleShopTitle');
  String get roleShopBody => _translate('roleShopBody');
  String get roleContinueLabel => _translate('roleContinueLabel');
  String get roleChooseOneHint => _translate('roleChooseOneHint');
  String get roleContinueAsShopper => _translate('roleContinueAsShopper');
  String get roleContinueAsStore => _translate('roleContinueAsStore');
  String get roleNextForShopper => _translate('roleNextForShopper');
  String get roleNextForStore => _translate('roleNextForStore');
  String get rolePreparingTitle => _translate('rolePreparingTitle');
  String get rolePreparingBody => _translate('rolePreparingBody');
  String get roleVerifyFailedTitle => _translate('roleVerifyFailedTitle');
  String get roleVerifyFailedBody => _translate('roleVerifyFailedBody');
  String get roleWelcomeBackTitle => _translate('roleWelcomeBackTitle');
  String get roleWelcomeBackBody => _translate('roleWelcomeBackBody');
  String get roleSaveFailedTitle => _translate('roleSaveFailedTitle');

  // Screen 4h — onboarding, role selection, desktop.
  String get roleValueHeadline => _translate('roleValueHeadline');
  String get roleValueBody => _translate('roleValueBody');
  String get roleValueReviewsLabel => _translate('roleValueReviewsLabel');
  String get roleValueRtlLabel => _translate('roleValueRtlLabel');
  String get roleStoreGetsRank => _translate('roleStoreGetsRank');
  String get roleStoreGetsOrders => _translate('roleStoreGetsOrders');
  String get roleShopGetsBoard => _translate('roleShopGetsBoard');
  String get roleShopGetsNearby => _translate('roleShopGetsNearby');

  // The customer profile step (lib/Widgets/Froms/user_profile_form.dart).
  String get customerSetupTitle => _translate('customerSetupTitle');
  String get customerSetupSubtitle => _translate('customerSetupSubtitle');
  String get customerSetupPhotoChange => _translate('customerSetupPhotoChange');
  String get customerSetupPhotoNote => _translate('customerSetupPhotoNote');
  String get customerSetupPhotoFailed => _translate('customerSetupPhotoFailed');
  String get customerSetupNameRequired =>
      _translate('customerSetupNameRequired');
  String get customerSetupPhoneNote => _translate('customerSetupPhoneNote');
  String get customerSetupCityNote => _translate('customerSetupCityNote');
  String get customerSetupCategoriesTitle =>
      _translate('customerSetupCategoriesTitle');
  String get customerSetupCategoriesNote =>
      _translate('customerSetupCategoriesNote');
  String get customerSetupCta => _translate('customerSetupCta');
  String get customerSetupSaving => _translate('customerSetupSaving');
  String get customerSetupUploading => _translate('customerSetupUploading');
  String get customerSetupSaved => _translate('customerSetupSaved');
  String get customerSetupSaveFailedTitle =>
      _translate('customerSetupSaveFailedTitle');
  String get customerSetupUnconfirmed =>
      _translate('customerSetupUnconfirmed');
  String get customerSetupSwitchLink => _translate('customerSetupSwitchLink');
  String get customerSetupSwitchTitle => _translate('customerSetupSwitchTitle');
  String get customerSetupSwitchBody => _translate('customerSetupSwitchBody');
  String get customerSetupSwitchConfirm =>
      _translate('customerSetupSwitchConfirm');
  String get customerSetupSwitchFailed =>
      _translate('customerSetupSwitchFailed');
  String get customerSetupSwitched => _translate('customerSetupSwitched');
  String get customerSetupSettingsTitle =>
      _translate('customerSetupSettingsTitle');
  String get customerSetupSettingsSubtitle =>
      _translate('customerSetupSettingsSubtitle');

  String rankedInCity(String city) =>
      _translate('rankedInCity').replaceAll('{city}', city);

  String rankedTopCount(String count) =>
      _translate('rankedTopCount').replaceAll('{count}', count);

  String rankedReviewCount(int count, String formattedCount) =>
      _countPhrase('rankedReviewCount', count, formattedCount);

  String rankedKmAway(String km) =>
      _translate('rankedKmAway').replaceAll('{km}', km);

  // ── Screen 1e — Near me, map-first ────────────────────────────────────────

  String get nearMeSearchHint => _translate('nearMeSearchHint');
  String get nearMeSheetEyebrow => _translate('nearMeSheetEyebrow');
  String get nearMeLeaderLegend => _translate('nearMeLeaderLegend');
  String get nearMeNoDistances => _translate('nearMeNoDistances');
  String get nearMeNoMappedStores => _translate('nearMeNoMappedStores');

  // Screen 4e — Near me, desktop.
  String get nearMeSortBestRanked => _translate('nearMeSortBestRanked');
  String get nearMeOpenStore => _translate('nearMeOpenStore');
  String get nearMeDirections => _translate('nearMeDirections');
  String get nearMeZoomIn => _translate('nearMeZoomIn');
  String get nearMeZoomOut => _translate('nearMeZoomOut');

  String nearMeStoreCount(int count, String formattedCount) =>
      _countPhrase('nearMeStoreCount', count, formattedCount);

  // Screens 9b / 8f — Near me by distance, and without a location.
  String get nearMeV2SearchShops => _translate('nearMeV2SearchShops');
  String get nearMeV2SearchHint => _translate('nearMeV2SearchHint');
  String get nearMeV2CloseSearch => _translate('nearMeV2CloseSearch');
  String get nearMeV2ChangeLocation => _translate('nearMeV2ChangeLocation');
  String get nearMeV2FullMap => _translate('nearMeV2FullMap');
  String get nearMeV2BackToList => _translate('nearMeV2BackToList');
  String get nearMeV2HideMap => _translate('nearMeV2HideMap');
  String get nearMeV2ShowMap => _translate('nearMeV2ShowMap');
  String get nearMeV2MapUnavailable => _translate('nearMeV2MapUnavailable');
  String get nearMeV2NoHours => _translate('nearMeV2NoHours');
  String get nearMeV2Go => _translate('nearMeV2Go');
  String get nearMeV2UnitMetres => _translate('nearMeV2UnitMetres');
  String get nearMeV2UnitKilometres => _translate('nearMeV2UnitKilometres');
  String get nearMeV2NoNameMatch => _translate('nearMeV2NoNameMatch');
  String get nearMeV2PermissionHeadline =>
      _translate('nearMeV2PermissionHeadline');
  String get nearMeV2ReasonDistanceTitle =>
      _translate('nearMeV2ReasonDistanceTitle');
  String get nearMeV2ReasonDistanceBody =>
      _translate('nearMeV2ReasonDistanceBody');
  String get nearMeV2ReasonFeeTitle => _translate('nearMeV2ReasonFeeTitle');
  String get nearMeV2ReasonFeeBody => _translate('nearMeV2ReasonFeeBody');
  String get nearMeV2ReasonSharedTitle =>
      _translate('nearMeV2ReasonSharedTitle');
  String get nearMeV2ReasonSharedBody => _translate('nearMeV2ReasonSharedBody');
  String get nearMeV2UseMyLocation => _translate('nearMeV2UseMyLocation');
  String get nearMeV2TypeAddress => _translate('nearMeV2TypeAddress');
  String get nearMeV2LocationDenied => _translate('nearMeV2LocationDenied');
  String get nearMeV2LocationServicesOff =>
      _translate('nearMeV2LocationServicesOff');
  String get nearMeV2LocationFailed => _translate('nearMeV2LocationFailed');
  String get nearMeV2FallbackEyebrow => _translate('nearMeV2FallbackEyebrow');
  String get nearMeV2NoDistance => _translate('nearMeV2NoDistance');
  String get nearMeV2AddressTitle => _translate('nearMeV2AddressTitle');
  String get nearMeV2AddressHint => _translate('nearMeV2AddressHint');
  String get nearMeV2AddressFind => _translate('nearMeV2AddressFind');

  String nearMeV2ShopCount(int count, String formattedCount) =>
      _countPhrase('nearMeV2ShopCount', count, formattedCount);

  String nearMeV2FromArea(String area) =>
      _translate('nearMeV2FromArea').replaceAll('{area}', area);

  /// The owner's hours are inserted untouched.
  String nearMeV2HoursAsWritten(String hours) =>
      _translate('nearMeV2HoursAsWritten').replaceAll('{hours}', hours);

  String nearMeV2GoTo(String name) =>
      _translate('nearMeV2GoTo').replaceAll('{name}', name);

  String nearMeV2MetresSpoken(String count) =>
      _translate('nearMeV2MetresSpoken').replaceAll('{count}', count);

  String nearMeV2KilometresSpoken(String count) =>
      _translate('nearMeV2KilometresSpoken').replaceAll('{count}', count);

  // ── Screen 2b — Store profile ─────────────────────────────────────────────

  String get storeRankEyebrow => _translate('storeRankEyebrow');
  String get storeScoreEyebrow => _translate('storeScoreEyebrow');
  String get storeDistanceEyebrow => _translate('storeDistanceEyebrow');
  String get storeRankedOverallLive => _translate('storeRankedOverallLive');
  String get storeServiceDelivery => _translate('storeServiceDelivery');
  String get storeServiceInStore => _translate('storeServiceInStore');
  String get storeChatAction => _translate('storeChatAction');
  String get storeKmUnit => _translate('storeKmUnit');
  String get storeChatUnavailable => _translate('storeChatUnavailable');
  String get storeProfileMissingTitle => _translate('storeProfileMissingTitle');
  String get storeProfileMissingBody => _translate('storeProfileMissingBody');

  // Screen 4b — Store profile, desktop.
  String get storeChatWithStore => _translate('storeChatWithStore');
  String get storeAllCategories => _translate('storeAllCategories');
  String get storeScoreTileLabel => _translate('storeScoreTileLabel');

  // Screen 1c — Search (products and stores, never mixed).
  String get searchSplitHint => _translate('searchSplitHint');
  String get searchClearQuery => _translate('searchClearQuery');
  String get searchSegmentProducts => _translate('searchSegmentProducts');
  String get searchSegmentStores => _translate('searchSegmentStores');

  /// Both counts are pre-formatted by the caller: the numerals stay Western
  /// while the words around them follow the locale.
  String searchCountsSummary(String products, String stores) =>
      _translate('searchCountsSummary')
          .replaceAll('{products}', products)
          .replaceAll('{stores}', stores);
  String get searchOrderBestRanked => _translate('searchOrderBestRanked');
  String get searchOrderNewest => _translate('searchOrderNewest');
  String get searchOrderPriceLowHigh => _translate('searchOrderPriceLowHigh');
  String get searchOrderPriceHighLow => _translate('searchOrderPriceHighLow');
  String get searchOrderTooltip => _translate('searchOrderTooltip');
  String get searchFilterPrice => _translate('searchFilterPrice');
  String get searchFilterCategory => _translate('searchFilterCategory');
  String get searchFilterLocation => _translate('searchFilterLocation');
  String searchPriceUnder(String max) =>
      _translate('searchPriceUnder').replaceAll('{max}', max);
  String searchPriceBetween(String min, String max) =>
      _translate('searchPriceBetween')
          .replaceAll('{min}', min)
          .replaceAll('{max}', max);
  String searchClearFilter(String filter) =>
      _translate('searchClearFilter').replaceAll('{filter}', filter);
  String get searchPromotedEyebrow => _translate('searchPromotedEyebrow');

  /// The rank numeral is *not* part of this string. It is a plate — Western
  /// digits at weight 900 in both languages — and embedding "#1" inside an
  /// Arabic sentence hands its placement to the bidi algorithm. The caller
  /// renders the numeral itself; this supplies only the words beside it.
  String searchPromotedRankInCategory(String category) =>
      _translate('searchPromotedRankInCategory')
          .replaceAll('{category}', category);
  String get searchPromotedRankOverall =>
      _translate('searchPromotedRankOverall');
  String get searchOpenStore => _translate('searchOpenStore');

  /// [count] selects the form; [formattedCount] is the numeral to print, so
  /// the caller decides whether it follows the locale's digits.
  String searchStoreMatches(int count, String formattedCount) =>
      _countPhrase('searchStoreMatches', count, formattedCount);

  String get searchStoreMatchedByName => _translate('searchStoreMatchedByName');
  String get searchStoreUnranked => _translate('searchStoreUnranked');
  String get searchNoProductsTitle => _translate('searchNoProductsTitle');
  String get searchNoProductsBody => _translate('searchNoProductsBody');
  String get searchNoStoresTitle => _translate('searchNoStoresTitle');
  String get searchNoStoresBody => _translate('searchNoStoresBody');
  String get searchNothingTitle => _translate('searchNothingTitle');
  String get searchNothingBody => _translate('searchNothingBody');
  String get searchResultsUnavailable => _translate('searchResultsUnavailable');
  String get searchAddToCartFailed => _translate('searchAddToCartFailed');
  String get searchAddToCartPending => _translate('searchAddToCartPending');

  // Screen 3b — the desktop filter rail.
  String get searchFiltersTitle => _translate('searchFiltersTitle');
  String get searchFiltersClearAll => _translate('searchFiltersClearAll');
  String get searchFilterPriceEgp => _translate('searchFilterPriceEgp');
  String get searchFilterService => _translate('searchFilterService');
  String get searchServiceDeliveryOnly =>
      _translate('searchServiceDeliveryOnly');
  String get searchLocationAll => _translate('searchLocationAll');
  String get searchFilterStanding => _translate('searchFilterStanding');
  String get searchStandingTopTen => _translate('searchStandingTopTen');
  String get searchStandingUnavailable =>
      _translate('searchStandingUnavailable');
  String searchQueryHeading(String query) =>
      _translate('searchQueryHeading').replaceAll('{query}', query);
  String get searchAllResultsHeading => _translate('searchAllResultsHeading');

  // Search 9a.
  /// "{count} items". [formattedCount] is inserted as given, so the caller
  /// owns the digits (Western, with a "+" when the query hit its ceiling).
  String searchGridItems(int count, String formattedCount) =>
      _countPhrase('searchGridItems', count, formattedCount);

  String searchGridStores(int count, String formattedCount) =>
      _countPhrase('searchGridStores', count, formattedCount);

  /// The Ranked page's "Every store" count. Its own keys, so Ranked's wording
  /// can change without touching Search's.
  String rankedGridStoreCount(int count, String formattedCount) =>
      _countPhrase('rankedGridStoreCount', count, formattedCount);

  /// A counted noun, from `<base>One` / `<base>Other` plus, in Arabic only,
  /// `<base>Two` (dual, no numeral), `<base>Few` (3–10, plural) and
  /// `<base>Many` (11–99, accusative singular). Bands follow the last two
  /// digits, as CLDR does, so 103 takes Few and 111 takes Many; 0, 100–102
  /// take the singular Other. A missing Arabic form falls back to Other.
  /// English (and any other language) sees only One/Other, as before.
  String _countPhrase(String base, int count, String formattedCount) {
    if (count == 1) return _translate('${base}One');
    if (deviceLanguage == 'ar') {
      final form = _arabicCountForm(count);
      if (form != null) {
        final phrase = _translate('$base$form');
        if (phrase.isNotEmpty) {
          return phrase.replaceAll('{count}', formattedCount);
        }
      }
    }
    return _translate('${base}Other').replaceAll('{count}', formattedCount);
  }

  /// `Two`, `Few`, `Many`, or null for the singular Other (0 and 100–102).
  static String? _arabicCountForm(int count) {
    final n = count.abs();
    if (n == 2) return 'Two';
    final lastTwo = n % 100;
    if (lastTwo >= 3 && lastTwo <= 10) return 'Few';
    if (lastTwo >= 11 && lastTwo <= 99) return 'Many';
    return null;
  }

  String get searchGridSortTitle => _translate('searchGridSortTitle');
  String get searchGridSortCheapest => _translate('searchGridSortCheapest');
  String get searchGridSortMostExpensive =>
      _translate('searchGridSortMostExpensive');
  String get searchGridSortClosest => _translate('searchGridSortClosest');
  String searchGridNothingMatched(String query) =>
      _translate('searchGridNothingMatched').replaceAll('{query}', query);
  String get searchGridNothingBody => _translate('searchGridNothingBody');
  String get searchGridClearFilters => _translate('searchGridClearFilters');
  String get searchGridOfflineTitle => _translate('searchGridOfflineTitle');
  String get searchGridTryAgain => _translate('searchGridTryAgain');

  String storeRankedInLive(String category) =>
      _translate('storeRankedInLive').replaceAll('{category}', category);

  /// Month-over-month rank movement, spelled out for assistive technology.
  /// [formattedCount] follows the locale's digits; the badge beside it keeps
  /// Western numerals, as the spec requires of every rank numeral.
  String storeMovedThisMonth(int delta, String formattedCount) {
    return _translate(
      delta > 0 ? 'storeMovedUpThisMonth' : 'storeMovedDownThisMonth',
    ).replaceAll('{count}', formattedCount);
  }

  // ── Screen 1d — Product detail ────────────────────────────────────────────

  String get productReviewsTile => _translate('productReviewsTile');
  String get productFromYou => _translate('productFromYou');
  String get productStoreCityTile => _translate('productStoreCityTile');
  String get productBuyNow => _translate('productBuyNow');

  // Screen 4a — product detail, desktop.
  String get productMoreFromStore => _translate('productMoreFromStore');

  /// "All 34 products". The Arabic puts the count in brackets after the noun,
  /// which sidesteps the dual and the 3–10 plural rather than getting either
  /// wrong. The link only renders with two or more products, so there is no
  /// singular case.
  String productAllProductsCount(String formattedCount) =>
      _translate('productAllProductsCount')
          .replaceAll('{count}', formattedCount);
  String get productInStock => _translate('productInStock');
  String get productInStorePickup => _translate('productInStorePickup');
  String get productNoDescription => _translate('productNoDescription');
  String get productLinkCopied => _translate('productLinkCopied');
  String get productSignInToSave => _translate('productSignInToSave');
  String get productMissingTitle => _translate('productMissingTitle');
  String get productMissingBody => _translate('productMissingBody');
  // ── Screen 2g — You ───────────────────────────────────────────────────────

  String get youEditAction => _translate('youEditAction');
  String get youAddYourName => _translate('youAddYourName');
  String get youFavouritesLabel => _translate('youFavouritesLabel');
  String get youReviewsTitle => _translate('youReviewsTitle');
  String get youReviewsEmptyTitle => _translate('youReviewsEmptyTitle');
  String get youReviewsEmptyBody => _translate('youReviewsEmptyBody');
  String get youSwitchToBusiness => _translate('youSwitchToBusiness');
  String get youSignOutConfirmTitle => _translate('youSignOutConfirmTitle');
  String get youSignOutConfirmBody => _translate('youSignOutConfirmBody');
  String get youLoadFailedTitle => _translate('youLoadFailedTitle');
  String get youLoadFailedBody => _translate('youLoadFailedBody');

  // ── Screen 2h — Business dashboard ────────────────────────────────────────

  String get dashboardModeEyebrow => _translate('dashboardModeEyebrow');
  String get dashboardSwitchToShopping =>
      _translate('dashboardSwitchToShopping');
  String get dashboardYourStore => _translate('dashboardYourStore');
  String get dashboardRankEyebrow => _translate('dashboardRankEyebrow');
  String get dashboardRankedOverall => _translate('dashboardRankedOverall');
  String get dashboardScoreEyebrow => _translate('dashboardScoreEyebrow');
  String get dashboardOutOfFive => _translate('dashboardOutOfFive');
  String get dashboardOrdersEyebrow => _translate('dashboardOrdersEyebrow');
  String get dashboardToday => _translate('dashboardToday');
  String get dashboardClimbTitleUnranked =>
      _translate('dashboardClimbTitleUnranked');
  String get dashboardRatingWeightTerm =>
      _translate('dashboardRatingWeightTerm');
  String get dashboardFreshnessTerm => _translate('dashboardFreshnessTerm');
  String get dashboardHelpfulnessTerm => _translate('dashboardHelpfulnessTerm');
  String get dashboardOfWord => _translate('dashboardOfWord');
  String get dashboardGainNone => _translate('dashboardGainNone');
  String get dashboardNoReviewsBody => _translate('dashboardNoReviewsBody');
  String get dashboardRunTheStore => _translate('dashboardRunTheStore');
  String get dashboardAddProduct => _translate('dashboardAddProduct');
  String get dashboardNewPost => _translate('dashboardNewPost');
  String get dashboardAnalytics => _translate('dashboardAnalytics');
  String get dashboardEditProfile => _translate('dashboardEditProfile');
  String get dashboardTables => _translate('dashboardTables');
  String get dashboardUnavailableTitle =>
      _translate('dashboardUnavailableTitle');
  String get dashboardUnavailableBody => _translate('dashboardUnavailableBody');

  String dashboardRankedIn(String category) =>
      _translate('dashboardRankedIn').replaceAll('{category}', category);

  /// [rank] arrives already formatted in Western digits — the spec keeps every
  /// rank numeral Latin in both languages, so this must not re-format it.
  String dashboardClimbTitle(String rank) =>
      _translate('dashboardClimbTitle').replaceAll('{rank}', rank);

  /// [count] follows the locale's digits (it reads as prose); [score] does not
  /// (it is the same numeral the SCORE tile shows).
  String dashboardRatingWeightNote(String count, String score) =>
      _translate('dashboardRatingWeightNote')
          .replaceAll('{count}', count)
          .replaceAll('{score}', score);

  /// The bonus and its ceiling, spelled out for assistive technology — the
  /// visual form is a numeral, a word and a numeral in three different styles.
  String dashboardOfCap(String value, String cap) => _translate('dashboardOfCap')
      .replaceAll('{value}', value)
      .replaceAll('{cap}', cap);

  String dashboardGainRatingWeight(String count) =>
      _translate('dashboardGainRatingWeight').replaceAll('{count}', count);
  String dashboardGainHelpfulness(String count) =>
      _translate('dashboardGainHelpfulness').replaceAll('{count}', count);
  String dashboardGainFreshness(String count) =>
      _translate('dashboardGainFreshness').replaceAll('{count}', count);

  String dashboardOpenOrders(String count) =>
      _translate('dashboardOpenOrders').replaceAll('{count}', count);

  // ── Screen 3c — Business dashboard, desktop ───────────────────────────────

  String get dashboardOverview => _translate('dashboardOverview');
  String get dashboardRankLive => _translate('dashboardRankLive');
  String get dashboardOrdersTodayEyebrow =>
      _translate('dashboardOrdersTodayEyebrow');
  String get dashboardQueueClear => _translate('dashboardQueueClear');
  String get dashboardLiveBreakdown => _translate('dashboardLiveBreakdown');
  String get dashboardFullStrength => _translate('dashboardFullStrength');
  String get dashboardOpenOrdersTitle => _translate('dashboardOpenOrdersTitle');
  String get dashboardNoOpenOrders => _translate('dashboardNoOpenOrders');
  String get dashboardOrdersUnavailable =>
      _translate('dashboardOrdersUnavailable');
  String get dashboardAccept => _translate('dashboardAccept');
  String get dashboardAcceptFailed => _translate('dashboardAcceptFailed');
  String get dashboardGoodsOnly => _translate('dashboardGoodsOnly');
  String get dashboardNewestReview => _translate('dashboardNewestReview');

  /// Orders not yet settled, across every day — the queue beside the tile.
  /// [count] follows the locale's digits; it is prose.
  String dashboardOpenInQueue(String count) =>
      _translate('dashboardOpenInQueue').replaceAll('{count}', count);

  /// The board the rank was read from, and how many stores are on it. The
  /// caller picks the variant from the board the rank *came* from, never from
  /// the store's own category — a global rank over a category count would be
  /// two different claims glued together.
  String dashboardOfStoresIn(String count, String category) =>
      _translate('dashboardOfStoresIn')
          .replaceAll('{count}', count)
          .replaceAll('{category}', category);
  String dashboardOfStoresOverall(String count) =>
      _translate('dashboardOfStoresOverall').replaceAll('{count}', count);

  String dashboardRatingWeightMaxed(String count) =>
      _translate('dashboardRatingWeightMaxed').replaceAll('{count}', count);

  /// The four tile subtitles. Each carries an explicit zero, one and many
  /// form: this file has no plural machinery, and "1 items" is the kind of
  /// detail the redesign exists to stop shipping. [formattedCount] follows the
  /// locale's digits — these are prose, not rank numerals.
  ///
  /// The twelve keys are spelled out rather than assembled from a prefix. A
  /// key built by interpolation is invisible to the grep that checks a string
  /// appears three times — en map, ar map, getter — and that grep is the only
  /// thing standing between this file and another silently English-only
  /// entry. `_translate` returns '' for a missing key, not null, so nothing
  /// else would catch it.
  String youSavedCount(int count, String formattedCount) => _countForm(
        count,
        formattedCount,
        none: _translate('youSavedNone'),
        one: _translate('youSavedOne'),
        many: _translate('youSavedMany'),
      );

  String youOrdersActiveCount(int count, String formattedCount) => _countForm(
        count,
        formattedCount,
        none: _translate('youOrdersActiveNone'),
        one: _translate('youOrdersActiveOne'),
        many: _translate('youOrdersActiveMany'),
      );

  String youCartCount(int count, String formattedCount) => _countForm(
        count,
        formattedCount,
        none: _translate('youCartNone'),
        one: _translate('youCartOne'),
        many: _translate('youCartMany'),
      );

  String youChatsCount(int count, String formattedCount) => _countForm(
        count,
        formattedCount,
        none: _translate('youChatsNone'),
        one: _translate('youChatsOne'),
        many: _translate('youChatsMany'),
      );

  // ── Screen 2f, Orders ───────────────────────────────────────────────────

  /// Already in both maps — the getter was the missing third edit, which is
  /// the bug AGENT_BRIEF §6 exists to stop. `orders.status` defaults to
  /// `'pending'` in the schema, so screen 2f needs to be able to say it.
  String get pending => _translate('pending');

  String get ordersTabActive => _translate('ordersTabActive');
  String get ordersTabCompleted => _translate('ordersTabCompleted');
  String get ordersStatusPreparing => _translate('ordersStatusPreparing');
  String get ordersStatusOnTheWay => _translate('ordersStatusOnTheWay');
  String get ordersStagePlaced => _translate('ordersStagePlaced');
  String get ordersStagePickedUp => _translate('ordersStagePickedUp');
  String get ordersActiveEmptyTitle => _translate('ordersActiveEmptyTitle');
  String get ordersActiveEmptyBody => _translate('ordersActiveEmptyBody');
  String get ordersCompletedEmptyTitle =>
      _translate('ordersCompletedEmptyTitle');
  String get ordersCompletedEmptyBody => _translate('ordersCompletedEmptyBody');
  String get ordersDetailsTitle => _translate('ordersDetailsTitle');
  String get ordersReferenceLabel => _translate('ordersReferenceLabel');
  String get ordersPaymentLabel => _translate('ordersPaymentLabel');
  String get ordersNoTimelineForCancelled =>
      _translate('ordersNoTimelineForCancelled');
  String get ordersNoTimelineForClosed =>
      _translate('ordersNoTimelineForClosed');
  String get ordersStatusRefunded => _translate('ordersStatusRefunded');
  String get ordersStatusReturned => _translate('ordersStatusReturned');
  String get ordersProductUnavailable =>
      _translate('ordersProductUnavailable');
  String get ordersTotalIncludesDelivery =>
      _translate('ordersTotalIncludesDelivery');

  /// "4.2 km" — the straight-line distance a recorded delivery fee was priced
  /// on, under the fee it explains. The figure is passed in already formatted
  /// in Western digits, as every price on these screens is.
  String ordersDeliveryDistance(String formattedKm) =>
      _translate('ordersDeliveryDistance').replaceAll('{km}', formattedKm);

  // ── Screen 4f, Account on desktop ──────────────────────────────────────
  String get accountBusinessCaption => _translate('accountBusinessCaption');

  /// "2 items" under a store's name on an order card.
  ///
  /// No zero form: an order with no items is not an order, and the card drops
  /// the clause instead of saying "0 items" — see `orders_data.dart`. The two
  /// keys are spelled out for the same reason the 2g counts are: a key built
  /// by interpolation is invisible to the grep that checks each string appears
  /// three times.
  String ordersItemsCount(int count, String formattedCount) => count == 1
      ? _translate('ordersItemsOne')
      : _translate('ordersItemsMany').replaceAll('{count}', formattedCount);

  String _countForm(
    int count,
    String formattedCount, {
    required String none,
    required String one,
    required String many,
  }) {
    if (count <= 0) return none;
    if (count == 1) return one;
    return many.replaceAll('{count}', formattedCount);
  }

  /// "6 reviews" / "One review" — the subject of [youReviewsImpact].
  String youReviewsWritten(int count, String formattedCount) => count == 1
      ? _translate('youReviewsOneWritten')
      : _translate('youReviewsManyWritten')
          .replaceAll('{count}', formattedCount);

  /// What those reviews did. The helpful clause is dropped rather than
  /// rendered as a zero: "0 shoppers found them helpful" reads as a verdict on
  /// the writer, and the sentence's claim is about what counted toward rank.
  String youReviewsImpact(
    String writtenPhrase,
    int helpfulCount,
    String formattedHelpful,
  ) {
    if (helpfulCount <= 0) {
      return _translate('youReviewsBodyNoHelpful')
          .replaceAll('{reviews}', writtenPhrase);
    }
    return _translate('youReviewsBody')
        .replaceAll('{reviews}', writtenPhrase)
        .replaceAll('{helpful}', formattedHelpful);
  }

  // ── Screen 2e — cart & checkout ───────────────────────────────────────────
  //
  // Spelled out one getter per key, for the same reason the You counts above
  // are: a key assembled by interpolation is invisible to the grep that checks
  // every string appears three times — 'en' map, 'ar' map, getter — and
  // `_translate` returns '' rather than null for a key that is missing from
  // one of them.

  String get checkoutLineDelivery => _translate('checkoutLineDelivery');
  String get checkoutLinePickup => _translate('checkoutLinePickup');
  String get checkoutStepContact => _translate('checkoutStepContact');
  String get checkoutStepPayment => _translate('checkoutStepPayment');
  String get checkoutAddressHint => _translate('checkoutAddressHint');
  String get checkoutFeeByDistance => _translate('checkoutFeeByDistance');
  String get checkoutFeeNeedsAddress => _translate('checkoutFeeNeedsAddress');
  String get checkoutFeeNoStoreLocation =>
      _translate('checkoutFeeNoStoreLocation');
  String get checkoutFeePending => _translate('checkoutFeePending');
  String get checkoutCashOnly => _translate('checkoutCashOnly');
  String get checkoutSubtotal => _translate('checkoutSubtotal');
  String get checkoutTotalNotFinal => _translate('checkoutTotalNotFinal');
  String get checkoutCourierNote => _translate('checkoutCourierNote');
  String get checkoutPlaceOrder => _translate('checkoutPlaceOrder');
  String get checkoutEmptyTitle => _translate('checkoutEmptyTitle');
  String get checkoutEmptyBody => _translate('checkoutEmptyBody');
  String get checkoutLoadFailedBody => _translate('checkoutLoadFailedBody');
  String get checkoutOrderPlacedBodyNoNumber =>
      _translate('checkoutOrderPlacedBodyNoNumber');

  /// "2 items" beside the Checkout title. Prose, so [formattedCount] carries
  /// the locale's own digits — unlike the prices below it, which stay Western.
  String checkoutItemCount(int count, String formattedCount) => _countForm(
        count,
        formattedCount,
        none: _translate('checkoutItemsNone'),
        one: _translate('checkoutItemsOne'),
        many: _translate('checkoutItemsMany'),
      );

  /// "× 2" beside a unit price. The multiplier and its digit are Western in
  /// both languages, because they belong to the price line.
  String checkoutLineQuantity(String formattedCount) =>
      _translate('checkoutLineQuantity').replaceAll('{count}', formattedCount);

  /// "2.3 km, straight line" — the Haversine distance the fee came from, said
  /// to be a straight line because it is one.
  String checkoutFeeStraightLine(String formattedKm) =>
      _translate('checkoutFeeStraightLine').replaceAll('{km}', formattedKm);

  /// The same distance, when it was measured from the device's own location
  /// rather than from a typed address. Said so because after "Use my
  /// location" the shopper may type a different street, and the fee should
  /// not pass for a price to that street.
  String checkoutFeeFromCurrentLocation(String formattedKm) =>
      _translate('checkoutFeeFromCurrentLocation')
          .replaceAll('{km}', formattedKm);

  // Why delivery cannot be priced yet. Each names a different cause because
  // each calls for a different action — see `DeliveryLocationIssue` in
  // `lib/providers/delivery_fee.dart`.
  String get checkoutFeeLocating => _translate('checkoutFeeLocating');
  String get checkoutAddressNotFound => _translate('checkoutAddressNotFound');
  String get checkoutAddressLookupUnavailable =>
      _translate('checkoutAddressLookupUnavailable');
  String get checkoutAddressLookupFailed =>
      _translate('checkoutAddressLookupFailed');
  String get checkoutLocationFoundTypeStreet =>
      _translate('checkoutLocationFoundTypeStreet');
  String get checkoutLocationDenied => _translate('checkoutLocationDenied');
  String get checkoutLocationServicesOff =>
      _translate('checkoutLocationServicesOff');

  /// The confirmation. Carries the order number and nothing about money: the
  /// `orders` row holds the item subtotal alone, and the delivery fee the
  /// shopper also pays is settled with the courier.
  String checkoutOrderPlacedBody(String orderNumber) =>
      _translate('checkoutOrderPlacedBody')
          .replaceAll('{number}', orderNumber);

  // ── Screen 4c — Checkout on desktop ───────────────────────────────────────

  /// "2 items from Store name". [items] is an already-formed
  /// [checkoutItemCount]. One store, because `marketplace_checkout` refuses a
  /// cart spanning two — the spec's "two stores" heading cannot occur.
  String checkoutDesktopHeading(String items, String store) =>
      _translate('checkoutDesktopHeading')
          .replaceAll('{items}', items)
          .replaceAll('{store}', store);

  String get checkoutSplitAllDelivery => _translate('checkoutSplitAllDelivery');
  String get checkoutSplitAllPickup => _translate('checkoutSplitAllPickup');

  /// [delivery] and [pickup] are already-formed [checkoutItemCount]s.
  String checkoutSplitMixed(String delivery, String pickup) =>
      _translate('checkoutSplitMixed')
          .replaceAll('{delivery}', delivery)
          .replaceAll('{pickup}', pickup);

  /// "Subtotal, 2 items". [items] is an already-formed [checkoutItemCount].
  String checkoutSubtotalItems(String items) =>
      _translate('checkoutSubtotalItems').replaceAll('{items}', items);

  String get checkoutPlacedNote => _translate('checkoutPlacedNote');

  // ── The cart, the step before 2e ──────────────────────────────────────────
  //
  // Five getters, because the cart reuses 2e's words everywhere it can: the
  // subtotal label, the empty state, the load failure and the action are all
  // already written. These five are the sentences 2e never has to say.

  /// Why the figure on the cart is a subtotal and not a total. The fee is
  /// priced at checkout from the shopper's address (`checkoutMoneyProvider`),
  /// so the cart cannot know it and does not guess.
  String get cartGoodsOnlyNote => _translate('cartGoodsOnlyNote');

  /// Shown only if `cart_repository` blocks a line without saying why. In
  /// practice it always says why and this never renders; it replaces a
  /// hard-coded English sentence that used to sit in the cart page.
  String get cartBlockedGeneric => _translate('cartBlockedGeneric');

  /// A failed quantity write. States that nothing changed, because nothing
  /// did — the row is re-read from the stream either way.
  String get cartQuantityFailed => _translate('cartQuantityFailed');

  /// The stepper's two controls, for screen readers and tooltips. "Add one" /
  /// "Remove one" rather than "+" / "−", which read as nothing aloud.
  String get cartIncreaseQuantity => _translate('cartIncreaseQuantity');
  String get cartDecreaseQuantity => _translate('cartDecreaseQuantity');

  // ── Screen 2c — Reviews ───────────────────────────────────────────────────

  String get reviewHelpfulAction => _translate('reviewHelpfulAction');
  String get reviewHelpfulLiftsRank => _translate('reviewHelpfulLiftsRank');
  String get reviewsFreshnessBonusEarned =>
      _translate('reviewsFreshnessBonusEarned');
  String get reviewsBeTheFirst => _translate('reviewsBeTheFirst');
  String get reviewsSortMostHelpful => _translate('reviewsSortMostHelpful');
  String get reviewsSortLowestRated => _translate('reviewsSortLowestRated');
  String get reviewsSortTooltip => _translate('reviewsSortTooltip');

  /// The ranking's freshness window. [formattedCount] follows the locale's
  /// digits — it is prose, not a rank numeral.
  String reviewsInLastThirtyDays(String formattedCount) =>
      _translate('reviewsInLastThirtyDays')
          .replaceAll('{count}', formattedCount);

  /// Spoken for a breakdown bar, whose visual form is terser than its claim.
  String reviewsStarBreakdown(String stars, String formattedCount) =>
      _translate('reviewsStarBreakdown')
          .replaceAll('{stars}', stars)
          .replaceAll('{count}', formattedCount);

  /// Spoken for a mention chip, which otherwise reads as two loose numbers.
  String reviewsMentionedIn(String phrase, String formattedCount) =>
      _translate('reviewsMentionedIn')
          .replaceAll('{phrase}', phrase)
          .replaceAll('{count}', formattedCount);

  // Screen 4g — Store reviews, desktop.
  String get reviewsWhatPeopleMention =>
      _translate('reviewsWhatPeopleMention');
  String get reviewsMentionsNote => _translate('reviewsMentionsNote');
  String get reviewReply => _translate('reviewReply');
  String get reviewReplyEdit => _translate('reviewReplyEdit');
  String get reviewReplyDelete => _translate('reviewReplyDelete');
  String get reviewReplyHint => _translate('reviewReplyHint');
  String get reviewReplySend => _translate('reviewReplySend');
  String get reviewReplyFromBusiness => _translate('reviewReplyFromBusiness');
  String get reviewReplyPublicNote => _translate('reviewReplyPublicNote');
  String get reviewReplySaveFailed => _translate('reviewReplySaveFailed');
  String get reviewReplyDeleted => _translate('reviewReplyDeleted');
  String get reviewOwnerCannotReview => _translate('reviewOwnerCannotReview');
  String get productManagerCafeNote => _translate('productManagerCafeNote');
  String get productAvailableToOrder => _translate('productAvailableToOrder');
  String get postPublish => _translate('postPublish');
  String get productFormAddButton => _translate('productFormAddButton');
  String get productPhotoLabel => _translate('productPhotoLabel');
  String get productDeleteAction => _translate('productDeleteAction');
  String get orderHandToCourier => _translate('orderHandToCourier');
  String get orderCourierTakesOver => _translate('orderCourierTakesOver');
  String get reviewsAllStars => _translate('reviewsAllStars');
  String get reviewsStarFilterTooltip =>
      _translate('reviewsStarFilterTooltip');

  // The store's fulfilment ladder — 3c's order queue and /OrderDetail.
  String get storeOrderUpdateStatus => _translate('storeOrderUpdateStatus');
  String get storeOrderMarkConfirmed => _translate('storeOrderMarkConfirmed');
  String get storeOrderMarkPreparing => _translate('storeOrderMarkPreparing');
  String get storeOrderMarkOutForDelivery =>
      _translate('storeOrderMarkOutForDelivery');
  String get storeOrderMarkDelivered => _translate('storeOrderMarkDelivered');
  String get storeOrderMarkCollected => _translate('storeOrderMarkCollected');
  String get storeOrderCancelAction => _translate('storeOrderCancelAction');
  String get storeOrderCancelTitle => _translate('storeOrderCancelTitle');
  String get storeOrderCancelBody => _translate('storeOrderCancelBody');
  String get storeOrderKeepOrder => _translate('storeOrderKeepOrder');
  String get storeOrderStatusUpdated => _translate('storeOrderStatusUpdated');
  String get storeOrderStatusFailed => _translate('storeOrderStatusFailed');
  String get storeOrderNoNextStep => _translate('storeOrderNoNextStep');
  String get orderGoodsSubtotal => _translate('orderGoodsSubtotal');
  String get orderGoodsOnlyNote => _translate('orderGoodsOnlyNote');
  String get dashboardInclDelivery => _translate('dashboardInclDelivery');

  // ── Messaging and notifications ─────────────────────────────────────────

  String get notificationsToday => _translate('notificationsToday');
  String get notificationsYesterday => _translate('notificationsYesterday');

  /// "3 unread" beside the Notifications title.
  ///
  /// Two spelled-out keys rather than one assembled by interpolation, for the
  /// reason [ordersItemsCount] gives: a key built at runtime is invisible to
  /// the grep that checks every string carries both languages. No zero form —
  /// an inbox with nothing unread says [notificationsAllReadNote] instead.
  String notificationsUnreadCount(int count, String formattedCount) =>
      _countPhrase('notificationsUnread', count, formattedCount);

  String get notificationsAllReadNote => _translate('notificationsAllReadNote');
  String get notificationsEmptyBody => _translate('notificationsEmptyBody');
  String get notificationsLoadFailed => _translate('notificationsLoadFailed');
  String get notificationsFilteredEmptyTitle =>
      _translate('notificationsFilteredEmptyTitle');
  String get notificationsFilteredEmptyBody =>
      _translate('notificationsFilteredEmptyBody');

  String notificationNewOrderTitle(String order) =>
      _translate('notificationNewOrderTitle').replaceAll('{order}', order);
  String notificationNewOrderBody(String customer, String amount) =>
      _translate('notificationNewOrderBody')
          .replaceAll('{customer}', customer)
          .replaceAll('{amount}', amount);
  String notificationNewMessageFrom(String name) =>
      _translate('notificationNewMessageFrom').replaceAll('{name}', name);
  String get notificationNewMessageTitle =>
      _translate('notificationNewMessageTitle');
  String get notificationNewMessageBody =>
      _translate('notificationNewMessageBody');
  String notificationOrderStatusTitle(String order) =>
      _translate('notificationOrderStatusTitle').replaceAll('{order}', order);
  String notificationOrderStatusBody(String status) =>
      _translate('notificationOrderStatusBody').replaceAll('{status}', status);
  String get notificationTestBody => _translate('notificationTestBody');

  String get chatMessagesTitle => _translate('chatMessagesTitle');
  String get chatNoMessagesYet => _translate('chatNoMessagesYet');
  String get chatPickConversation => _translate('chatPickConversation');
  String get chatPickConversationBody =>
      _translate('chatPickConversationBody');
  String get chatRoomUnavailable => _translate('chatRoomUnavailable');
  String get chatSendLabel => _translate('chatSendLabel');
  String get chatMessageNotSent => _translate('chatMessageNotSent');
  String get chatFavoriteStoreTooltip =>
      _translate('chatFavoriteStoreTooltip');
  String get chatLoadFailed => _translate('chatLoadFailed');
  String get chatThreadLoadFailed => _translate('chatThreadLoadFailed');

  // ── The merchant content forms ─────────────────────────────────────────────
  String get productFormTitle => _translate('productFormTitle');
  String get productFormSubtitle => _translate('productFormSubtitle');
  String get productSectionBasics => _translate('productSectionBasics');
  String get productSectionBasicsNote => _translate('productSectionBasicsNote');
  String get productSectionPricing => _translate('productSectionPricing');
  String get productSectionPricingNote =>
      _translate('productSectionPricingNote');
  String get productSectionCategory => _translate('productSectionCategory');
  String get productSectionCategoryNote =>
      _translate('productSectionCategoryNote');
  String get productSectionMedia => _translate('productSectionMedia');
  String get productSectionMediaNote => _translate('productSectionMediaNote');
  String get productSectionOffer => _translate('productSectionOffer');
  String get productSectionOfferNote => _translate('productSectionOfferNote');
  String get productStockLabel => _translate('productStockLabel');
  String get productStockNote => _translate('productStockNote');
  String get productNameHint => _translate('productNameHint');
  String get productOfferToggle => _translate('productOfferToggle');
  String get productOfferToggleNote => _translate('productOfferToggleNote');
  String get productOfferTextLabel => _translate('productOfferTextLabel');
  String get productOfferTextHint => _translate('productOfferTextHint');
  String get productCategoryLabel => _translate('productCategoryLabel');
  String get productCategoryMissing => _translate('productCategoryMissing');
  String get productCategoryNone => _translate('productCategoryNone');
  String get productCategoryAction => _translate('productCategoryAction');
  String get productFulfilmentLabel => _translate('productFulfilmentLabel');
  String get productFulfilmentDelivery =>
      _translate('productFulfilmentDelivery');
  String get productFulfilmentInStore => _translate('productFulfilmentInStore');
  String get productFulfilmentFromStore =>
      _translate('productFulfilmentFromStore');
  String get productMediaOptionalNote => _translate('productMediaOptionalNote');
  String get productSavingUpload => _translate('productSavingUpload');
  String get productSavingRecord => _translate('productSavingRecord');
  String get productManagerTitle => _translate('productManagerTitle');
  String get productManagerSubtitle => _translate('productManagerSubtitle');
  String get productManagerSearch => _translate('productManagerSearch');
  String get productManagerAll => _translate('productManagerAll');
  String get productManagerEmptyNote => _translate('productManagerEmptyNote');
  String get productEditorSubtitle => _translate('productEditorSubtitle');
  String get productEditorLivePreview => _translate('productEditorLivePreview');
  String get productEditorMediaOnFile => _translate('productEditorMediaOnFile');
  String get productChangesSaved => _translate('productChangesSaved');
  String get productSaveFailed => _translate('productSaveFailed');
  String get productDeleted => _translate('productDeleted');
  String get productDeleteFailed => _translate('productDeleteFailed');
  String get productMediaUploadFailed => _translate('productMediaUploadFailed');
  String get productNameRequired => _translate('productNameRequired');
  String get productPriceRequired => _translate('productPriceRequired');
  String get productStockRequired => _translate('productStockRequired');
  String get productStockSoldOut => _translate('productStockSoldOut');
  String get productStockUnits => _translate('productStockUnits');
  String get postComposeSubtitle => _translate('postComposeSubtitle');
  String get postSectionMedia => _translate('postSectionMedia');
  String get postSectionMediaNote => _translate('postSectionMediaNote');
  String get postSectionWords => _translate('postSectionWords');
  String get postSectionWordsNote => _translate('postSectionWordsNote');
  String get postMediaReadyPhoto => _translate('postMediaReadyPhoto');
  String get postMediaReadyVideo => _translate('postMediaReadyVideo');
  String get postMediaAdd => _translate('postMediaAdd');
  String get postMediaChange => _translate('postMediaChange');
  String get postPreviewNote => _translate('postPreviewNote');
  String get postUploading => _translate('postUploading');
  String get postPublishing => _translate('postPublishing');
  String get productTypesTitle => _translate('productTypesTitle');
  String get productTypesSubtitle => _translate('productTypesSubtitle');
  String get productTypesSection => _translate('productTypesSection');
  String get productTypesSectionNote => _translate('productTypesSectionNote');
  String get productTypesHintFirst => _translate('productTypesHintFirst');
  String get productTypesSaved => _translate('productTypesSaved');
  String get productTypesSaveFailed => _translate('productTypesSaveFailed');
  String get productGroupsAddLabel =>
      _translate('productGroupsAddLabel');
  String get productGroupsAddAction =>
      _translate('productGroupsAddAction');
  String productGroupsLimit(String max) =>
      _translate('productGroupsLimit').replaceAll('{max}', max);
  String get productGroupsNameLength =>
      _translate('productGroupsNameLength');
  String get productGroupsNameTaken =>
      _translate('productGroupsNameTaken');
  String get productGroupsRename =>
      _translate('productGroupsRename');
  String get productGroupsRenameNote =>
      _translate('productGroupsRenameNote');
  String get productGroupsMoveUp =>
      _translate('productGroupsMoveUp');
  String productGroupsDeleteTitle(String name) =>
      _translate('productGroupsDeleteTitle').replaceAll('{name}', name);
  String get productGroupsDeleteEmptyNote =>
      _translate('productGroupsDeleteEmptyNote');
  String productGroupsDeleteMoveNote(String items) =>
      _translate('productGroupsDeleteMoveNote').replaceAll('{items}', items);
  String get productGroupsMoveTo =>
      _translate('productGroupsMoveTo');
  String get productTypesNextStep => _translate('productTypesNextStep');
  String get productTypesModelDelivery =>
      _translate('productTypesModelDelivery');
  String get productTypesModelInStore => _translate('productTypesModelInStore');
  String get productTypesModelNote => _translate('productTypesModelNote');

  // ── The account satellites — favourites, settings, edit profile ──────────
  //
  // No spec page covers these three. Each key below is present in BOTH maps;
  // a missing 'ar' entry makes `_translate` return '' — a silent blank, never
  // an error — which is the bug this file has shipped before.

  String get favouritesUnavailable => _translate('favouritesUnavailable');
  String get favouritesUnavailableBody =>
      _translate('favouritesUnavailableBody');
  String get favouritesProductsEmptyBody =>
      _translate('favouritesProductsEmptyBody');
  String get favouritesBrowseProducts => _translate('favouritesBrowseProducts');
  String get favouritesStoresEmptyTitle =>
      _translate('favouritesStoresEmptyTitle');
  String get favouritesStoresEmptyBody =>
      _translate('favouritesStoresEmptyBody');
  String get favouritesBrowseStores => _translate('favouritesBrowseStores');
  String get favouritesSaveStore => _translate('favouritesSaveStore');
  String get favouritesRemoveStore => _translate('favouritesRemoveStore');
  String get settingsLanguageResetDone =>
      _translate('settingsLanguageResetDone');
  String get editProfileSaved => _translate('editProfileSaved');
  String get editProfileSaveFailed => _translate('editProfileSaveFailed');
  String get editProfilePhotoAction => _translate('editProfilePhotoAction');

  // ── POS table editor and table landing (lib/systems/edit_table_v2.dart,
  //    lib/systems/table_page_v2.dart) ──────────────────────────────────────
  String get tableEditorCreateTitle => _translate('tableEditorCreateTitle');
  String get tableEditorEditTitle => _translate('tableEditorEditTitle');
  String get tableEditorSubtitle => _translate('tableEditorSubtitle');
  String get tableEditorIdentitySection =>
      _translate('tableEditorIdentitySection');
  String get tableEditorIdentityNote => _translate('tableEditorIdentityNote');
  String get tableEditorPlacementSection =>
      _translate('tableEditorPlacementSection');
  String get tableEditorPlacementNote => _translate('tableEditorPlacementNote');
  String get tableStatusLabel => _translate('tableStatusLabel');
  String get tableStatusNote => _translate('tableStatusNote');
  String get tableNumberHint => _translate('tableNumberHint');
  String get tableNumberRequired => _translate('tableNumberRequired');
  String get tableCapacityHint => _translate('tableCapacityHint');
  String get tableLocationHint => _translate('tableLocationHint');
  String get tableNotesHint => _translate('tableNotesHint');
  String get tableCreateAction => _translate('tableCreateAction');
  String get tableUpdateAction => _translate('tableUpdateAction');
  String get tableCreatedSuccess => _translate('tableCreatedSuccess');
  String get tableUpdatedSuccess => _translate('tableUpdatedSuccess');
  String get tableUpdateFailed => _translate('tableUpdateFailed');
  String get tableDeleteTitle => _translate('tableDeleteTitle');
  String get tableDeleteBody => _translate('tableDeleteBody');
  String get tableDeletedSuccess => _translate('tableDeletedSuccess');
  String get tableDeleteFailed => _translate('tableDeleteFailed');
  String get tableQrSection => _translate('tableQrSection');
  String get tableQrNote => _translate('tableQrNote');
  String get tableQrHideAction => _translate('tableQrHideAction');
  String get tableQrScanCaption => _translate('tableQrScanCaption');
  String get tableQrUrlLabel => _translate('tableQrUrlLabel');
  String get tableQrDownloadAction => _translate('tableQrDownloadAction');
  String get tableQrDownloaded => _translate('tableQrDownloaded');
  String get tableQrDownloadFailed => _translate('tableQrDownloadFailed');
  String get tableQrSaveFailed => _translate('tableQrSaveFailed');
  String get tableQrShared => _translate('tableQrShared');
  String get tableQrShareFailed => _translate('tableQrShareFailed');
  String get tableQrLinkCopied => _translate('tableQrLinkCopied');
  String get tableQrLinkCopyFailed => _translate('tableQrLinkCopyFailed');
  String get tableGoToMenuAction => _translate('tableGoToMenuAction');
  String get tableNoCapacityRecorded => _translate('tableNoCapacityRecorded');
  String get tableEditorSaveFailed => _translate('tableEditorSaveFailed');

  String tableQrSavedTo(String path) =>
      _translate('tableQrSavedTo').replaceAll('{path}', path);

  String tableQrShareSubject(String number) =>
      _translate('tableQrShareSubject').replaceAll('{number}', number);

  String tableQrShareBody(String number, String url) =>
      _translate('tableQrShareBody')
          .replaceAll('{number}', number)
          .replaceAll('{url}', url);

  // ── The café floor (POS) ──────────────────────────────────────────────────
  // Getters for the block added to BOTH maps above. Keys carrying a {token}
  // are methods rather than getters, following `tableQrShareBody` — the
  // substitution convention this file already uses, not a second one.

  String get posFloorWallOn => _translate('posFloorWallOn');
  String get posFloorWallOff => _translate('posFloorWallOff');
  String get posFloorAddTable => _translate('posFloorAddTable');
  String get posFloorEmptyTitle => _translate('posFloorEmptyTitle');
  String get posFloorEmptyBody => _translate('posFloorEmptyBody');
  String get posFloorEmptyAction => _translate('posFloorEmptyAction');
  String get posFloorLoadFailed => _translate('posFloorLoadFailed');

  String posFloorTableNumber(String number) =>
      _translate('posFloorTableNumber').replaceAll('{number}', number);

  String get posFloorUnnumbered => _translate('posFloorUnnumbered');
  String get posFloorDeleteTitle => _translate('posFloorDeleteTitle');

  String posFloorDeleteBody(String number) =>
      _translate('posFloorDeleteBody').replaceAll('{number}', number);

  String posFloorDeleted(String number) =>
      _translate('posFloorDeleted').replaceAll('{number}', number);

  String get posFloorDeleteFailed => _translate('posFloorDeleteFailed');
  String get posFloorUrgentTitle => _translate('posFloorUrgentTitle');

  String posFloorWaiting(String minutes) =>
      _translate('posFloorWaiting').replaceAll('{minutes}', minutes);

  String get posFloorPriorityUrgent => _translate('posFloorPriorityUrgent');
  String get posFloorPriorityHigh => _translate('posFloorPriorityHigh');
  String get posFloorPriorityMedium => _translate('posFloorPriorityMedium');

  String posFloorActiveCount(String count) =>
      _translate('posFloorActiveCount').replaceAll('{count}', count);

  String get posFloorClearTable => _translate('posFloorClearTable');
  String get posFloorClearBody => _translate('posFloorClearBody');
  String get posFloorCleared => _translate('posFloorCleared');
  String get posFloorClearFailed => _translate('posFloorClearFailed');
  String get posFloorNoActiveBody => _translate('posFloorNoActiveBody');
  String get posFloorNoHistory => _translate('posFloorNoHistory');
  String get posFloorNoHistoryBody => _translate('posFloorNoHistoryBody');
  String get posFloorHistoryFailed => _translate('posFloorHistoryFailed');
  String get posFloorOrdersFailed => _translate('posFloorOrdersFailed');

  String posFloorOrderNumber(String id) =>
      _translate('posFloorOrderNumber').replaceAll('{id}', id);

  String get posFloorAssignWaiter => _translate('posFloorAssignWaiter');
  String get posFloorWaiterName => _translate('posFloorWaiterName');
  String get posFloorAssign => _translate('posFloorAssign');
  String get posFloorSplit => _translate('posFloorSplit');

  String posFloorSplitCreated(String id) =>
      _translate('posFloorSplitCreated').replaceAll('{id}', id);

  String get posFloorOrderDetails => _translate('posFloorOrderDetails');
  String get posFloorPlaced => _translate('posFloorPlaced');

  String posFloorStatusUpdated(String status) =>
      _translate('posFloorStatusUpdated').replaceAll('{status}', status);

  String get posFloorOrderCompleted => _translate('posFloorOrderCompleted');
  String get posFloorStatusFailed => _translate('posFloorStatusFailed');

  String posFloorSeatsCount(String count) =>
      _translate('posFloorSeatsCount').replaceAll('{count}', count);

  String get posWallTitle => _translate('posWallTitle');
  String get posWallNoStore => _translate('posWallNoStore');
  String get posWallNoStoreBody => _translate('posWallNoStoreBody');
  String get posWallBack => _translate('posWallBack');
  String get posWallCaughtUp => _translate('posWallCaughtUp');
  String get posWallNoItems => _translate('posWallNoItems');

  String posWallTableSummary(String orders, String items) =>
      _translate('posWallTableSummary')
          .replaceAll('{orders}', orders)
          .replaceAll('{items}', items);

  String get posWallClearTitle => _translate('posWallClearTitle');

  String posWallClearBody(String count) =>
      _translate('posWallClearBody').replaceAll('{count}', count);

  String posWallMarked(String count, String status) =>
      _translate('posWallMarked')
          .replaceAll('{count}', count)
          .replaceAll('{status}', status);

  String get posWallUpdateFailed => _translate('posWallUpdateFailed');
  String get posWallOrderStatus => _translate('posWallOrderStatus');

  String posWallOpenCount(String count) =>
      _translate('posWallOpenCount').replaceAll('{count}', count);

  String get posStatusPreparing => _translate('posStatusPreparing');
  String get posStatusReady => _translate('posStatusReady');
  String get posStatusCompleted => _translate('posStatusCompleted');
  String get posMarkComplete => _translate('posMarkComplete');
  String get posClear => _translate('posClear');
  String get posHistory => _translate('posHistory');
  String get posNoActiveOrders => _translate('posNoActiveOrders');
  String get posViewOrders => _translate('posViewOrders');

  // ── POS · in-store ordering (menu / table order / order) ─────────────────

  String get posMenuLinkInvalidTitle => _translate('posMenuLinkInvalidTitle');
  String get posMenuLinkInvalidBody => _translate('posMenuLinkInvalidBody');
  String get posMenuGoHome => _translate('posMenuGoHome');
  String get posMenuCategoryAll => _translate('posMenuCategoryAll');
  String get posMenuNoCategories => _translate('posMenuNoCategories');
  String get posMenuCategoriesUnavailable =>
      _translate('posMenuCategoriesUnavailable');
  String get posMenuEmptyTitle => _translate('posMenuEmptyTitle');
  String get posMenuEmptyBody => _translate('posMenuEmptyBody');
  String get posMenuLoadFailed => _translate('posMenuLoadFailed');
  String get posMenuThisRoundTitle => _translate('posMenuThisRoundTitle');
  String get posMenuThisRoundBody => _translate('posMenuThisRoundBody');
  String get posMenuThisRoundEmpty => _translate('posMenuThisRoundEmpty');
  String get posMenuReviewOrder => _translate('posMenuReviewOrder');
  String get posOpenOrder => _translate('posOpenOrder');
  String get posRoundTotal => _translate('posRoundTotal');

  String get posItemSignInRequired => _translate('posItemSignInRequired');
  String get posItemAddFailed => _translate('posItemAddFailed');

  String get posCartTitle => _translate('posCartTitle');
  String get posCartSignInTitle => _translate('posCartSignInTitle');
  String get posCartSignInBody => _translate('posCartSignInBody');
  String get posCartEmptyTitle => _translate('posCartEmptyTitle');
  String get posCartEmptyBody => _translate('posCartEmptyBody');
  String get posCartBrowseMenu => _translate('posCartBrowseMenu');
  String get posCartLoadFailed => _translate('posCartLoadFailed');
  String get posCartDineInAt => _translate('posCartDineInAt');
  String get posCartUpdateFailed => _translate('posCartUpdateFailed');
  String get posCartRemoveFailed => _translate('posCartRemoveFailed');
  String get posCartOrderTotal => _translate('posCartOrderTotal');
  String get posCartTotalNote => _translate('posCartTotalNote');
  String get posCartSendToKitchen => _translate('posCartSendToKitchen');
  String get posCartSendFailed => _translate('posCartSendFailed');
  String get posCartSendFailedSync => _translate('posCartSendFailedSync');
  String get posCartDetailsTitle => _translate('posCartDetailsTitle');
  String get posCartCustomerName => _translate('posCartCustomerName');
  String get posCartCustomerNameHint => _translate('posCartCustomerNameHint');
  String get posCartNotesHint => _translate('posCartNotesHint');
  String get posCartSend => _translate('posCartSend');
  String get posEatIn => _translate('posEatIn');

  String get posOrderNoIdBody => _translate('posOrderNoIdBody');
  String get posOrderGoneBody => _translate('posOrderGoneBody');
  String get posOrderDetailsHeading => _translate('posOrderDetailsHeading');
  String get posOrderItemsHeading => _translate('posOrderItemsHeading');
  String get posOrderNoLines => _translate('posOrderNoLines');
  String get posOrderCancelledBanner => _translate('posOrderCancelledBanner');
  String get posOrderBranch => _translate('posOrderBranch');
  String get posOrderType => _translate('posOrderType');
  String get posOrderWaiter => _translate('posOrderWaiter');
  String get posOrderOpenInMaps => _translate('posOrderOpenInMaps');
  String get posOrderMapsNoAddress => _translate('posOrderMapsNoAddress');
  String get posOrderMapsFailed => _translate('posOrderMapsFailed');
  String get posOrderItemsColumn => _translate('posOrderItemsColumn');
  String get posOrderRecordedTotal => _translate('posOrderRecordedTotal');
  String get posOrderTotalMismatch => _translate('posOrderTotalMismatch');
  String get posOrderStageSent => _translate('posOrderStageSent');
  String get posOrderStageReceived => _translate('posOrderStageReceived');
  String get posOrderStagePreparing => _translate('posOrderStagePreparing');
  String get posOrderStageReady => _translate('posOrderStageReady');
  String get posOrderStageCollected => _translate('posOrderStageCollected');
  String get posOrderOpenMenu => _translate('posOrderOpenMenu');
  String get posStatusPending => _translate('posStatusPending');
  String get posStatusReceived => _translate('posStatusReceived');

  /// "Flat White added" — the confirmation after a line is written.
  String posItemAdded(String itemName) {
    if (deviceLanguage == 'ar') {
      return 'تمت إضافة $itemName';
    }
    return '$itemName added';
  }

  /// "120 EGP each" — the unit price beside a multiplied line.
  ///
  /// [formattedPrice] must come from `latinPrice`, so the figure inside the
  /// sentence is written the same way as the figure on the line above it.
  String posCartEachPrice(String formattedPrice) {
    final currency = _translate('egp');
    if (deviceLanguage == 'ar') {
      return '$formattedPrice $currency للواحدة';
    }
    return '$formattedPrice $currency each';
  }

  /// "Order #1a2b3c4d sent to the kitchen."
  String posCartOrderSent(String orderNumber) {
    if (deviceLanguage == 'ar') {
      return 'تم إرسال الطلب #$orderNumber إلى المطبخ.';
    }
    return 'Order #$orderNumber sent to the kitchen.';
  }

  /// The submit button when this cart is attached to an order that exists.
  ///
  /// Was "Replace order", which was the truth until `createOrder` learned to
  /// merge a second round into the bill instead of overwriting it.
  String posCartAddToOrder(String orderNumber) {
    if (deviceLanguage == 'ar') {
      return 'أضف إلى الطلب #$orderNumber';
    }
    return 'Add to order #$orderNumber';
  }

  /// What sending will actually do to an order that already has lines on it.
  String posCartAddToOrderNote(String orderNumber) {
    if (deviceLanguage == 'ar') {
      return 'ستُضاف هذه الأصناف إلى الطلب #$orderNumber، والأصناف السابقة تبقى عليه.';
    }
    return 'These items are added to order #$orderNumber. What is already on '
        'it stays.';
  }

  /// "Placed Wed, Sep 12 · 4:05 PM".
  String posOrderPlacedAt(String stamp) {
    if (deviceLanguage == 'ar') {
      return 'تم الطلب $stamp';
    }
    return 'Placed $stamp';
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => ['en', 'ar'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
