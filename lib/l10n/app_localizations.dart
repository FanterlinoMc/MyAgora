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
      'welcomeTitle': 'Welcome to MyAgoraz',
      'welcomeSubtitle1': 'Discover. Compare. Order smarter.',
      'welcomeSubtitle2':
          'Find useful products faster, explore nearby stores, and shop with less friction.',
      'signInIntroBody':
          'Sign in to unlock discovery feeds, favorites, order history, and a profile that makes the app more useful every time you return.',
      'signInFeatureDiscover': 'Discover local finds',
      'signInFeatureSave': 'Save what matters',
      'signInFeatureCheckout': 'Checkout with less friction',
      'signInFooter':
          'One sign-in gives you your profile, orders, and personalized discovery across MyAgoraz.',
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
      'welcomeSignUp': 'Welcome to MyAgoraz',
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
          'Select the role that best describes your goals in Agora',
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
      'discoverStores': 'Agora Explore',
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
      'markAllAsRead': 'Mark All as Read',
      'unreadNotification': '1 unread notification',
      'unreadNotifications': '{count} unread notifications',
      'addSomeProductsToGetStarted': 'Add some products to get started!',
      'unreadNotificationCount':
          '{count} unread notification{count == 1 ? "" : "s"}',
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
      'welcomeToAgroa': 'Welcome to MyAgoraz',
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
      'shoppingFeed': 'Agora Market',
      // Was written when the feed was global and unfiltered. Following is real
      // as of 2026-09-08 (`store_follows`), but the *default* tab is still the
      // global feed, so the wording still describes what "For you" shows.
      'shoppingFeedGuidance':
          'The latest posts from local stores. Explore to discover more.',
      'exploreAction': 'Explore',
      'searchAction': 'Search',
      // Ã¢â€â‚¬Ã¢â€â‚¬ Feed, spec screen 2a Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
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
          'Follow a store and its posts land here. Nothing else changes Ã¢â‚¬â€ following is not the same as saving.',
      'followingFeedSignedOut':
          'Sign in to follow stores and give this tab something to show.',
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
      // The Â±0.05 is the real bound: SentimentService feeds
      // RealtimeRankingService.calculateRankingScore a modifier of exactly
      // +0.05 / 0 / -0.05. The copy states that rather than implying a verdict.
      'reviewToneNote':
          'At least 5 characters. Wording is read for tone in English and '
              'Arabic, and nudges the store\'s score by up to Â±0.05.',
      'likePost': 'Like',
      'unlikePost': 'Unlike',
      'sharePost': 'Share',
      'checkOutThisPost': 'Check out this store on MyAgoraz',
      'monthlyMovers': 'Monthly movers',
      'monthlyMoversSubtitle': 'Biggest rank changes since last month',
      // Shown for the first month after launch, and whenever a category has
      // too few stores for movement to mean anything. Explains *why* it is
      // empty Ã¢â‚¬â€ "no data" reads as broken.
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
      'switchToShopper': 'Switch to Shopper?',
      'switchToShopperDesc': 'This will update your account type to Customer.',
      'stay': 'Stay',
      'switch_text': 'Switch',
      'deleteProduct': 'Delete Product',
      'confirmDeleteProduct': 'Are you sure you want to delete this product?',
      'selectProductCategory': 'Add Product Category',
      'authError': 'Auth Error: {error}',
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
          'To receive important updates about your orders and messages, please enable notifications for MyAgoraz.',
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
      'agoraRatings': 'Agora Ratings',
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
      // Screen 1a Ã¢â‚¬â€ Ranked (hero storefront + ladder).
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
      // Screen 1e Ã¢â‚¬â€ Near me, map-first.
      'nearMeSearchHint': 'Search stores near you',
      'nearMeSheetEyebrow': 'Stores by rank',
      'nearMeStoreCountOne': '1 store',
      'nearMeStoreCountOther': '{count} stores',
      'nearMeLeaderLegend': 'The filled pin leads the ranking',
      'nearMeNoDistances': 'Turn on location to see distances',
      'nearMeNoMappedStores': 'No store here has map coordinates yet',
      // Screen 2i Ã¢â‚¬â€ onboarding, role selection.
      'roleWhichSideTitle': 'Which side of the market are you on?',
      'roleSwitchLaterBody':
          'You can switch later. This just decides what you see first.',
      'roleRunStoreTitle': 'I run a store',
      'roleRunStoreBody':
          'Get discovered through the ranking, post to the feed, and run orders end to end.',
      'roleShopTitle': "I'm here to shop",
      'roleShopBody':
          'See the live ranking of local stores, follow the ones you like, order delivery or pick up in store.',
      'roleContinueLabel': 'Continue',
      'roleChooseOneHint': 'Choose one to continue.',
      'roleContinueAsShopper': 'Continue as shopper',
      'roleContinueAsStore': 'Continue as store owner',
      'roleNextForShopper':
          'Next: your name, phone number, and a photo if you want one.',
      'roleNextForStore':
          'Next: your business name, where to find you, and opening hours.',
      'rolePreparingTitle': 'Preparing your account',
      'rolePreparingBody': 'Checking your saved role before we ask anything.',
      'roleVerifyFailedTitle': 'We could not check your account yet',
      'roleVerifyFailedBody':
          'Retry and we will fetch your profile again. Nothing has been saved.',
      'roleWelcomeBackTitle': 'Welcome back',
      'roleWelcomeBackBody': 'You already chose. Taking you there now.',
      'roleSaveFailedTitle': 'Could not save your choice',
      // Screen 2b Ã¢â‚¬â€ Store profile (cover, stat tiles, action pills, sections).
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
      // Screen 1d Ã¢â‚¬â€ Product detail (media, price, store standing, CTA dock).
      'productReviewsTile': 'Reviews',
      'productFromYou': 'From you',
      'productStoreCityTile': 'Store city',
      'productBuyNow': 'Buy now',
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
      // string everywhere Ã¢â‚¬â€ including on the live Settings page. The settings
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
      // Screen 2g Ã¢â‚¬â€ You (profile card, tile grid, reviews callout, settings).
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
          '{reviews} written Ã‚Â· {helpful} shoppers found them helpful, which counted toward those stores\' rank.',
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
      // Screen 1c Ã¢â‚¬â€ Search (products and stores, never mixed).
      'searchSplitHint': 'Search products and stores',
      'searchClearQuery': 'Clear search',
      'searchSegmentProducts': 'Products',
      'searchSegmentStores': 'Stores',
      'searchCountsSummary': '{products} products Ã‚Â· {stores} stores',
      'searchOrderBestRanked': 'Best ranked',
      'searchOrderNewest': 'Newest',
      'searchOrderPriceLowHigh': 'Price: low first',
      'searchOrderPriceHighLow': 'Price: high first',
      'searchOrderTooltip': 'Change order',
      'searchFilterPrice': 'Price',
      'searchFilterCategory': 'Category',
      'searchFilterLocation': 'Location',
      'searchPriceUnder': 'Under {max} EGP',
      'searchPriceBetween': '{min}Ã¢â‚¬â€œ{max} EGP',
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
      'searchAddToCartPending': 'Checking your sessionÃ¢â‚¬Â¦',
      // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 2f, Orders Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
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
      // Screen 2h Ã¢â‚¬â€ Business dashboard. The score formula as a growth tool.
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
          'Your {score} carries only part of its weight until nine reviews Ã¢â‚¬â€ {count} to go.',
      'dashboardFreshnessTerm': 'Recent-activity bonus',
      'dashboardHelpfulnessTerm': 'Helpful-review bonus',
      'dashboardOfWord': 'of',
      'dashboardOfCap': '{value} of {cap}',
      'dashboardGainRatingWeight':
          'Your biggest remaining gain is reviews. Nine is where a rating carries its full weight in the ranking, and you need {count} more.',
      'dashboardGainHelpfulness':
          'Your biggest remaining gain is reviews other shoppers mark helpful. Volume alone will not help Ã¢â‚¬â€ rating weight is already maxed at {count} reviews.',
      'dashboardGainFreshness':
          'Your biggest remaining gain is a review written recently. Volume alone will not help Ã¢â‚¬â€ rating weight is already maxed at {count} reviews.',
      'dashboardGainNone':
          'Every bonus in the formula is at its ceiling. From here the score moves only on a higher average rating.',
      'dashboardNoReviewsBody':
          'Nothing has been measured yet. Ranking starts with reviews, and nine is where a rating carries its full weight Ã¢â‚¬â€ that is the whole distance to competing.',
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
    },
    'ar': {
      'welcomeTitle': 'Ã˜Â£Ã™â€¡Ã™â€žÃ˜Â§Ã™â€¹ Ã˜Â¨Ã™Æ’ Ã™ÂÃ™Å  MyAgoraz',
      'welcomeSubtitle1': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â. Ã™â€šÃ˜Â§Ã˜Â±Ã™â€ . Ã˜Â§Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¨Ã˜Â°Ã™Æ’Ã˜Â§Ã˜Â¡ Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â±.',
      'welcomeSubtitle2':
          'Ã˜Â§Ã˜Â¹Ã˜Â«Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ™Å Ã˜Â¯Ã˜Â© Ã˜Â¨Ã˜Â³Ã˜Â±Ã˜Â¹Ã˜Â©Ã˜Å’ Ã™Ë†Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©Ã˜Å’ Ã™Ë†Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â¨Ã˜Â³Ã™â€¡Ã™Ë†Ã™â€žÃ˜Â© Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â±.',
      'signInIntroBody':
          'Ã˜Â³Ã˜Â¬Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ™ÂÃ˜ÂªÃ˜Â­ Ã™â€¦Ã™Ë†Ã˜Â¬Ã˜Â² Ã˜Â§Ã™â€žÃ˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã˜Â§Ã™Â Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â© Ã™Ë†Ã˜Â³Ã˜Â¬Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã™Ë†Ã™â€¦Ã™â€žÃ™Â Ã˜Â´Ã˜Â®Ã˜ÂµÃ™Å  Ã™Å Ã˜Â¬Ã˜Â¹Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â·Ã˜Â¨Ã™Å Ã™â€š Ã˜Â£Ã™Æ’Ã˜Â«Ã˜Â± Ã™ÂÃ˜Â§Ã˜Â¦Ã˜Â¯Ã˜Â© Ã™ÂÃ™Å  Ã™Æ’Ã™â€ž Ã™â€¦Ã˜Â±Ã˜Â© Ã˜ÂªÃ˜Â¹Ã™Ë†Ã˜Â¯ Ã™ÂÃ™Å Ã™â€¡Ã˜Â§.',
      'signInFeatureDiscover': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™Ë†Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©',
      'signInFeatureSave': 'Ã˜Â§Ã˜Â­Ã™ÂÃ˜Â¸ Ã™â€¦Ã˜Â§ Ã™Å Ã™â€¡Ã™â€¦Ã™Æ’',
      'signInFeatureCheckout': 'Ã˜Â§Ã˜Â¯Ã™ÂÃ˜Â¹ Ã˜Â¨Ã˜Â³Ã™â€¡Ã™Ë†Ã™â€žÃ˜Â© Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â±',
      'signInFooter':
          'Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯ Ã™Å Ã™â€¦Ã™â€ Ã˜Â­Ã™Æ’ Ã™â€¦Ã™â€žÃ™ÂÃ™Æ’ Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å  Ã™Ë†Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Æ’ Ã™Ë†Ã˜ÂªÃ˜Â¬Ã˜Â±Ã˜Â¨Ã˜Â© Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã˜Â§Ã™Â Ã™â€¦Ã˜Â®Ã˜ÂµÃ˜ÂµÃ˜Â© Ã˜Â¯Ã˜Â§Ã˜Â®Ã™â€ž MyAgoraz.',
      'openingGoogleSignIn': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã™ÂÃ˜ÂªÃ˜Â­ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã˜Â¹Ã˜Â¨Ã˜Â± Google...',
      'googleSignInOpenFailed':
          'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã™ÂÃ˜ÂªÃ˜Â­ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã˜Â¹Ã˜Â¨Ã˜Â± Google. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'customer': 'Ã˜Â¹Ã™â€¦Ã™Å Ã™â€ž',
      'customerDesc': 'Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€šÃ˜Å’ Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â±Ã™Ë†Ã˜Â¶Ã˜Å’ Ã™Ë†Ã˜Â§Ã˜Â¯Ã™ÂÃ˜Â¹ Ã˜Â¨Ã˜Â³Ã™â€¡Ã™Ë†Ã™â€žÃ˜Â©.',
      'storeOwner': 'Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'storeOwnerDesc':
          'Ã˜Â£Ã˜Â¶Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜ÂªÃ˜Å’ Ã˜Â£Ã˜Â¯Ã™ÂÃ˜Â± Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ˜Å’ Ã™Ë†Ã™Ë†Ã˜ÂµÃ™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â²Ã™Å Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¡.',
      'choose': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ™Å Ã˜Â§Ã˜Â±',
      'welcomeSignUp': 'Ã™â€¦Ã˜Â±Ã˜Â­Ã˜Â¨Ã™â€¹Ã˜Â§ Ã˜Â¨Ã™Æ’ Ã™ÂÃ™Å  MyAgoraz',
      'loginAsCustomer': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™Æ’Ã˜Â¹Ã™â€¦Ã™Å Ã™â€ž...',
      'loginAsStore': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™Æ’Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±...',
      'customerButton': 'Ã˜Â¹Ã™â€¦Ã™Å Ã™â€ž',
      'storeOwnerButton': 'Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'shopSmart': 'Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â¨Ã˜Â°Ã™Æ’Ã˜Â§Ã˜Â¡Ã˜Å’ Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â§Ã™â€¹',
      'signUpWithGoogle': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â¨Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã˜Â§Ã™â€¦ Ã˜Â¬Ã™Ë†Ã˜Â¬Ã™â€ž',
      'addProduct': 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'editProduct': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'productName': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦',
      'businessName': 'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'productDescription': 'Ã˜Â§Ã™â€žÃ™Ë†Ã˜ÂµÃ™Â',
      'enterDescription': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã™Ë†Ã˜ÂµÃ™Â Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'price': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±',
      'enterPrice': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±',
      'quantity': 'Ã˜Â§Ã™â€žÃ™Æ’Ã™â€¦Ã™Å Ã˜Â©',
      'enterQuantity': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â§Ã™â€žÃ™Æ’Ã™â€¦Ã™Å Ã˜Â©',
      'createOffer': 'Ã˜Â¥Ã™â€ Ã˜Â´Ã˜Â§Ã˜Â¡ Ã˜Â¹Ã˜Â±Ã˜Â¶',
      'offerDetails': 'Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â±Ã˜Â¶',
      'updateStore': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'imageUploadFailed': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂµÃ™Ë†Ã˜Â±Ã˜Â©. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'storeUpdatedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'noChangesToUpdate': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜ÂªÃ˜ÂºÃ™Å Ã™Å Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€žÃ™â€žÃ˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«.',
      'failedToUpdateProduct': 'Ã™ÂÃ˜Â´Ã™â€ž Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬: {error}',
      'incompleteProductData': 'Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™Æ’Ã˜ÂªÃ™â€¦Ã™â€žÃ˜Â©!',
      'missingFieldsLabel': 'Ã™â€¦Ã™ÂÃ™â€šÃ™Ë†Ã˜Â¯: {fields}',
      'saveProduct': 'Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'describeOfferHint': 'Ã˜ÂµÃ™Â Ã˜Â¹Ã˜Â±Ã˜Â¶Ã™Æ’ (Ã™â€¦Ã˜Â«Ã˜Â§Ã™â€ž: Ã˜Â®Ã˜ÂµÃ™â€¦ 20%)',
      'remove': 'Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â©',
      'productSavedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'visitStore': 'Ã˜Â²Ã™Å Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'addToCart': 'Ã˜Â£Ã˜Â¶Ã™Â Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©',
      'checkout': 'Ã˜Â§Ã™â€žÃ˜Â¯Ã™ÂÃ˜Â¹',
      'savingProduct': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬...',
      'fillFields': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã™â€¦Ã™â€žÃ˜Â¡ Ã˜Â¬Ã™â€¦Ã™Å Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â­Ã™â€šÃ™Ë†Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨Ã˜Â© Ã˜Â¨Ã˜Â´Ã™Æ’Ã™â€ž Ã˜ÂµÃ˜Â­Ã™Å Ã˜Â­',
      'businessPhone': 'Ã™â€¡Ã˜Â§Ã˜ÂªÃ™Â Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'enterPhone': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ™â€¡Ã˜Â§Ã˜ÂªÃ™Â',
      'businessAddress': 'Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'enterAddress': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'enter business details': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'enterbusinessdetails': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'city': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â©',
      'enterCity': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â©',
      'workingHours': 'Ã˜Â³Ã˜Â§Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'enterHours': 'Ã™â€¦Ã˜Â«Ã˜Â§Ã™â€ž: 9:00 Ã˜ÂµÃ˜Â¨Ã˜Â§Ã˜Â­Ã˜Â§Ã™â€¹ - 5:00 Ã™â€¦Ã˜Â³Ã˜Â§Ã˜Â¡Ã™â€¹',
      'webAddress': 'Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹',
      'enterWeb': 'https://example.com (Ã˜Â§Ã˜Â®Ã˜ÂªÃ™Å Ã˜Â§Ã˜Â±Ã™Å )',
      'more': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â²Ã™Å Ã˜Â¯',
      'categories': 'Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â§Ã˜Âª',
      'fashion': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â²Ã™Å Ã˜Â§Ã˜Â¡',
      'techStores': 'Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™â€ Ã™Å Ã˜Â©',
      'pets': 'Ã˜Â­Ã™Å Ã™Ë†Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â£Ã™â€žÃ™Å Ã™ÂÃ˜Â©',
      'cinema': 'Ã˜Â§Ã™â€žÃ˜Â³Ã™Å Ã™â€ Ã™â€¦Ã˜Â§',
      'hotAndNew': 'Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯ Ã™Ë†Ã˜Â±Ã˜Â§Ã˜Â¦Ã˜Â¬',
      'healthMedical': 'Ã˜Â§Ã™â€žÃ˜ÂµÃ˜Â­Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â¨',
      'homeRepair': 'Ã˜Â®Ã˜Â¯Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â²Ã™â€ž Ã™Ë†Ã˜Â§Ã™â€žÃ˜ÂµÃ™Å Ã˜Â§Ã™â€ Ã˜Â©',
      'hotelTravel': 'Ã˜Â§Ã™â€žÃ™ÂÃ™â€ Ã˜Â§Ã˜Â¯Ã™â€š Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â³Ã™ÂÃ˜Â±',
      'localFlavor': 'Ã˜Â§Ã™â€žÃ™â€ Ã™Æ’Ã™â€¡Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â©',
      'restaurant': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã˜Â§Ã˜Â¹Ã™â€¦',
      'eventPlanning': 'Ã˜ÂªÃ˜Â®Ã˜Â·Ã™Å Ã˜Â· Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â§Ã˜Â³Ã˜Â¨Ã˜Â§Ã˜Âª Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â¯Ã™â€¦Ã˜Â§Ã˜Âª',
      'orders': 'Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'myOrder': 'Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Å ',
      'cart': 'Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©',
      'favorite': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â©',
      'chats': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â§Ã˜Âª',
      'chatList': 'Ã™â€šÃ˜Â§Ã˜Â¦Ã™â€¦Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â§Ã˜Âª',
      'typeMessage': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â¨ Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€žÃ˜Â©...',
      'noMessages': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ . Ã˜Â§Ã˜Â¨Ã˜Â¯Ã˜Â£ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â©!',
      'recentActivity': 'Ã˜Â§Ã™â€žÃ™â€ Ã˜Â´Ã˜Â§Ã˜Â· Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â®Ã™Å Ã˜Â±',
      'about': 'Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'review': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª',
      'location': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹',
      'trackOrder': 'Ã˜ÂªÃ˜ÂªÃ˜Â¨Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'details': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž',
      'noStores': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â© Ã™ÂÃ™Å  Ã™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â©',
      'refresh': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«',
      'dismiss': 'Ã˜Â¥Ã˜ÂºÃ™â€žÃ˜Â§Ã™â€š',
      'error': 'Ã˜Â®Ã˜Â·Ã˜Â£',
      'errorLoading': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â§Ã˜Âª',
      'errorLoadingNotifications': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'myCart': 'Ã˜Â³Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â´Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â§Ã˜Âª',
      'storeName': 'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'currency': 'Ã˜Â¬.Ã™â€¦',
      'noImage': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜ÂµÃ™Ë†Ã˜Â±Ã˜Â©',
      'appTitle': 'Agroa',
      'searchHint': 'Ã˜Â§Ã˜Â¨Ã˜Â­Ã˜Â« Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©...',
      // near_me page specific
      'searchStoresHint': 'Ã˜Â§Ã˜Â¨Ã˜Â­Ã˜Â« Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™Ë†Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â§Ã˜Âª Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã˜Â§Ã™â€šÃ˜Â¹',
      'discoverStores': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã˜Â§Ã™Â Ã˜Â£Ã˜Â¬Ã™Ë†Ã˜Â±Ã˜Â§',
      'list': 'Ã™â€šÃ˜Â§Ã˜Â¦Ã™â€¦Ã˜Â©',
      'map': 'Ã˜Â®Ã˜Â±Ã™Å Ã˜Â·Ã˜Â©',
      'storesLabel': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'noStoresShort': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'noStoresMatchYourSearch': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜ÂªÃ˜Â·Ã˜Â§Ã˜Â¨Ã™â€š Ã˜Â¨Ã˜Â­Ã˜Â«Ã™Æ’',
      'locateMe': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹Ã™Å ',
      'storeProfile': 'Ã™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      // enhanced_feed specific
      'commentsComingSoon': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¹Ã™â€žÃ™Å Ã™â€šÃ˜Â§Ã˜Âª Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦Ã˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã™â€¹Ã˜Â§',
      'shareComingSoon': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â´Ã˜Â§Ã˜Â±Ã™Æ’Ã˜Â© Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦Ã˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã™â€¹Ã˜Â§',
      'liked': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¹Ã˜Â¬Ã˜Â§Ã˜Â¨!',
      'moreOptionsComingSoon': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â²Ã™Å Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â®Ã™Å Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦Ã˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã™â€¹Ã˜Â§',
      'youAreOffline': 'Ã˜Â£Ã™â€ Ã˜Âª Ã˜Â¨Ã˜Â¯Ã™Ë†Ã™â€  Ã˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž',
      'offlineConnectMessage': 'Ã˜Â§Ã˜ÂªÃ˜ÂµÃ™â€ž Ã˜Â¨Ã˜Â§Ã™â€žÃ˜Â¥Ã™â€ Ã˜ÂªÃ˜Â±Ã™â€ Ã˜Âª Ã™â€žÃ™â€¦Ã˜Â´Ã˜Â§Ã™â€¡Ã˜Â¯Ã˜Â© Ã˜Â§Ã™â€žÃ™ÂÃ™Å Ã˜Â¯Ã™Å Ã™Ë†Ã™â€¡Ã˜Â§Ã˜Âª',
      'retryConnection': 'Ã˜Â¥Ã˜Â¹Ã˜Â§Ã˜Â¯Ã˜Â© Ã™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž',
      'backToFeed': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™Ë†Ã˜Â¯Ã˜Â© Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã˜Â¬Ã˜Â²',
      'loadingOptimizedVideo': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™ÂÃ™Å Ã˜Â¯Ã™Å Ã™Ë† Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â³Ã™â€˜Ã™â€ ...',
      'videoFailedToPlay': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜ÂªÃ˜Â´Ã˜ÂºÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™ÂÃ™Å Ã˜Â¯Ã™Å Ã™Ë†',
      'originalAudio': 'Ã˜Â§Ã™â€žÃ˜ÂµÃ™Ë†Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â£Ã˜ÂµÃ™â€žÃ™Å ',
      'follow': 'Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â©',
      'searcProducthHint': 'Ã˜Â§Ã˜Â¨Ã˜Â­Ã˜Â« Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©...',
      'nearbyStores': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©',
      'storeDetails': 'Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'noStoresFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©',
      'noProductFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©',
      'errorOccurred': 'Ã˜Â­Ã˜Â¯Ã˜Â« Ã˜Â®Ã˜Â·Ã˜Â£',
      'tryAgain': 'Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€ž Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°',
      'loading': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž...',
      'distance': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â§Ã™ÂÃ˜Â©',
      'activeLife': 'Ã˜Â§Ã™â€žÃ˜Â­Ã™Å Ã˜Â§Ã˜Â© Ã˜Â§Ã™â€žÃ™â€ Ã˜Â´Ã˜Â·Ã˜Â©',
      'artEntertainment': 'Ã˜Â§Ã™â€žÃ™ÂÃ™â€  Ã™Ë†Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã™ÂÃ™Å Ã™â€¡',
      'beautySpas': 'Ã˜Â§Ã™â€žÃ˜Â¬Ã™â€¦Ã˜Â§Ã™â€ž Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂµÃ˜Â­Ã™Å Ã˜Â©',
      'favouredProducts': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â©',
      'favouredStores': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â©',
      'notifications': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'markAllAsRead': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã™Æ’Ã™â€ž Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡',
      'filters': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â´Ã˜Â­Ã˜Â§Ã˜Âª',
      'settings': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª',
      'notificationSettings': 'Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'notificationTypes': 'Ã˜Â£Ã™â€ Ã™Ë†Ã˜Â§Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'notificationPreferences': 'Ã˜ÂªÃ™ÂÃ˜Â¶Ã™Å Ã™â€žÃ˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'newOrdersSubtitle': 'Ã˜Â§Ã˜Â­Ã˜ÂµÃ™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â¹Ã™â€ Ã˜Â¯ Ã™â€šÃ™Å Ã˜Â§Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¡ Ã˜Â¨Ã™Ë†Ã˜Â¶Ã˜Â¹ Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â©',
      'newMessagesSubtitle': 'Ã˜Â§Ã˜Â­Ã˜ÂµÃ™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â¹Ã™â€ Ã˜Â¯ Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¡ Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž',
      'orderStatusUpdatesSubtitle': 'Ã˜Â§Ã˜Â­Ã˜ÂµÃ™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â¹Ã™â€ Ã˜Â¯ Ã˜ÂªÃ˜ÂºÃ™Å Ã™Å Ã˜Â± Ã˜Â­Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'dailySummarySubtitle': 'Ã˜Â§Ã˜Â­Ã˜ÂµÃ™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã™â€žÃ˜Â®Ã˜Âµ Ã™Å Ã™Ë†Ã™â€¦Ã™Å  Ã™â€žÃ™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž',
      'sound': 'Ã˜Â§Ã™â€žÃ˜ÂµÃ™Ë†Ã˜Âª',
      'soundSubtitle': 'Ã˜ÂªÃ˜Â´Ã˜ÂºÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂµÃ™Ë†Ã˜Âª Ã™â€žÃ™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'vibration': 'Ã˜Â§Ã™â€žÃ˜Â§Ã™â€¡Ã˜ÂªÃ˜Â²Ã˜Â§Ã˜Â²',
      'vibrationSubtitle': 'Ã˜Â§Ã™â€¡Ã˜ÂªÃ˜Â²Ã˜Â§Ã˜Â² Ã™â€žÃ™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'newOrderReceived': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ˜Â§Ã™â€¦ Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯',
      'newMessageFrom': 'Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â© Ã™â€¦Ã™â€  {senderName}',
      'orderStatusUpdated': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â­Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'dailySummaryTitle': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ˜Â®Ã˜Âµ Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦Ã™Å ',
      'orderNumber': 'Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ #{orderNumber}',
      'noOrdersYet': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'processing': 'Ã™â€šÃ™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¹Ã˜Â§Ã™â€žÃ˜Â¬Ã˜Â©',
      'shipped': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â­Ã™â€ ',
      'delivered': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      'cancelled': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡',
      'inStoreOrder': 'Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¯Ã˜Â§Ã˜Â®Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'orderInformationIsMissing': 'Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™Æ’Ã˜ÂªÃ™â€¦Ã™â€žÃ˜Â©.',
      'couldNotLoadThisOrder': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨.',
      'thisOrderIsNoLongerAvailable': 'Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ Ã™â€žÃ™â€¦ Ã™Å Ã˜Â¹Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â§Ã™â€¹.',
      'backToMenu': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™Ë†Ã˜Â¯Ã˜Â© Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã™Å Ã™Ë†',
      'addMoreItems': 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã˜Â£Ã˜ÂµÃ™â€ Ã˜Â§Ã™Â Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°',
      'tableLabel': 'Ã˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â©',
      'total': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å ',
      'invalidTable': 'Ã˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­Ã˜Â©',
      'invalidLink': 'Ã˜Â±Ã˜Â§Ã˜Â¨Ã˜Â· Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­',
      'missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain':
          'Ã™â€¦Ã˜Â¹Ã˜Â±Ã™â€˜Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â£Ã™Ë† Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™Ë†Ã˜Â¬Ã™Ë†Ã˜Â¯. Ã˜Â§Ã™â€¦Ã˜Â³Ã˜Â­ Ã˜Â±Ã™â€¦Ã˜Â² Ã˜Â§Ã™â€žÃ™â‚¬ QR Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'tableLoading': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â©...',
      'tableNotFound': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™Ë†Ã˜Â¬Ã™Ë†Ã˜Â¯Ã˜Â©',
      'thisTableMayHaveBeenRemovedOrTheLinkIsInvalid':
          'Ã™â€šÃ˜Â¯ Ã˜ÂªÃ™Æ’Ã™Ë†Ã™â€  Ã™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã˜Â£Ã˜Â²Ã™Å Ã™â€žÃ˜Âª Ã˜Â£Ã™Ë† Ã˜Â£Ã™â€  Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â§Ã˜Â¨Ã˜Â· Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­.',
      'connectionError': 'Ã™â€¦Ã˜Â´Ã™Æ’Ã™â€žÃ˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž',
      'unableToLoadTableInformationPleaseCheckYourConnection':
          'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â©. Ã˜ÂªÃ˜Â£Ã™Æ’Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž Ã™Ë†Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€ž Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'loadingMenu': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã™Å Ã™Ë†...',
      'goBack': 'Ã˜Â±Ã˜Â¬Ã™Ë†Ã˜Â¹',
      'welcomeToTable': 'Ã˜Â£Ã™â€¡Ã™â€žÃ˜Â§Ã™â€¹ Ã˜Â¨Ã™Æ’ Ã™ÂÃ™Å  Ã˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© {tableNumber}',
      'scanThisTablesQrCodeToOrder': 'Ã˜Â§Ã™â€¦Ã˜Â³Ã˜Â­ QR Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜Âµ Ã˜Â¨Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€žÃ˜Â¨Ã˜Â¯Ã˜Â¡ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'redirectingToMenu': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜ÂªÃ˜Â­Ã™Ë†Ã™Å Ã™â€žÃ™Æ’ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã™Å Ã™Ë†...',
      'pleaseWaitAMoment': 'Ã˜Â§Ã™â€ Ã˜ÂªÃ˜Â¸Ã˜Â± Ã™â€žÃ˜Â­Ã˜Â¸Ã˜Â©',
      'moreOptions': 'Ã˜Â®Ã™Å Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ™Å Ã˜Â©',
      'seats': 'Ã™â€¦Ã™â€šÃ˜Â§Ã˜Â¹Ã˜Â¯',
      'totalTables': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å ',
      'available': 'Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©',
      'occupied': 'Ã™â€¦Ã˜Â´Ã˜ÂºÃ™Ë†Ã™â€žÃ˜Â©',
      'reserved': 'Ã™â€¦Ã˜Â­Ã˜Â¬Ã™Ë†Ã˜Â²Ã˜Â©',
      'outOfOrder': 'Ã˜Â®Ã˜Â§Ã˜Â±Ã˜Â¬ Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â¯Ã™â€¦Ã˜Â©',
      'tableNumberLabel': 'Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â©',
      'capacity': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â©',
      'notes': 'Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â­Ã˜Â¸Ã˜Â§Ã˜Âª',
      'refineResults': 'Ã™ÂÃ™â€žÃ˜ÂªÃ˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ™â€ Ã˜ÂªÃ˜Â§Ã˜Â¦Ã˜Â¬',
      'errorLoadingCategories': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â§Ã˜Âª',
      'errorLoadingLocations': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â§Ã˜Â·Ã™â€š',
      'priceRange': 'Ã™â€ Ã˜Â·Ã˜Â§Ã™â€š Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±',
      'sortBy': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â­Ã˜Â³Ã˜Â¨',
      'newestFirst': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â­Ã˜Â¯Ã˜Â« Ã˜Â£Ã™Ë†Ã™â€žÃ˜Â§Ã™â€¹',
      'oldestFirst': 'Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ˜Â¯Ã™â€¦ Ã˜Â£Ã™Ë†Ã™â€žÃ˜Â§Ã™â€¹',
      'priceLowToHigh': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±: Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ™â€ž Ã™â€žÃ™â€žÃ˜Â£Ã˜Â¹Ã™â€žÃ™â€°',
      'priceHighToLow': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±: Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€žÃ™â€° Ã™â€žÃ™â€žÃ˜Â£Ã™â€šÃ™â€ž',
      'nameAToZ': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦: Ã˜Â£ Ã˜Â¥Ã™â€žÃ™â€° Ã™Å ',
      'nameZToA': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦: Ã™Å  Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â£',
      'discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed':
          'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â© Ã™â€¦Ã™â€¦Ã™Å Ã˜Â²Ã˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â© Ã™â€¦Ã™â€ Ã™Æ’. Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã™â€¦ Ã˜Â§Ã™â€žÃ™ÂÃ™â€žÃ˜Â§Ã˜ÂªÃ˜Â± Ã™â€žÃ™â€žÃ™Ë†Ã˜ÂµÃ™Ë†Ã™â€ž Ã™â€žÃ™â€žÃ™Å  Ã™Å Ã™â€ Ã˜Â§Ã˜Â³Ã˜Â¨Ã™Æ’ Ã˜Â£Ã˜Â³Ã˜Â±Ã˜Â¹.',
      'viewMap': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Å Ã˜Â·Ã˜Â©',
      'clearCartQuestion': 'Ã™â€¦Ã˜Â³Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©Ã˜Å¸',
      'clearCart': 'Ã™â€¦Ã˜Â³Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©',
      'clearCartConfirmationMessage':
          'Ã™â€¡Ã™â€ž Ã˜Â£Ã™â€ Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â£Ã™Æ’Ã˜Â¯ Ã˜Â£Ã™â€ Ã™Æ’ Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â¯ Ã˜Â­Ã˜Â°Ã™Â Ã˜Â§Ã™â€žÃ˜Â£Ã˜ÂµÃ™â€ Ã˜Â§Ã™Â Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©Ã˜Å¸ Ã™Å Ã™â€¦Ã™Æ’Ã™â€ Ã™Æ’ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â¯Ã˜Â¡ Ã™â€¦Ã™â€  Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯ Ã™Ë†Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã˜Â£Ã˜ÂµÃ™â€ Ã˜Â§Ã™Â Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'cartClearedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã™â€¦Ã˜Â³Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â© Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­',
      'logInOrSignUpToContinueToCheckout':
          'Ã˜Â³Ã˜Â¬Ã™â€˜Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã˜Â£Ã™Ë† Ã˜Â£Ã™â€ Ã˜Â´Ã˜Â¦ Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã˜Â§Ã™â€¹ Ã™â€žÃ™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¯Ã™ÂÃ˜Â¹.',
      'productMissingIdCannotBeAdded':
          'Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã™â€žÃ˜Â§ Ã™Å Ã˜Â­Ã˜ÂªÃ™Ë†Ã™Å  Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã˜Â¹Ã˜Â±Ã™Â Ã™Ë†Ã™â€žÃ˜Â§ Ã™Å Ã™â€¦Ã™Æ’Ã™â€  Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜ÂªÃ™â€¡.',
      'productAlreadyInCartMessage': 'Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã™â€¦Ã™Ë†Ã˜Â¬Ã™Ë†Ã˜Â¯ Ã˜Â¨Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¹Ã™â€ž Ã™ÂÃ™Å  Ã˜Â³Ã™â€žÃ˜ÂªÃ™Æ’.',
      'removeFromCart': 'Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©',
      'analyticsDashboard': 'Ã™â€žÃ™Ë†Ã˜Â­Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€žÃ™Å Ã™â€žÃ˜Â§Ã˜Âª',
      'storeIdNotFoundPleaseLogInAgain':
          'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã˜Â¹Ã˜Â±Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'completeSomeOrdersToSeeAnalytics': 'Ã˜Â£Ã™Æ’Ã™â€¦Ã™â€ž Ã˜Â¨Ã˜Â¹Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã™â€žÃ˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€žÃ™Å Ã™â€žÃ˜Â§Ã˜Âª',
      'errorLoadingAnalytics': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€žÃ™Å Ã™â€žÃ˜Â§Ã˜Âª',
      'todaysPerformance': 'Ã˜Â£Ã˜Â¯Ã˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦',
      'todayRevenue': 'Ã˜Â¥Ã™Å Ã˜Â±Ã˜Â§Ã˜Â¯ Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦',
      'todayOrders': 'Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦',
      'totalRevenueLabel': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å  Ã˜Â§Ã™â€žÃ˜Â¥Ã™Å Ã˜Â±Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª',
      'totalOrdersLabel': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å  Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'avgOrderValueLabel': 'Ã™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â· Ã™â€šÃ™Å Ã™â€¦Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'avgOrderTimeLabel': 'Ã™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â· Ã™Ë†Ã™â€šÃ˜Âª Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'peakHourLabel': 'Ã˜Â³Ã˜Â§Ã˜Â¹Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â°Ã˜Â±Ã™Ë†Ã˜Â©',
      'revenueOverview': 'Ã™â€ Ã˜Â¸Ã˜Â±Ã˜Â© Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¥Ã™Å Ã˜Â±Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª',
      'mostOrderedItems': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜ÂµÃ™â€ Ã˜Â§Ã™Â Ã˜Â§Ã™â€žÃ˜Â£Ã™Æ’Ã˜Â«Ã˜Â± Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã™â€¹',
      'ordersOverTime': 'Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â¨Ã™â€¦Ã˜Â±Ã™Ë†Ã˜Â± Ã˜Â§Ã™â€žÃ™Ë†Ã™â€šÃ˜Âª',
      'notAvailableShort': 'Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'from': 'Ã™â€¦Ã™â€ : {storeName}',
      'shoppingFeed': 'Ã˜Â³Ã™Ë†Ã™â€š Ã˜Â£Ã˜Â¬Ã™Ë†Ã˜Â±Ã˜Â§',
      'shoppingFeedGuidance':
          'Ã˜Â£Ã˜Â­Ã˜Â¯Ã˜Â« Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â©. Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â²Ã™Å Ã˜Â¯.',
      'exploreAction': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â',
      'searchAction': 'Ã˜Â¨Ã˜Â­Ã˜Â«',
      // Ã¢â€â‚¬Ã¢â€â‚¬ Feed, spec screen 2a Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
      'feedTabForYou': 'Ã™â€žÃ™Æ’',
      'feedTabFollowing': 'Ã˜Â£Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã™â€¡Ã˜Â§',
      'feedTabTopRanked': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€žÃ™â€° Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã™â€¹Ã˜Â§',
      'followStore': 'Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â©',
      'followingStore': 'Ã˜ÂªÃ˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã™â€¡',
      'unfollowStore': 'Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â©',
      'shopThisPost': 'Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€˜Ã™â€š Ã™â€¦Ã™â€  Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±',
      'followingFeedEmpty':
          'Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™â€¹Ã˜Â§ Ã™â€žÃ˜ÂªÃ˜Â¸Ã™â€¡Ã˜Â± Ã™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±Ã˜Â§Ã˜ÂªÃ™â€¡ Ã™â€¡Ã™â€ Ã˜Â§. Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã™â€žÃ™Å Ã˜Â³Ã˜Âª Ã™Æ’Ã˜Â§Ã™â€žÃ˜Â­Ã™ÂÃ˜Â¸ Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â©.',
      'followingFeedSignedOut':
          'Ã˜Â³Ã˜Â¬Ã™â€˜Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™Ë†Ã™â€¦Ã™â€žÃ˜Â¡ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã™Ë†Ã™Å Ã˜Â¨.',
      'captionMore': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â²Ã™Å Ã˜Â¯',
      'captionLess': 'Ã˜Â£Ã™â€šÃ™â€ž',
      // 'preview' was missing from the Arabic map, so it rendered empty.
      'preview': 'Ã™â€¦Ã˜Â¹Ã˜Â§Ã™Å Ã™â€ Ã˜Â©',
      'reviewStepOf': 'Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã™Ë†Ã˜Â© {current} Ã™â€¦Ã™â€  {total}',
      'selectARatingToContinue': 'Ã˜Â§Ã˜Â¶Ã˜ÂºÃ˜Â· Ã˜Â¹Ã™â€žÃ™â€° Ã™â€ Ã˜Â¬Ã™â€¦Ã˜Â© Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'ratingPoor': 'Ã˜Â¶Ã˜Â¹Ã™Å Ã™Â',
      'ratingFair': 'Ã™â€¦Ã™â€šÃ˜Â¨Ã™Ë†Ã™â€ž',
      'ratingGood': 'Ã˜Â¬Ã™Å Ã˜Â¯',
      'ratingVeryGood': 'Ã˜Â¬Ã™Å Ã˜Â¯ Ã˜Â¬Ã˜Â¯Ã™â€¹Ã˜Â§',
      'ratingExcellent': 'Ã™â€¦Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â²',
      'ratingStarsLabel': '{count} Ã™â€¦Ã™â€  5 Ã™â€ Ã˜Â¬Ã™Ë†Ã™â€¦',
      'editYourReview': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã™Æ’',
      'editingExistingReview':
          'Ã™â€žÃ™â€šÃ˜Â¯ Ã™â€šÃ™Å Ã™â€˜Ã™â€¦Ã˜Âª Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã™â€¦Ã™â€  Ã™â€šÃ˜Â¨Ã™â€ž. Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â³Ã™Å Ã˜Â­Ã˜Â¯Ã™â€˜Ã˜Â« Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã™Æ’ Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â§Ã™â€žÃ™Å .',
      'reviewUpdated': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã™Æ’',
      'youCannotReviewYourOwnStore': 'Ã™â€žÃ˜Â§ Ã™Å Ã™â€¦Ã™Æ’Ã™â€ Ã™Æ’ Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’ Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜Âµ',
      'reviewTooLong': 'Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ˜ÂµÃ™â€° Ã™â€žÃ™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ {max} Ã˜Â­Ã˜Â±Ã™Â',
      'navRanked': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'navFeed': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±Ã˜Â§Ã˜Âª',
      'navNearMe': 'Ã˜Â¨Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã˜Â¨ Ã™â€¦Ã™â€ Ã™Å ',
      'navYou': 'Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Å ',
      'outOfStock': 'Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ™Ë†Ã™ÂÃ˜Â±',
      'onlyNLeft': 'Ã˜Â¨Ã˜Â§Ã™â€šÃ™Å  {count} Ã™ÂÃ™â€šÃ˜Â·',
      'percentOff': 'Ã˜Â®Ã˜ÂµÃ™â€¦ {percent}%',
      'addedToCart': 'Ã˜Â£Ã™ÂÃ˜Â¶Ã™Å Ã™Â Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â©',
      'addToWishlist': 'Ã˜Â­Ã™ÂÃ˜Â¸ Ã™â€žÃ˜Â§Ã˜Â­Ã™â€šÃ™â€¹Ã˜Â§',
      'removeFromWishlist': 'Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸Ã˜Â§Ã˜Âª',
      'wasPrice': 'Ã™Æ’Ã˜Â§Ã™â€  {price}',
      'likePost': 'Ã˜Â¥Ã˜Â¹Ã˜Â¬Ã˜Â§Ã˜Â¨',
      'unlikePost': 'Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¹Ã˜Â¬Ã˜Â§Ã˜Â¨',
      'sharePost': 'Ã™â€¦Ã˜Â´Ã˜Â§Ã˜Â±Ã™Æ’Ã˜Â©',
      'checkOutThisPost': 'Ã˜Â´Ã˜Â§Ã™â€¡Ã˜Â¯ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â£Ã˜Â¬Ã™Ë†Ã˜Â±Ã˜Â§',
      'monthlyMovers': 'Ã˜Â§Ã™â€žÃ˜Â£Ã™Æ’Ã˜Â«Ã˜Â± Ã˜ÂªÃ˜ÂºÃ™Å Ã˜Â±Ã™â€¹Ã˜Â§ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â´Ã™â€¡Ã˜Â±',
      'monthlyMoversSubtitle': 'Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â± Ã˜ÂªÃ˜ÂºÃ™Å Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã™â€¦Ã™â€ Ã˜Â° Ã˜Â§Ã™â€žÃ˜Â´Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â§Ã˜Â¶Ã™Å ',
          'Ù„Ù‚Ø¯ Ù‚ÙŠÙ‘Ù…Øª Ù‡Ø°Ø§ Ø§Ù„Ù…ØªØ¬Ø± Ù…Ù† Ù‚Ø¨Ù„. Ø§Ù„Ø¥Ø±Ø³Ø§Ù„ Ø³ÙŠØ­Ø¯Ù‘Ø« ØªÙ‚ÙŠÙŠÙ…Ùƒ Ø§Ù„Ø­Ø§Ù„ÙŠ.',
      'reviewUpdated': 'ØªÙ… ØªØ­Ø¯ÙŠØ« ØªÙ‚ÙŠÙŠÙ…Ùƒ',
      'youCannotReviewYourOwnStore': 'Ù„Ø§ ÙŠÙ…ÙƒÙ†Ùƒ ØªÙ‚ÙŠÙŠÙ… Ù…ØªØ¬Ø±Ùƒ Ø§Ù„Ø®Ø§Øµ',
      'reviewTooLong': 'Ø§Ù„Ø­Ø¯ Ø§Ù„Ø£Ù‚ØµÙ‰ Ù„Ù„ØªÙ‚ÙŠÙŠÙ… {max} Ø­Ø±Ù',
      // Screen 2d.
      'reviewQuestionStep2': 'Ù…Ø§ Ø§Ù„Ø°ÙŠ ÙŠÙ‡Ù…Ù‘ Ø§Ù„Ù…ØªØ³ÙˆÙ‚ÙŠÙ† Ø§Ù„Ø¢Ø®Ø±ÙŠÙ† Ù…Ø¹Ø±ÙØªÙ‡ØŸ',
      'reviewTitleHint': 'Ù…Ù‚Ø§Ø³ Ù…Ø¶Ø¨ÙˆØ· ÙˆØªÙˆØµÙŠÙ„ Ø³Ø±ÙŠØ¹',
      'reviewChangeRating': 'ØªØºÙŠÙŠØ±',
      'reviewToneNote':
          'Ø®Ù…Ø³Ø© Ø£Ø­Ø±Ù Ø¹Ù„Ù‰ Ø§Ù„Ø£Ù‚Ù„. ØªÙÙ‚Ø±Ø£ ØµÙŠØ§ØºØ© Ø§Ù„ÙƒÙ„Ø§Ù… Ù„Ù…Ø¹Ø±ÙØ© Ù†Ø¨Ø±ØªÙ‡ Ø¨Ø§Ù„Ø¹Ø±Ø¨ÙŠØ© '
              'ÙˆØ§Ù„Ø¥Ù†Ø¬Ù„ÙŠØ²ÙŠØ©ØŒ ÙˆØªØ­Ø±Ù‘Ùƒ ØªÙ‚ÙŠÙŠÙ… Ø§Ù„Ù…ØªØ¬Ø± Ø¨Ù…Ù‚Ø¯Ø§Ø± Â±0.05 ÙƒØ­Ø¯ Ø£Ù‚ØµÙ‰.',
      'navRanked': 'Ø§Ù„ØªØ±ØªÙŠØ¨',
      'navFeed': 'Ø§Ù„Ù…Ù†Ø´ÙˆØ±Ø§Øª',
      'navNearMe': 'Ø¨Ø§Ù„Ù‚Ø±Ø¨ Ù…Ù†ÙŠ',
      'navYou': 'Ø­Ø³Ø§Ø¨ÙŠ',
      'outOfStock': 'ØºÙŠØ± Ù…ØªÙˆÙØ±',
      'onlyNLeft': 'Ø¨Ø§Ù‚ÙŠ {count} ÙÙ‚Ø·',
      'percentOff': 'Ø®ØµÙ… {percent}%',
      'addedToCart': 'Ø£ÙØ¶ÙŠÙ Ø¥Ù„Ù‰ Ø§Ù„Ø³Ù„Ø©',
      'addToWishlist': 'Ø­ÙØ¸ Ù„Ø§Ø­Ù‚Ù‹Ø§',
      'removeFromWishlist': 'Ø¥Ø²Ø§Ù„Ø© Ù…Ù† Ø§Ù„Ù…Ø­ÙÙˆØ¸Ø§Øª',
      'wasPrice': 'ÙƒØ§Ù† {price}',
      'likePost': 'Ø¥Ø¹Ø¬Ø§Ø¨',
      'unlikePost': 'Ø¥Ù„ØºØ§Ø¡ Ø§Ù„Ø¥Ø¹Ø¬Ø§Ø¨',
      'sharePost': 'Ù…Ø´Ø§Ø±ÙƒØ©',
      'checkOutThisPost': 'Ø´Ø§Ù‡Ø¯ Ù‡Ø°Ø§ Ø§Ù„Ù…ØªØ¬Ø± Ø¹Ù„Ù‰ Ø£Ø¬ÙˆØ±Ø§',
      'monthlyMovers': 'Ø§Ù„Ø£ÙƒØ«Ø± ØªØºÙŠØ±Ù‹Ø§ Ù‡Ø°Ø§ Ø§Ù„Ø´Ù‡Ø±',
      'monthlyMoversSubtitle': 'Ø£ÙƒØ¨Ø± ØªØºÙŠØ±Ø§Øª Ø§Ù„ØªØ±ØªÙŠØ¨ Ù…Ù†Ø° Ø§Ù„Ø´Ù‡Ø± Ø§Ù„Ù…Ø§Ø¶ÙŠ',
      'monthlyMoversEmpty':
          'Ã˜Â³Ã™Å Ã˜Â¸Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜ÂºÃ™Å Ã˜Â± Ã™â€¡Ã™â€ Ã˜Â§ Ã˜Â¨Ã™â€¦Ã˜Â¬Ã˜Â±Ã˜Â¯ Ã˜ÂªÃ™Ë†Ã™ÂÃ˜Â± Ã˜Â³Ã˜Â¬Ã™â€ž Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã™â€žÃ˜Â´Ã™â€¡Ã˜Â± Ã™Æ’Ã˜Â§Ã™â€¦Ã™â€ž Ã™â€žÃ™â€žÃ™â€¦Ã™â€šÃ˜Â§Ã˜Â±Ã™â€ Ã˜Â©.',
      'monthlyMoversClimbed': 'Ã˜ÂµÃ˜Â¹Ã™Ë†Ã˜Â¯ {count}',
      'monthlyMoversFell': 'Ã™â€¡Ã˜Â¨Ã™Ë†Ã˜Â· {count}',
      'productDiscovery': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã˜Â§Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'selectDeliveryLocation': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      'selectedLocation': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â¯Ã˜Â¯',
      'storeLocation': 'Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'editProducts': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'myOrders': 'Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Å ',
      'commentFeatureComingSoon': 'Ã™â€¦Ã™Å Ã˜Â²Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¹Ã™â€žÃ™Å Ã™â€šÃ˜Â§Ã˜Âª Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦Ã˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â§Ã™â€¹!',
      'shareFeatureComingSoon': 'Ã™â€¦Ã™Å Ã˜Â²Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â´Ã˜Â§Ã˜Â±Ã™Æ’Ã˜Â© Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦Ã˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â§Ã™â€¹!',
      'comingSoon': 'Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦ Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â§Ã™â€¹',
      'comingSoonMessage': 'Ã™â€šÃ˜Â§Ã˜Â¯Ã™â€¦ Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â§Ã™â€¹ Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â§Ã™â€žÃ™â€šÃ˜Â§Ã˜Â¯Ã™â€¦',
      'editPost': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±',
      'savePost': 'Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±',
      'deletePost': 'Ã˜Â­Ã˜Â°Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±',
      'done': 'Ã˜ÂªÃ™â€¦',
      'profileError': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'selectProductCategory': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã™ÂÃ˜Â¦Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'noDataAvailable': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©',
      'privacyPolicy': 'Ã˜Â³Ã™Å Ã˜Â§Ã˜Â³Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â®Ã˜ÂµÃ™Ë†Ã˜ÂµÃ™Å Ã˜Â©',
      'signInCancelled': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž',
      'signInFailed': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž: Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ˜Â§Ã™â€¦ Ã™â€¦Ã˜Â¹Ã˜Â±Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã™â€¦',
      'welcomeUser': 'Ã™â€¦Ã˜Â±Ã˜Â­Ã˜Â¨Ã˜Â§Ã™â€¹Ã˜Å’ {userName}!',
      'signInError': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž: {error}',
      'noProductsAvailable': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©',
      'nameRequired': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦ Ã™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨.',
      'priceRequired': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â± Ã™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨.',
      'priceValidNumber': 'Ã™Å Ã˜Â¬Ã˜Â¨ Ã˜Â£Ã™â€  Ã™Å Ã™Æ’Ã™Ë†Ã™â€  Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â± Ã˜Â±Ã™â€šÃ™â€¦Ã˜Â§Ã™â€¹ Ã˜ÂµÃ˜Â­Ã™Å Ã˜Â­Ã˜Â§Ã™â€¹.',
      'quantityValidInteger': 'Ã™Å Ã˜Â¬Ã˜Â¨ Ã˜Â£Ã™â€  Ã˜ÂªÃ™Æ’Ã™Ë†Ã™â€  Ã˜Â§Ã™â€žÃ™Æ’Ã™â€¦Ã™Å Ã˜Â© Ã˜Â±Ã™â€šÃ™â€¦Ã˜Â§Ã™â€¹ Ã˜ÂµÃ˜Â­Ã™Å Ã˜Â­Ã˜Â§Ã™â€¹.',
      'noProductDataFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬.',
      'fillMissingInfo': 'Ã˜Â§Ã™â€¦Ã™â€žÃ˜Â£ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ™â€šÃ™Ë†Ã˜Â¯Ã˜Â©',
      // localized earlier
      'savingBusinessDetails': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â¹Ã™â€¦Ã™â€žÃ™Æ’...',
      'businessSavedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'signedOutSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Ë†Ã˜Â¬ Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­',
      'errorSigningOut': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Ë†Ã˜Â¬: {error}',
      'noPostsFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±Ã˜Â§Ã˜Âª.',
      'unableToLoadProducts': 'Ã˜ÂºÃ™Å Ã˜Â± Ã™â€šÃ˜Â§Ã˜Â¯Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'notificationTest': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'manageYourBusiness': 'Ã˜Â¥Ã˜Â¯Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â¹Ã™â€¦Ã™â€žÃ™Æ’ Ã™Ë†Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜ÂªÃ™Æ’',
      'discoverAndShop': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã™Ë†Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€¦Ã˜Â°Ã™â€¡Ã™â€žÃ˜Â©',
      'orderFrom': 'Ã˜Â·Ã™â€žÃ˜Â¨ Ã™â€¦Ã™â€  {customerName}: {productSummary}',
      'orderStatusBody': 'Ã˜Â·Ã™â€žÃ˜Â¨Ã™Æ’ #{orderId} Ã™â€¦Ã™â€  {storeName} Ã˜Â£Ã˜ÂµÃ˜Â¨Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€  {status}',
      'dailySummaryBody':
          'Ã™â€žÃ™â€šÃ˜Â¯ Ã˜ÂªÃ™â€žÃ™â€šÃ™Å Ã˜Âª {totalOrders} Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â© Ã™Ë† {totalMessages} Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â© Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦',
      'navigateToOrder': 'Ã˜Â§Ã™â€ Ã˜ÂªÃ™â€šÃ™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'navigateToChat': 'Ã˜Â§Ã™â€ Ã˜ÂªÃ™â€šÃ™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â©',
      'allNotificationsMarkedAsRead': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã˜Â¬Ã™â€¦Ã™Å Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™Æ’Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡Ã˜Â©',
      'orderNotifications': 'Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'communication': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜Â§Ã˜ÂµÃ™â€ž',
      'summaryNotifications': 'Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ˜Â®Ã˜Âµ',
      'resetToDefaults': 'Ã˜Â¥Ã˜Â¹Ã˜Â§Ã˜Â¯Ã˜Â© Ã˜ÂªÃ˜Â¹Ã™Å Ã™Å Ã™â€  Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â§Ã™ÂÃ˜ÂªÃ˜Â±Ã˜Â§Ã˜Â¶Ã™Å ',
      'noNotificationsYet': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'markAsRead': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã™Æ’Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡',
      'delete': 'Ã˜Â­Ã˜Â°Ã™Â',
      'mark_read': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã™Æ’Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡',
      'justNow': 'Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'minutesAgo': 'Ã™â€¦Ã™â€ Ã˜Â° {minutes} Ã˜Â¯Ã™â€šÃ™Å Ã™â€šÃ˜Â©',
      'hoursAgo': 'Ã™â€¦Ã™â€ Ã˜Â° {hours} Ã˜Â³Ã˜Â§Ã˜Â¹Ã˜Â©',
      'daysAgo': 'Ã™â€¦Ã™â€ Ã˜Â° {days} Ã™Å Ã™Ë†Ã™â€¦',
      'retry': 'Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€ž Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°',
      'testNotification': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'pleaseLogInToTestNotifications': 'Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â¬Ã˜Â§Ã˜Â¡ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'testNotificationSent': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­! Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â¬Ã™â€¡Ã˜Â§Ã˜Â²Ã™Æ’.',
      'errorSendingTestNotification': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±: {error}',
      'testFCMNotification': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª FCM',
      'somethingWentWrong': 'Ã˜Â­Ã˜Â¯Ã˜Â« Ã˜Â®Ã˜Â·Ã˜Â£ Ã™â€¦Ã˜Â§',
      'noData': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª',
      'updateAddress': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€ ',
      'noProductsFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'deleteProduct': 'Ã˜Â­Ã˜Â°Ã™Â Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'areYouSureYouWantToDeleteThisProduct':
          'Ã™â€¡Ã™â€ž Ã˜Â£Ã™â€ Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â£Ã™Æ’Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜Â£Ã™â€ Ã™Æ’ Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â¯ Ã˜Â­Ã˜Â°Ã™Â Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Å¸',
      'back': 'Ã˜Â±Ã˜Â¬Ã™Ë†Ã˜Â¹',
      'productAlreadyInCart': 'Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã™â€¦Ã™Ë†Ã˜Â¬Ã™Ë†Ã˜Â¯ Ã˜Â¨Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¹Ã™â€ž Ã™ÂÃ™Å  Ã˜Â³Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â³Ã™Ë†Ã™â€š.',
      'signOut': 'Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Ë†Ã˜Â¬',
      'userNotAuthenticated': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã™â€¦ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂµÃ˜Â±Ã˜Â­ Ã˜Â¨Ã™â€¡',
      'itemRemovedFromCart': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™â€¦Ã™â€  Ã˜Â³Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â³Ã™Ë†Ã™â€š',
      'failedToRemoveItem': 'Ã™ÂÃ˜Â´Ã™â€ž Ã™ÂÃ™Å  Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™â€¦Ã™â€  Ã˜Â³Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â³Ã™Ë†Ã™â€š',
      'cartEmpty': 'Ã˜Â³Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã™ÂÃ˜Â§Ã˜Â±Ã˜ÂºÃ˜Â©',
      //'remove': 'Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â©',
      'totalItems': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å  Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã˜Â§Ã˜ÂµÃ˜Â±:',
      'totalPrice': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å  Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±:',
      'errorView': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã˜Â£',
      'errorLoadingProfile': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'noAboutInfoAvailable': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'noStoreDataAvailable': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â© Ã™â€žÃ™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.',
      'share': 'Ã™â€¦Ã˜Â´Ã˜Â§Ã˜Â±Ã™Æ’Ã˜Â©',
      'orderSummary': 'Ã™â€¦Ã™â€žÃ˜Â®Ã˜Âµ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'errorLoadingProductPrice': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â³Ã˜Â¹Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'proceedToConfirm': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€¦Ã˜Â± Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â£Ã™Æ’Ã™Å Ã˜Â¯',
      'orderPlacedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã™Ë†Ã˜Â¶Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­',
      'orderNumberPlacedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã™Ë†Ã˜Â¶Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ #{orderNumber} Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'noStoresAvailable': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©',
      'view': 'Ã˜Â¹Ã˜Â±Ã˜Â¶',
      'close': 'Ã˜Â¥Ã˜ÂºÃ™â€žÃ˜Â§Ã™â€š',
      'reset': 'Ã˜Â¥Ã˜Â¹Ã˜Â§Ã˜Â¯Ã˜Â© Ã˜ÂªÃ˜Â¹Ã™Å Ã™Å Ã™â€ ',
      'filterNotifications': 'Ã˜ÂªÃ˜ÂµÃ™ÂÃ™Å Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'markAllRead': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã™Æ’Ã™â€ž Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡',
      'noNotifications': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'noNotificationsMessage':
          'Ã˜Â³Ã˜ÂªÃ˜Â±Ã™â€° Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€¡Ã™â€ Ã˜Â§ Ã˜Â¹Ã™â€ Ã˜Â¯ Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ˜Â§Ã™â€¦ Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â© Ã˜Â£Ã™Ë† Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž',
      'unreadNotification': 'Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡',
      'unreadNotifications': '{count} Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡Ã˜Â©',
      'addSomeProductsToGetStarted': 'Ã˜Â£Ã˜Â¶Ã™Â Ã˜Â¨Ã˜Â¹Ã˜Â¶ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€žÃ™â€žÃ˜Â¨Ã˜Â¯Ã˜Â¡!',
      'unreadNotificationCount':
          '{count} Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡{count == 1 ? "" : "s"}',
      'date': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â®: {date}',
      'totalOrders': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å  Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª: {count}',
      'totalMessages': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å  Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž: {count}',
      'newOrders': 'Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â©',
      'newMessages': 'Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â©',
      'orderStatusUpdates': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«Ã˜Â§Ã˜Âª Ã˜Â­Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'dailySummaries': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ˜Â®Ã˜ÂµÃ˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦Ã™Å Ã˜Â©',
      'readNotifications': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡Ã˜Â©',
      'welcome': 'Ã™â€¦Ã˜Â±Ã˜Â­Ã˜Â¨Ã˜Â§Ã™â€¹',
      'joinCommunityAndExplore': 'Ã˜Â§Ã™â€ Ã˜Â¶Ã™â€¦ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¬Ã˜ÂªÃ™â€¦Ã˜Â¹ Ã™Ë†Ã˜Â§Ã˜Â³Ã˜ÂªÃ™Æ’Ã˜Â´Ã™Â Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã™â€š',
      'continueWithGoogle': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã˜Â¨Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã˜Â§Ã™â€¦ Ã˜Â¬Ã™Ë†Ã˜Â¬Ã™â€ž',
      'defineYourJourney': 'Ã˜Â­Ã˜Â¯Ã˜Â¯ Ã™â€¦Ã˜Â³Ã˜Â§Ã˜Â±Ã™Æ’',
      'selectRoleDescription': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã˜Â§Ã™â€žÃ˜Â¯Ã™Ë†Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â°Ã™Å  Ã™Å Ã˜ÂµÃ™Â Ã˜Â£Ã™â€¡Ã˜Â¯Ã˜Â§Ã™ÂÃ™Æ’ Ã™ÂÃ™Å  Ã˜Â£Ã˜Â¬Ã™Ë†Ã˜Â±Ã˜Â§ Ã˜Â¨Ã˜Â´Ã™Æ’Ã™â€ž Ã˜Â£Ã™ÂÃ˜Â¶Ã™â€ž',
      'becomeAShopper': 'Ã™Æ’Ã™â€  Ã™â€¦Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€šÃ˜Â§Ã™â€¹',
      'igniteYourBusiness': 'Ã˜Â£Ã˜Â·Ã™â€žÃ™â€š Ã˜Â¹Ã™â€¦Ã™â€žÃ™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¬Ã˜Â§Ã˜Â±Ã™Å ',
      'shopperDescription':
          'Ã˜Â§Ã™ÂÃ˜ÂªÃ˜Â­ Ã˜Â¹Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â§Ã™â€¹ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â±Ã™Ë†Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜Â­Ã˜ÂµÃ˜Â±Ã™Å Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂµÃ™â€¦Ã™â€¦Ã˜Â© Ã˜Â®Ã˜ÂµÃ™Å Ã˜ÂµÃ˜Â§Ã™â€¹ Ã™â€žÃ™Æ’.',
      'businessDescription':
          'Ã˜Â§Ã™â€ Ã˜Â·Ã™â€žÃ™â€š Ã˜Â¨Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’ Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¹Ã™â€žÃ™Å  Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â§Ã˜Â¬Ã™â€¡Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â±Ã™â€šÃ™â€¦Ã™Å Ã˜Â© Ã™Ë†Ã™Ë†Ã˜Â³Ã˜Â¹ Ã™â€ Ã˜Â·Ã˜Â§Ã™â€š Ã˜ÂªÃ™Ë†Ã˜Â§Ã˜Â¬Ã˜Â¯Ã™Æ’.',
      'personalFeed': 'Ã™â€¦Ã™Ë†Ã˜Â¬Ã˜Â² Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã™â€¦Ã˜Â®Ã˜ÂµÃ˜Âµ',
      'directChat': 'Ã˜Â¯Ã˜Â±Ã˜Â¯Ã˜Â´Ã˜Â© Ã™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â±Ã˜Â© Ã™â€¦Ã˜Â¹ Ã˜Â£Ã˜ÂµÃ˜Â­Ã˜Â§Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'nearMeDeals': 'Ã˜Â¹Ã˜Â±Ã™Ë†Ã˜Â¶ Ã™â€¦Ã˜Â­Ã™â€žÃ™Å Ã˜Â© Ã˜Â­Ã˜ÂµÃ˜Â±Ã™Å Ã˜Â© "Ã˜Â¨Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã˜Â¨ Ã™â€¦Ã™â€ Ã™Å "',
      'secureCheckout': 'Ã˜Â¯Ã™ÂÃ˜Â¹ Ã˜Â±Ã™â€šÃ™â€¦Ã™Å  Ã˜Â¢Ã™â€¦Ã™â€  Ã™Ë†Ã˜Â³Ã˜Â±Ã™Å Ã˜Â¹',
      'zeroCommission': 'Ã˜Â³Ã™Ë†Ã™â€š Ã˜Â¨Ã˜Â¯Ã™Ë†Ã™â€  Ã˜Â¹Ã™â€¦Ã™Ë†Ã™â€žÃ˜Â©',
      'businessAnalytics': 'Ã˜ÂªÃ˜Â­Ã™â€žÃ™Å Ã™â€žÃ˜Â§Ã˜Âª Ã˜Â£Ã˜Â¹Ã™â€¦Ã˜Â§Ã™â€ž Ã™â€¦Ã˜ÂªÃ™â€šÃ˜Â¯Ã™â€¦Ã˜Â©',
      'inventoryManagement': 'Ã˜Â¥Ã˜Â¯Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â®Ã˜Â²Ã™Ë†Ã™â€  Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'instantStoreUrl': 'Ã˜Â±Ã˜Â§Ã˜Â¨Ã˜Â· Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã™ÂÃ™Ë†Ã˜Â±Ã™Å  (myagoraz.com/you)',
      'continueToProfileSetup': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã™â€žÃ˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'step1of2': 'Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã™Ë†Ã˜Â© 1 Ã™â€¦Ã™â€  2',
      'step2of2': 'Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã™Ë†Ã˜Â© 2 Ã™â€¦Ã™â€  2',
      'step3of3': 'Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã™Ë†Ã˜Â© 3 Ã™â€¦Ã™â€  3',
      'addPhoto': 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã˜ÂµÃ™Ë†Ã˜Â±Ã˜Â©',
      'completeProfile': 'Ã˜Â£Ã™Æ’Ã™â€¦Ã™â€ž Ã™â€¦Ã™â€žÃ™ÂÃ™Æ’ Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'skipForNow': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â®Ã˜Â·Ã™Å  Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'saveAndContinue': 'Ã˜Â­Ã™ÂÃ˜Â¸ Ã™Ë†Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â©',
      'profileSavedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å  Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'errorSavingProfile': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'egp': 'Ã˜Â¬.Ã™â€¦',
      'missingRequiredChatData': 'Ã˜Â§Ã™â€žÃ˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨Ã˜Â© Ã™â€žÃ™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â© Ã™â€¦Ã™ÂÃ™â€šÃ™Ë†Ã˜Â¯Ã˜Â©',
      'user': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã™â€¦',
      'localNotificationSystemTest': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã™â€ Ã˜Â¸Ã˜Â§Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™â€žÃ™Å ',
      'loggedInAs': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™Æ’Ã™â‚¬: {email}',
      'testNewOrderNotification': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯',
      'testNewMessageNotification': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â©',
      'testOrderStatusUpdate': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â­Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'testDailySummaryNotification': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã™â€¦Ã™â€žÃ˜Â®Ã˜Âµ Ã™Å Ã™Ë†Ã™â€¦Ã™Å ',
      'newOrder': 'Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯',
      'orderStatus': 'Ã˜Â­Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'newMessage': 'Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â©',
      'dailySummary': 'Ã™â€¦Ã™â€žÃ˜Â®Ã˜Âµ Ã™Å Ã™Ë†Ã™â€¦Ã™Å ',
      'instructions': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¹Ã™â€žÃ™Å Ã™â€¦Ã˜Â§Ã˜Âª:',
      'tapAnyTestButton': '1. Ã˜Â§Ã˜Â¶Ã˜ÂºÃ˜Â· Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â£Ã™Å  Ã˜Â²Ã˜Â± Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã™â€žÃ˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±',
      'checkDeviceForNotification': '2. Ã˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â¬Ã™â€¡Ã˜Â§Ã˜Â²Ã™Æ’ Ã™â€žÃ™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±',
      'tapNotificationToTestNavigation': '3. Ã˜Â§Ã˜Â¶Ã˜ÂºÃ˜Â· Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã™â€žÃ˜Â§Ã˜Â®Ã˜ÂªÃ˜Â¨Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€ Ã™â€šÃ™â€ž',
      'notificationsSavedToFirestore':
          '4. Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™ÂÃ™Å  Firestore Ã™â€žÃ™â€žÃ˜Â§Ã˜Â³Ã˜ÂªÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â±Ã™Å Ã˜Â©',
      'newOrderNotificationSent': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯!',
      'newMessageNotificationSent': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â©!',
      'orderStatusUpdateNotificationSent': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â± Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â­Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨!',
      'welcomeToAgroa': 'Ã™â€¦Ã˜Â±Ã˜Â­Ã˜Â¨Ã˜Â§Ã™â€¹ Ã˜Â¨Ã™Æ’ Ã™ÂÃ™Å  MyAgoraz',
      'shopWorldsBestBrands':
          'Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â£Ã™ÂÃ˜Â¶Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€žÃ˜Â§Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¬Ã˜Â§Ã˜Â±Ã™Å Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â±Ã™Ë†Ã˜Â¶ Ã™Ë†Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¬Ã˜Â§Ã˜Â±Ã˜Â¨ Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã™â€žÃ™â€¦.',
      'searchForProductsBrandsCategories':
          'Ã˜Â§Ã˜Â¨Ã˜Â­Ã˜Â« Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™Ë†Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€žÃ˜Â§Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¬Ã˜Â§Ã˜Â±Ã™Å Ã˜Â© Ã™Ë†Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â§Ã˜Âª...',
      'enterYourName': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â§Ã˜Â³Ã™â€¦Ã™Æ’',
      'nameIsRequired': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦ Ã™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨',
      'name': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦',
      'pleaseEnterYourName': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â§Ã˜Â³Ã™â€¦Ã™Æ’',
      'enterYourPhoneNumber': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â±Ã™â€šÃ™â€¦ Ã™â€¡Ã˜Â§Ã˜ÂªÃ™ÂÃ™Æ’',
      'enterYourDeliveryAddress': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜Âµ Ã˜Â¨Ã™Æ’',
      'enterYourCompleteAddress': 'Ã˜Â£Ã˜Â¯Ã˜Â®Ã™â€ž Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€ Ã™Æ’ Ã˜Â§Ã™â€žÃ™Æ’Ã˜Â§Ã™â€¦Ã™â€ž',
      'defaultCity': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â§Ã™ÂÃ˜ÂªÃ˜Â±Ã˜Â§Ã˜Â¶Ã™Å Ã˜Â©',
      'clearAddress': 'Ã™â€¦Ã˜Â³Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€ ',
      'useCurrentLocation': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â§Ã™â€žÃ™Å ',
      'pleaseEnterYourAddress': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€ Ã™Æ’',
      'confirmOrder': 'Ã˜ÂªÃ˜Â£Ã™Æ’Ã™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'feed': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜ÂºÃ˜Â°Ã™Å Ã˜Â©',
      'products': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'dashboard': 'Ã™â€žÃ™Ë†Ã˜Â­Ã˜Â© Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™Æ’Ã™â€¦',
      'phoneNumber': 'Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ™â€¡Ã˜Â§Ã˜ÂªÃ™Â',
      'checkOut': 'Ã˜Â§Ã™â€žÃ˜Â¯Ã™ÂÃ˜Â¹',
      'confirm': 'Ã˜ÂªÃ˜Â£Ã™Æ’Ã™Å Ã˜Â¯',
      'featured': 'Ã™â€¦Ã™â€¦Ã™Å Ã˜Â²',
      'featuredProduct': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€¦Ã™Å Ã˜Â² {index}',
      'amazingDealOnTopBrands': 'Ã˜ÂµÃ™ÂÃ™â€šÃ˜Â© Ã™â€¦Ã˜Â°Ã™â€¡Ã™â€žÃ˜Â© Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â£Ã™ÂÃ˜Â¶Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€žÃ˜Â§Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¬Ã˜Â§Ã˜Â±Ã™Å Ã˜Â©!',
      'pleaseCompleteFollowingSteps': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã™Æ’Ã™â€¦Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã™Ë†Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã™â€žÃ™Å Ã˜Â©:',
      'productPrice': 'Ã˜Â³Ã˜Â¹Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'deliveryFee': 'Ã˜Â±Ã˜Â³Ã™Ë†Ã™â€¦ Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      'totalAmount': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¨Ã™â€žÃ˜Âº Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å ',
      'viewAllComments': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â¬Ã™â€¦Ã™Å Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¹Ã™â€žÃ™Å Ã™â€šÃ˜Â§Ã˜Âª {count}',
      'timeAgo': 'Ã™â€¦Ã™â€ Ã˜Â° {time}',
      'order': 'Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'deliveryTo': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€°',
      'cardHolderName': 'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â­Ã˜Â§Ã™â€¦Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'pleaseEnterCardHolderName': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â­Ã˜Â§Ã™â€¦Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'cardNumber': 'Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'pleaseEnterCardNumber': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'validUntil': 'Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­ Ã˜Â­Ã˜ÂªÃ™â€°',
      'pleaseEnterExpiryDate': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â® Ã˜Â§Ã™â€ Ã˜ÂªÃ™â€¡Ã˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ˜ÂµÃ™â€žÃ˜Â§Ã˜Â­Ã™Å Ã˜Â©',
      'cvc': 'Ã˜Â±Ã™â€¦Ã˜Â² Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'pleaseEnterCvc': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â±Ã™â€¦Ã˜Â² Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'saveCardDataForFuturePayments':
          'Ã˜Â§Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â© Ã™â€žÃ™â€žÃ™â€¦Ã˜Â¯Ã™ÂÃ™Ë†Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜ÂªÃ™â€šÃ˜Â¨Ã™â€žÃ™Å Ã˜Â©',
      'personalInformation': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å Ã˜Â©',
      'fullName': 'Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ™Æ’Ã˜Â§Ã™â€¦Ã™â€ž',
      'pleaseEnterYourPhoneNumber': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â±Ã™â€šÃ™â€¦ Ã™â€¡Ã˜Â§Ã˜ÂªÃ™ÂÃ™Æ’',
      'pleaseEnterYourDeliveryAddress': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜Âµ Ã˜Â¨Ã™Æ’',
      'deliveryAddress': 'Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      'viewOnMap': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Å Ã˜Â·Ã˜Â©',
      'confirmedAddress': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¤Ã™Æ’Ã˜Â¯',
      'estimatedDistance': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â§Ã™ÂÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã™â€šÃ˜Â¯Ã˜Â±Ã˜Â©',
      'active': 'Ã™â€ Ã˜Â´Ã˜Â·',
      // Theme / settings helpers
      'system': 'Ã˜Â§Ã™â€žÃ™â€ Ã˜Â¸Ã˜Â§Ã™â€¦',
      'light': 'Ã™ÂÃ˜Â§Ã˜ÂªÃ˜Â­',
      'dark': 'Ã˜Â¯Ã˜Â§Ã™Æ’Ã™â€ ',
      'resetLanguageToDevice': 'Ã˜Â¥Ã˜Â¹Ã˜Â§Ã˜Â¯Ã˜Â© Ã˜ÂªÃ˜Â¹Ã™Å Ã™Å Ã™â€  Ã˜Â§Ã™â€žÃ™â€žÃ˜ÂºÃ˜Â© Ã˜Â¥Ã™â€žÃ™â€° Ã™â€žÃ˜ÂºÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â¬Ã™â€¡Ã˜Â§Ã˜Â²',
      'noProductStreamAvailable': 'Ã™â€žÃ˜Â§ Ã™Å Ã™Ë†Ã˜Â¬Ã˜Â¯ Ã˜ÂªÃ˜Â¯Ã™ÂÃ™â€š Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'tryAdjustingYourSearch': 'Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€ž Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â¨Ã˜Â­Ã˜Â«Ã™Æ’',
      'addProducts': 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'editProfile': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'post': 'Ã™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±',
      'signIn': 'Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž',
      'manageYourBusinessAndProducts': 'Ã˜Â¥Ã˜Â¯Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â¹Ã™â€¦Ã™â€žÃ™Æ’ Ã™Ë†Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜ÂªÃ™Æ’',
      'discoverAndShopAmazingProducts': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â´Ã™Â Ã™Ë†Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€¦Ã˜Â°Ã™â€¡Ã™â€žÃ˜Â©',
      'authenticationRequired': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂµÃ˜Â§Ã˜Â¯Ã™â€šÃ˜Â© Ã™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨Ã˜Â©. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã˜Â£Ã™Ë†Ã™â€žÃ˜Â§Ã™â€¹.',
      'settingUpCustomerAccount': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯ Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨ Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™Å Ã™â€ž...',
      'settingUpStoreAccount': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯ Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨ Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±...',
      'welcomeCustomer': 'Ã™â€¦Ã˜Â±Ã˜Â­Ã˜Â¨Ã˜Â§Ã™â€¹! Ã˜Â£Ã™â€ Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€  Ã˜Â¹Ã™â€¦Ã™Å Ã™â€ž.',
      'welcomeStoreOwner': 'Ã™â€¦Ã˜Â±Ã˜Â­Ã˜Â¨Ã˜Â§Ã™â€¹! Ã˜Â£Ã™â€ Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€  Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.',
      'errorPrefix': 'Ã˜Â®Ã˜Â·Ã˜Â£: ',
      'ok': 'Ã™â€¦Ã™Ë†Ã˜Â§Ã™ÂÃ™â€š',
      'item': 'Ã˜Â¹Ã™â€ Ã˜ÂµÃ˜Â±',
      'items': 'Ã˜Â¹Ã™â€ Ã˜Â§Ã˜ÂµÃ˜Â±',
      'noCheckoutDataFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¯Ã™ÂÃ˜Â¹',
      'pending': 'Ã™â€šÃ™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â§Ã™â€ Ã˜ÂªÃ˜Â¸Ã˜Â§Ã˜Â±',
      'unknownStore': 'Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜Â¹Ã˜Â±Ã™Ë†Ã™Â',
      'deliveryInformation': 'Ã™â€¦Ã˜Â¹Ã™â€žÃ™Ë†Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      // Checkout-related missing translations
      'youHaveAlreadyPlacedOrderForProduct': 'Ã™â€žÃ™â€šÃ˜Â¯ Ã™â€šÃ™â€¦Ã˜Âª Ã˜Â¨Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¹Ã™â€ž Ã˜Â¨Ã˜Â·Ã™â€žÃ˜Â¨ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬.',
      'failedToPlaceOrder': 'Ã™ÂÃ˜Â´Ã™â€ž Ã™ÂÃ™Å  Ã˜ÂªÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'errorPlacingOrder': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      // (removed duplicate settings/theme entries)
      'gettingCurrentLocation': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â§Ã™â€žÃ˜Â­Ã˜ÂµÃ™Ë†Ã™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹Ã™Æ’ Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â§Ã™â€žÃ™Å ...',
      'locationFound': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹: {address}',
      'failedToGetLocation':
          'Ã™ÂÃ˜Â´Ã™â€ž Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â­Ã˜ÂµÃ™Ë†Ã™â€ž Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â¥Ã˜Â¯Ã˜Â®Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã™Å Ã˜Â¯Ã™Ë†Ã™Å Ã˜Â§Ã™â€¹.',

      'itemsOrder': '{count} Ã˜Â·Ã™â€žÃ˜Â¨ Ã™â€¦Ã˜Â¹ {itemCount} Ã˜Â¹Ã™â€ Ã˜Â§Ã˜ÂµÃ˜Â±',
      'singleItemOrder': 'Ã˜Â·Ã™â€žÃ˜Â¨ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯ Ã™â€¦Ã˜Â¹ Ã˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'checkOutTitle': 'Ã˜Â§Ã™â€žÃ˜Â¯Ã™ÂÃ˜Â¹',
      'distanceLabel': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â§Ã™ÂÃ˜Â©:',
      'deliveryFeeLabel': 'Ã˜Â±Ã˜Â³Ã™Ë†Ã™â€¦ Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž:',
      'orderPlacedSuccessfullyWithNumber': 'Ã˜ÂªÃ™â€¦ Ã™Ë†Ã˜Â¶Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ #{orderNumber} Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'totalAmountEGP': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¨Ã™â€žÃ˜Âº Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ™Å : {amount} Ã˜Â¬Ã™â€ Ã™Å Ã™â€¡',
      'productPriceLabel': 'Ã˜Â³Ã˜Â¹Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'noPostsYet': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'customerOrderHistoryHint':
          'Ã˜Â³Ã™Ë†Ã™Â Ã™Å Ã˜Â¸Ã™â€¡Ã˜Â± Ã˜ÂªÃ˜Â§Ã˜Â±Ã™Å Ã˜Â® Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Æ’ Ã™â€¡Ã™â€ Ã˜Â§ Ã˜Â¨Ã™â€¦Ã˜Â¬Ã˜Â±Ã˜Â¯ Ã˜Â¥Ã˜Â¬Ã˜Â±Ã˜Â§Ã˜Â¡ Ã˜Â£Ã™Ë†Ã™â€ž Ã˜Â¹Ã™â€¦Ã™â€žÃ™Å Ã˜Â© Ã˜Â´Ã˜Â±Ã˜Â§Ã˜Â¡ Ã™â€žÃ™Æ’',
      'storeNoOrdersHint':
          'Ã˜Â³Ã™Ë†Ã™Â Ã˜ÂªÃ˜Â¸Ã™â€¡Ã˜Â± Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¡ Ã™â€¡Ã™â€ Ã˜Â§. Ã˜ÂªÃ˜Â£Ã™Æ’Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜Â£Ã™â€  Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜ÂªÃ™Æ’ Ã™â€¦Ã˜Â±Ã˜Â¦Ã™Å Ã˜Â©!',
      'noStoresCategoryHint':
          'Ã™â€žÃ™â€¦ Ã™â€ Ã˜ÂªÃ™â€¦Ã™Æ’Ã™â€  Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â£Ã™Å  Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™ÂÃ™Å  Ã™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â© Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ . Ã˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€° Ã™â€žÃ˜Â§Ã˜Â­Ã™â€šÃ˜Â§Ã™â€¹!',
      'offlineBannerMessage':
          'Ã˜Â£Ã™â€ Ã˜Âª Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜ÂµÃ™â€ž Ã˜Â¨Ã˜Â§Ã™â€žÃ˜Â¥Ã™â€ Ã˜ÂªÃ˜Â±Ã™â€ Ã˜Âª. Ã™â€šÃ˜Â¯ Ã˜ÂªÃ™Æ’Ã™Ë†Ã™â€  Ã˜Â¨Ã˜Â¹Ã˜Â¶ Ã˜Â§Ã™â€žÃ™â€¦Ã™Å Ã˜Â²Ã˜Â§Ã˜Âª Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©.',
      'allCaughtUp': 'Ã˜Â£Ã™â€ Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹ Ã™â€žÃ™Æ’Ã™â€ž Ã˜Â´Ã™Å Ã˜Â¡!',
      'noNewNotifications': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™Ë†Ã™â€šÃ˜Âª Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â§Ã™â€žÃ™Å ',
      'validatingForm': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€ Ã™â€¦Ã™Ë†Ã˜Â°Ã˜Â¬...',
      'pleaseSelectPhoto': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã˜Â®Ã˜ÂªÃ™Å Ã˜Â§Ã˜Â± Ã˜ÂµÃ™Ë†Ã˜Â±Ã˜Â© Ã™â€žÃ™Ë†Ã˜Â§Ã˜Â¬Ã™â€¡Ã˜Â© Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’.',
      'uploadingIdentity': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â±Ã™ÂÃ˜Â¹ Ã˜Â§Ã™â€žÃ™â€¡Ã™Ë†Ã™Å Ã˜Â©...',
      'pinpointingLocation': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹...',
      'launchingStore': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜Â¥Ã˜Â·Ã™â€žÃ˜Â§Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±...',
      'identityUploadFailed': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜Â±Ã™ÂÃ˜Â¹ Ã˜Â§Ã™â€žÃ™â€¡Ã™Ë†Ã™Å Ã˜Â©. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'invalidBusinessName': 'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­ (3 Ã˜Â£Ã˜Â­Ã˜Â±Ã™Â Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ™â€ž)',
      'invalidPhoneFormat': 'Ã˜ÂªÃ™â€ Ã˜Â³Ã™Å Ã™â€š Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ™â€¡Ã˜Â§Ã˜ÂªÃ™Â Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­',
      'pleaseProvideFullAddress': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ™â€šÃ˜Â¯Ã™Å Ã™â€¦ Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã™Æ’Ã˜Â§Ã™â€¦Ã™â€ž Ã™â€žÃ™â€žÃ™â€¦Ã˜Â­Ã™â€ž',
      'cityNameTooShort': 'Ã˜Â§Ã˜Â³Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã™â€šÃ˜ÂµÃ™Å Ã˜Â± Ã˜Â¬Ã˜Â¯Ã˜Â§Ã™â€¹',
      'workingHoursFormatIncorrect': 'Ã˜ÂªÃ™â€ Ã˜Â³Ã™Å Ã™â€š Ã˜Â³Ã˜Â§Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â­Ã™Å Ã˜Â­',
      'invalidEmailWebsite': 'Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â¨Ã˜Â±Ã™Å Ã˜Â¯ Ã˜Â¥Ã™â€žÃ™Æ’Ã˜ÂªÃ˜Â±Ã™Ë†Ã™â€ Ã™Å /Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜ÂºÃ™Å Ã˜Â± Ã˜ÂµÃ˜Â§Ã™â€žÃ˜Â­',
      'correctHighlightedErrors': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ˜ÂµÃ˜Â­Ã™Å Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â®Ã˜Â·Ã˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã˜Â¶Ã˜Â­Ã˜Â© Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€ Ã™â€¦Ã™Ë†Ã˜Â°Ã˜Â¬.',
      'successStoreLaunched': 'Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­! Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â·Ã™â€žÃ˜Â§Ã™â€š Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.',
      'digitalIdentity': 'Ã˜Â§Ã™â€žÃ™â€¡Ã™Ë†Ã™Å Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â±Ã™â€šÃ™â€¦Ã™Å Ã˜Â©',
      'setupStorefrontMinutes': 'Ã™â€šÃ™â€¦ Ã˜Â¨Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯ Ã™Ë†Ã˜Â§Ã˜Â¬Ã™â€¡Ã˜Â© Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã™â€žÃ™â€¦Ã™Å Ã˜Â© Ã™ÂÃ™Å  Ã˜Â¯Ã™â€šÃ˜Â§Ã˜Â¦Ã™â€š.',
      'synchronizingUpdates': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Å  Ã™â€¦Ã˜Â²Ã˜Â§Ã™â€¦Ã™â€ Ã˜Â© Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±...',
      'businessIdentity': 'Ã™â€¡Ã™Ë†Ã™Å Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'businessNameExample': 'Ã™â€¦Ã˜Â«Ã™â€žÃ˜Â§Ã™â€¹: Ã˜Â²Ã™Å Ã™â€ Ã™Å Ã˜Âª Ã™â€žÃ™â€žÃ˜Â³Ã™â€žÃ˜Â¹ Ã˜Â§Ã™â€žÃ™ÂÃ˜Â§Ã˜Â®Ã˜Â±Ã˜Â©',
      'storeContact': 'Ã˜Â¬Ã™â€¡Ã˜Â© Ã˜Â§Ã˜ÂªÃ˜ÂµÃ˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'emailWebAddress': 'Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â±Ã™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â¥Ã™â€žÃ™Æ’Ã˜ÂªÃ˜Â±Ã™Ë†Ã™â€ Ã™Å  / Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ™Ë†Ã™Å Ã˜Â¨',
      'physicalLocation': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã˜Â§Ã™â€žÃ˜Â¬Ã˜ÂºÃ˜Â±Ã˜Â§Ã™ÂÃ™Å ',
      'addressHint': 'Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â§Ã˜Â±Ã˜Â¹Ã˜Å’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¨Ã™â€ Ã™â€°Ã˜Å’ Ã˜Â§Ã™â€žÃ˜Â´Ã™â€šÃ˜Â©',
      'cityServiceArea': 'Ã™â€¦Ã™â€ Ã˜Â·Ã™â€šÃ˜Â© Ã˜Â®Ã˜Â¯Ã™â€¦Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â©',
      'operatingHours': 'Ã˜Â³Ã˜Â§Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž',
      'storefrontBanner': 'Ã˜Â¨Ã™â€ Ã˜Â± Ã™Ë†Ã˜Â§Ã˜Â¬Ã™â€¡Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'establishStore': 'Ã˜Â¥Ã™â€ Ã˜Â´Ã˜Â§Ã˜Â¡ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'saveUpdates': 'Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«Ã˜Â§Ã˜Âª',
      'notBusinessOwner': 'Ã™â€žÃ˜Â³Ã˜Âª Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã˜Â¹Ã™â€¦Ã™â€žÃ˜Å¸ Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â®Ã˜ÂµÃ™Å ',
      'switchToShopper': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã™â€¦Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€šÃ˜Å¸',
      'switchToShopperDesc': 'Ã˜Â³Ã™Å Ã˜Â¤Ã˜Â¯Ã™Å  Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â¥Ã™â€žÃ™â€° Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã™â€ Ã™Ë†Ã˜Â¹ Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â¹Ã™â€¦Ã™Å Ã™â€ž.',
      'stay': 'Ã˜Â¨Ã™â€šÃ˜Â§Ã˜Â¡',
      'switch_text': 'Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž',
      'confirmDeleteProduct': 'Ã™â€¡Ã™â€ž Ã˜Â£Ã™â€ Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â£Ã™Æ’Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜Â£Ã™â€ Ã™Æ’ Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â¯ Ã˜Â­Ã˜Â°Ã™Â Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Å¸',
      'authError': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂµÃ˜Â§Ã˜Â¯Ã™â€šÃ˜Â©: {error}',
      'errorLoadingAuthentication': 'Ã˜Â®Ã˜Â·Ã˜Â£ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂµÃ˜Â§Ã˜Â¯Ã™â€šÃ˜Â©',
      'pleaseSignInToAccessThisFeature':
          'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ™â€žÃ™Ë†Ã˜ÂµÃ™Ë†Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™â€¦Ã™Å Ã˜Â²Ã˜Â©',
      'signInCouldNotBeCompleted': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜Â¥Ã™Æ’Ã™â€¦Ã˜Â§Ã™â€ž Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž',
      'pleaseWaitWhileWeConfirmYourGoogleSession':
          'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ˜Â§Ã™â€ Ã˜ÂªÃ˜Â¸Ã˜Â§Ã˜Â± Ã˜Â¨Ã™Å Ã™â€ Ã™â€¦Ã˜Â§ Ã™â€ Ã˜Â¤Ã™Æ’Ã˜Â¯ Ã˜Â¬Ã™â€žÃ˜Â³Ã˜Â© Google Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â§Ã˜ÂµÃ˜Â© Ã˜Â¨Ã™Æ’.',
      'signedInButCouldNotLoadSavedAccountDataYet':
          'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â¯Ã˜Â®Ã™Ë†Ã™â€žÃ™Æ’Ã˜Å’ Ã™â€žÃ™Æ’Ã™â€  Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â¨Ã™Å Ã˜Â§Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸Ã˜Â© Ã˜Â­Ã˜Â§Ã™â€žÃ™Å Ã˜Â§Ã™â€¹.',
      'couldNotFinishLoadingYourAccountAfterGoogleSignIn':
          'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜Â¥Ã™Æ’Ã™â€¦Ã˜Â§Ã™â€ž Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’ Ã˜Â¨Ã˜Â¹Ã˜Â¯ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã˜Â¹Ã˜Â¨Ã˜Â± Google.',
      'googleSignInDidNotFinishInTimePleaseTryAgain':
          'Ã™â€žÃ™â€¦ Ã™Å Ã™Æ’Ã˜ÂªÃ™â€¦Ã™â€ž Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã˜Â¹Ã˜Â¨Ã˜Â± Google Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™Ë†Ã™â€šÃ˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â¯Ã˜Â¯. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'signingYouIn': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â¯Ã˜Â®Ã™Ë†Ã™â€žÃ™Æ’...',
      'finishingYourAccountSetup': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜Â¥Ã™Æ’Ã™â€¦Ã˜Â§Ã™â€ž Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯ Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’...',
      'preparingYourAccount': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜ÂªÃ˜Â¬Ã™â€¡Ã™Å Ã˜Â² Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’...',
      'copyErrorDetails': 'Ã™â€ Ã˜Â³Ã˜Â® Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã˜Â£',
      'errorDetailsCopied': 'Ã˜ÂªÃ™â€¦ Ã™â€ Ã˜Â³Ã˜Â® Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã˜Â£ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â§Ã™ÂÃ˜Â¸Ã˜Â©',
      'reviews': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª',
      'writeReview': 'Ã˜Â§Ã™Æ’Ã˜ÂªÃ˜Â¨ Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã™â€¹',
      'noReviewsYet': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'storeOwnersCannotWriteReviews': 'Ã™â€žÃ˜Â§ Ã™Å Ã™â€¦Ã™Æ’Ã™â€  Ã™â€žÃ˜Â£Ã˜ÂµÃ˜Â­Ã˜Â§Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™Æ’Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â© Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª.',
      'ratingLabel': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦:',
      'reviewTitleOptional': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  (Ã˜Â§Ã˜Â®Ã˜ÂªÃ™Å Ã˜Â§Ã˜Â±Ã™Å )',
      'reviewTextLabel': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'pleaseWriteAtLeastFiveCharacters': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã™Æ’Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â© 5 Ã˜Â£Ã˜Â­Ã˜Â±Ã™Â Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ™â€ž',
      'submitReview': 'Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'pleaseSignInToSubmitReview': 'Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'reviewSubmitted': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'failedToSubmitReview': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜Â¥Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦: {error}',
      'verifiedPurchase': 'Ã˜Â¹Ã™â€¦Ã™â€žÃ™Å Ã˜Â© Ã˜Â´Ã˜Â±Ã˜Â§Ã˜Â¡ Ã™â€¦Ã™Ë†Ã˜Â«Ã™â€šÃ˜Â©',
      'edit': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž',
      'editReview': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'save': 'Ã˜Â­Ã™ÂÃ˜Â¸',
      'responseFromStoreOwner': 'Ã˜Â±Ã˜Â¯ Ã™â€¦Ã™â€  Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'rateYourExperience': 'Ã™â€šÃ™Å Ã™â€˜Ã™â€¦ Ã˜ÂªÃ˜Â¬Ã˜Â±Ã˜Â¨Ã˜ÂªÃ™Æ’',
      'shareDetails': 'Ã˜Â´Ã˜Â§Ã˜Â±Ã™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž...',
      'noText': 'Ã™â€žÃ˜Â§ Ã™Å Ã™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€ Ã˜Âµ',
      'next': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã™â€žÃ™Å ',
      'accountSettings': 'Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨',
      'notSignedIn': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž',
      'signInToAccessYourAccountSettingsAndManageYourOrders':
          'Ã˜Â³Ã˜Â¬Ã™â€˜Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ™â€žÃ™Ë†Ã˜ÂµÃ™Ë†Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’ Ã™Ë†Ã˜Â¥Ã˜Â¯Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Æ’',
      'userAccount': 'Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜ÂªÃ˜Â®Ã˜Â¯Ã™â€¦',
      'noEmail': 'Ã™â€žÃ˜Â§ Ã™Å Ã™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â¨Ã˜Â±Ã™Å Ã˜Â¯ Ã˜Â¥Ã™â€žÃ™Æ’Ã˜ÂªÃ˜Â±Ã™Ë†Ã™â€ Ã™Å ',
      'accountType': 'Ã™â€ Ã™Ë†Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨',
      'manageYourStoreAndReachCustomers': 'Ã˜Â£Ã˜Â¯Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’ Ã™Ë†Ã˜Â§Ã˜ÂµÃ™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¡',
      'storeDashboardSetupGuidance':
          'Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’ Ã˜Â¨Ã™â€šÃ™â€° Ã˜Â´Ã˜ÂºÃ˜Â§Ã™â€ž. Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â·Ã™Ë†Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¬Ã˜Â§Ã™Å Ã˜Â©: Ã˜Â¶Ã™Å Ã™Â Ã˜Â£Ã™Ë†Ã™â€ž Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜Â¹Ã˜Â´Ã˜Â§Ã™â€  Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã˜Â£ Ã˜ÂªÃ™Ë†Ã˜ÂµÃ™â€ž Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€žÃ˜Â§Ã˜Â¡.',
      'pleaseLogInToViewAnalytics': 'Ã˜Â³Ã˜Â¬Ã™â€˜Ã™â€ž Ã˜Â¯Ã˜Â®Ã™Ë†Ã™â€žÃ™Æ’ Ã˜Â¹Ã˜Â´Ã˜Â§Ã™â€  Ã˜ÂªÃ˜Â´Ã™Ë†Ã™Â Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€žÃ™Å Ã™â€žÃ˜Â§Ã˜Âª',
      'manageTables': 'Ã˜Â¥Ã˜Â¯Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â§Ã˜Âª',
      'browseProductsAndPlaceOrders': 'Ã˜ÂªÃ˜ÂµÃ™ÂÃ˜Â­ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™Ë†Ã™â€šÃ˜Â¯Ã™â€˜Ã™â€¦ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'switching': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž...',
      'switchRole': 'Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã™Ë†Ã˜Â±',
      'switchRoleDialogContent':
          'Ã˜Â£Ã™â€ Ã˜Âª Ã˜Â­Ã˜Â§Ã™â€žÃ™Å Ã˜Â§Ã™â€¹ {currentRole}.\n\nÃ™â€¡Ã™â€ž Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€° {targetRole}Ã˜Å¸',
      'switchToRoleButton': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€° {role}',
      'roleSwitchedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã™Ë†Ã˜Â± Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­!',
      'failedToSwitchRole': 'Ã™ÂÃ˜Â´Ã™â€ž Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã™Ë†Ã˜Â±',
      'security': 'Ã˜Â§Ã™â€žÃ˜Â£Ã™â€¦Ã˜Â§Ã™â€ ',
      'dangerZone': 'Ã™â€¦Ã™â€ Ã˜Â·Ã™â€šÃ˜Â© Ã˜Â®Ã˜Â·Ã˜Â±Ã˜Â©',
      'notSet': 'Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜Â­Ã˜Â¯Ã˜Â¯',
      'areYouSureYouWantToSignOut': 'Ã™â€¡Ã™â€ž Ã˜Â£Ã™â€ Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â£Ã™Æ’Ã˜Â¯ Ã˜Â£Ã™â€ Ã™Æ’ Ã˜ÂªÃ˜Â±Ã™Å Ã˜Â¯ Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Ë†Ã˜Â¬Ã˜Å¸',
      'favoriteStore': 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â©',
      'noReviewsFound': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â«Ã™Ë†Ã˜Â± Ã˜Â¹Ã™â€žÃ™â€° Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª',
      'showingStarReviews': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª {stars} Ã™â€ Ã˜Â¬Ã™Ë†Ã™â€¦',
      'clearStarFilter': 'Ã™â€¦Ã˜Â³Ã˜Â­ Ã™ÂÃ™â€žÃ˜ÂªÃ˜Â± {stars} Ã™â€ Ã˜Â¬Ã™Ë†Ã™â€¦',
      'best': 'Ã˜Â§Ã™â€žÃ˜Â£Ã™ÂÃ˜Â¶Ã™â€ž',
      'helpful': 'Ã˜Â§Ã™â€žÃ˜Â£Ã™Æ’Ã˜Â«Ã˜Â± Ã™ÂÃ˜Â§Ã˜Â¦Ã˜Â¯Ã˜Â©',
      'loveReaction': 'Ã˜Â¥Ã˜Â¹Ã˜Â¬Ã˜Â§Ã˜Â¨',
      'funnyReaction': 'Ã™â€¦Ã˜Â¶Ã˜Â­Ã™Æ’',
      'newest': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â­Ã˜Â¯Ã˜Â«',
      'lowest': 'Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ™â€ž',
      'thisFeatureIsOnlyAvailableForStoreOwners':
          'Ã™â€¡Ã˜Â°Ã™â€¡ Ã˜Â§Ã™â€žÃ™â€¦Ã™Å Ã˜Â²Ã˜Â© Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â© Ã™ÂÃ™â€šÃ˜Â· Ã™â€žÃ˜Â£Ã˜ÂµÃ˜Â­Ã˜Â§Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'emailLabel': 'Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â±Ã™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â¥Ã™â€žÃ™Æ’Ã˜ÂªÃ˜Â±Ã™Ë†Ã™â€ Ã™Å ',
      'selectCategoryToViewMap': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã™ÂÃ˜Â¦Ã˜Â© Ã™â€žÃ˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Å Ã˜Â·Ã˜Â©',
      'errorTitle': 'Ã˜Â®Ã˜Â·Ã˜Â£',
      'copyLink': 'Ã™â€ Ã˜Â³Ã˜Â® Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â§Ã˜Â¨Ã˜Â·',
      'shareVia': 'Ã™â€¦Ã˜Â´Ã˜Â§Ã˜Â±Ã™Æ’Ã˜Â© Ã˜Â¹Ã˜Â¨Ã˜Â±...',
      'showQrCode': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â±Ã™â€¦Ã˜Â² QR',
      'linkCopied': 'Ã˜ÂªÃ™â€¦ Ã™â€ Ã˜Â³Ã˜Â® Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â§Ã˜Â¨Ã˜Â·',
      'checkThisProduct': 'Ã˜Â§Ã˜Â·Ã™â€žÃ˜Â¹ Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'enableNotifications': 'Ã˜ÂªÃ™ÂÃ˜Â¹Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'notificationPermissionPrompt':
          'Ã™â€žÃ˜ÂªÃ™â€žÃ™â€šÃ™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€¡Ã™â€¦Ã˜Â© Ã˜Â­Ã™Ë†Ã™â€ž Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Æ’ Ã™Ë†Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€žÃ™Æ’Ã˜Å’ Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ™ÂÃ˜Â¹Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€žÃ˜ÂªÃ˜Â·Ã˜Â¨Ã™Å Ã™â€š MyAgoraz.',
      'notNow': 'Ã™â€žÃ™Å Ã˜Â³ Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'enable': 'Ã˜ÂªÃ™ÂÃ˜Â¹Ã™Å Ã™â€ž',
      'notificationPermissions': 'Ã˜Â£Ã˜Â°Ã™Ë†Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'notificationPermissionsRequired':
          'Ã˜Â£Ã˜Â°Ã™Ë†Ã™â€ Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€¦Ã˜Â·Ã™â€žÃ™Ë†Ã˜Â¨Ã˜Â© Ã™â€žÃ˜ÂªÃ™â€žÃ™â€šÃ™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™â€¡Ã™â€¦Ã˜Â©. Ã™Å Ã˜Â±Ã˜Â¬Ã™â€° Ã˜ÂªÃ™ÂÃ˜Â¹Ã™Å Ã™â€žÃ™â€¡Ã˜Â§ Ã™â€¦Ã™â€  Ã˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª Ã˜Â¬Ã™â€¡Ã˜Â§Ã˜Â²Ã™Æ’.',
      'openSettings': 'Ã™ÂÃ˜ÂªÃ˜Â­ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª',
      'notificationsEnabled': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€¦Ã™ÂÃ˜Â¹Ã™â€žÃ˜Â©',
      'notificationsDisabled': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€¦Ã˜Â¹Ã˜Â·Ã™â€žÃ˜Â©',
      'notificationPermissionNotDetermined': 'Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ™â€¦ Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â¯ Ã˜Â¥Ã˜Â°Ã™â€  Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª',
      'provisionalNotificationsEnabled': 'Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â´Ã˜Â¹Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¤Ã™â€šÃ˜ÂªÃ˜Â© Ã™â€¦Ã™ÂÃ˜Â¹Ã™â€žÃ˜Â©',
      'browseCuratedPicksNearby': 'Ã˜ÂªÃ˜ÂµÃ™ÂÃ˜Â­ Ã˜Â§Ã˜Â®Ã˜ÂªÃ™Å Ã˜Â§Ã˜Â±Ã˜Â§Ã˜Âª Ã™â€¦Ã™â€ Ã˜Â³Ã™â€šÃ˜Â© Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â© Ã™â€¦Ã™â€ Ã™Æ’',
      'recommendationForYou': 'Ã˜Â§Ã™â€šÃ˜ÂªÃ˜Â±Ã˜Â§Ã˜Â­Ã˜Â§Ã˜Âª Ã™â€žÃ™Æ’',
      'noRankingsAvailable': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜ÂªÃ˜ÂµÃ™â€ Ã™Å Ã™ÂÃ˜Â§Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©',
      'agoraRatings': 'Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª Ã˜Â£Ã˜ÂºÃ™Ë†Ã˜Â±Ã˜Â§',
      'viewAll': 'Ã˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ™Æ’Ã™â€ž',
      'freshRecommendationsWillAppearHereAsNearbyStoresGoLive':
          'Ã˜Â³Ã˜ÂªÃ˜Â¸Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯Ã˜Â© Ã™â€¡Ã™â€ Ã˜Â§ Ã˜Â¹Ã™â€ Ã˜Â¯Ã™â€¦Ã˜Â§ Ã˜ÂªÃ˜ÂµÃ˜Â¨Ã˜Â­ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â© Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©.',
      'storesUnavailable': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­Ã˜Â©',
      'couldNotLoadStoreRecommendationsRightNow':
          'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â­Ã˜Â§Ã™â€žÃ™Å Ã˜Â§Ã™â€¹.',
      'updatedSuccessfully': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã˜Â¨Ã™â€ Ã˜Â¬Ã˜Â§Ã˜Â­',
      'orderTrackingComingSoon': 'Ã˜ÂªÃ˜ÂªÃ˜Â¨Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ Ã˜Â³Ã™Å Ã˜ÂªÃ™Ë†Ã™ÂÃ˜Â± Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â§Ã™â€¹',
      'orderDetailsComingSoon': 'Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ Ã˜Â³Ã˜ÂªÃ˜ÂªÃ™Ë†Ã™ÂÃ˜Â± Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â§Ã™â€¹',
      'unableToLoadOrders': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'productNotAvailable': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'storeUnavailable': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'noDeliveryAddressAdded': 'Ã™â€žÃ™â€¦ Ã˜ÂªÃ˜ÂªÃ™â€¦ Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã˜Â¹Ã™â€ Ã™Ë†Ã˜Â§Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      'delivery': 'Ã˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž',
      'pickup': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ˜Â§Ã™â€¦',
      'cash': 'Ã™Æ’Ã˜Â§Ã˜Â´',
      'card': 'Ã˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â©',
      'online': 'Ã˜Â£Ã™Ë†Ã™â€ Ã™â€žÃ˜Â§Ã™Å Ã™â€ ',
      'wallet': 'Ã™â€¦Ã˜Â­Ã™ÂÃ˜Â¸Ã˜Â©',
      'confirmed': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â£Ã™Æ’Ã™Å Ã˜Â¯',
      // Ã˜Â´Ã˜Â§Ã˜Â´Ã˜Â© 1a Ã¢â‚¬â€ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ (Ã™Ë†Ã˜Â§Ã˜Â¬Ã™â€¡Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â£Ã™Ë†Ã™â€žÃ™â€° + Ã˜Â³Ã™â€žÃ™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â§Ã™ÂÃ˜Â³Ã˜Â©).
      'rankedUpdatingLive': 'Ã˜ÂªÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â« Ã™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â±',
      'rankedInCity': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã™ÂÃ™Å  {city}',
      'rankedLiveTitle': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â±',
      'rankedEarnedByReviews': 'Ã™â€¦Ã™Æ’Ã˜ÂªÃ˜Â³Ã˜Â¨ Ã˜Â¨Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜ÂªÃ˜Å’ Ã™â€žÃ˜Â§ Ã˜Â¨Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¹Ã™â€žÃ˜Â§Ã™â€ Ã˜Â§Ã˜Âª',
      'rankedChasingTopSpot': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â§Ã™ÂÃ˜Â³Ã˜Â© Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜ÂµÃ˜Â¯Ã˜Â§Ã˜Â±Ã˜Â©',
      'rankedTopCount': 'Ã˜Â£Ã™ÂÃ˜Â¶Ã™â€ž {count}',
      'rankedGoldTier': 'Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â°Ã™â€¡Ã˜Â¨Ã™Å Ã˜Â©',
      'rankedRatingFullStrength': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã˜Â¨Ã™Æ’Ã˜Â§Ã™â€¦Ã™â€ž Ã™Ë†Ã˜Â²Ã™â€ Ã™â€¡',
      'rankedRatingBuilding': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã™â€šÃ™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜ÂªÃ™Æ’Ã™Ë†Ã™Å Ã™â€ ',
      'rankedReviewCountOne': 'Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'rankedReviewCountOther': '{count} Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'rankedBuildingTrust': 'Ã™Å Ã˜Â¨Ã™â€ Ã™Å  Ã˜Â§Ã™â€žÃ˜Â«Ã™â€šÃ˜Â©',
      'rankedNotRatedYet': 'Ã™â€žÃ™â€¦ Ã™Å Ã™ÂÃ™â€šÃ™Å Ã™Å½Ã™â€˜Ã™â€¦ Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'rankedJustMoved': 'Ã˜ÂªÃ˜Â­Ã˜Â±Ã™Æ’ Ã™â€žÃ™â€žÃ˜ÂªÃ™Ë†',
      'rankedHoldingPosition': 'Ã™Å Ã˜Â­Ã˜Â§Ã™ÂÃ˜Â¸ Ã˜Â¹Ã™â€žÃ™â€° Ã™â€¦Ã˜Â±Ã™Æ’Ã˜Â²Ã™â€¡',
      'rankedNoChallengersYet': 'Ã™â€žÃ˜Â§ Ã™Å Ã™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã™â€ Ã˜Â§Ã™ÂÃ˜Â³Ã™Ë†Ã™â€  Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'rankedNoChallengersBody':
          'Ã™â€¡Ã˜Â°Ã˜Â§ Ã™â€¡Ã™Ë† Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™Ë†Ã˜Â­Ã™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â±Ã˜ÂªÃ™Å½Ã™â€˜Ã˜Â¨ Ã™â€¡Ã™â€ Ã˜Â§ Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ . Ã™Å Ã™â€¦Ã˜ÂªÃ™â€žÃ˜Â¦ Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ™â€¦ Ã™Æ’Ã™â€žÃ™â€¦Ã˜Â§ Ã˜Â¬Ã™â€¦Ã˜Â¹Ã˜Âª Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€° Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª.',
      'rankedBoardEmptyTitle': 'Ã™â€žÃ˜Â§ Ã™Å Ã™Ë†Ã˜Â¬Ã˜Â¯ Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã™â€¡Ã™â€ Ã˜Â§ Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'rankedBoardEmptyBody':
          'Ã˜ÂªÃ˜Â¸Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ™â€žÃ™Ë†Ã˜Â­Ã˜Â© Ã˜Â¨Ã™â€¦Ã˜Â¬Ã˜Â±Ã˜Â¯ Ã˜Â£Ã™â€  Ã˜ÂªÃ˜Â¨Ã˜Â¯Ã˜Â£ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™ÂÃ™Å  Ã˜Â¬Ã™â€¦Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã˜Â§Ã˜Âª.',
      'rankedBoardUnavailable': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â± Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ .',
      'rankedSearchTooltip': 'Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â« Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'rankedFiltersTooltip': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã™Ë†Ã˜Â§Ã™â€žÃ˜ÂªÃ˜ÂµÃ™ÂÃ™Å Ã˜Â©',
      'rankedKmAway': '{km} Ã™Æ’Ã™â€¦',
      // Screen 1e Ã¢â‚¬â€ Near me, map-first.
      'nearMeSearchHint': 'Ã˜Â§Ã˜Â¨Ã˜Â­Ã˜Â« Ã˜Â¹Ã™â€  Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â© Ã™â€¦Ã™â€ Ã™Æ’',
      'nearMeSheetEyebrow': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â­Ã˜Â³Ã˜Â¨ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'nearMeStoreCountOne': 'Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'nearMeStoreCountOther': '{count} Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'nearMeLeaderLegend': 'Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â¨Ã™Ë†Ã˜Â³ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€¦Ã˜ÂªÃ™â€žÃ˜Â¦ Ã™Å Ã˜ÂªÃ˜ÂµÃ˜Â¯Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'nearMeNoDistances': 'Ã™ÂÃ˜Â¹Ã™â€˜Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹ Ã™â€žÃ˜Â¹Ã˜Â±Ã˜Â¶ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â§Ã™ÂÃ˜Â§Ã˜Âª',
      'nearMeNoMappedStores': 'Ã™â€žÃ˜Â§ Ã™Å Ã™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã™â€¡Ã™â€ Ã˜Â§ Ã™â€žÃ™â€¡ Ã˜Â¥Ã˜Â­Ã˜Â¯Ã˜Â§Ã˜Â«Ã™Å Ã˜Â§Ã˜Âª Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Å Ã˜Â·Ã˜Â© Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      // Screen 2i Ã¢â‚¬â€ onboarding, role selection.
      'roleWhichSideTitle': 'Ã™ÂÃ™Å  Ã˜Â£Ã™Å  Ã˜Â¬Ã˜Â§Ã™â€ Ã˜Â¨ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â³Ã™Ë†Ã™â€š Ã˜Â£Ã™â€ Ã˜ÂªÃ˜Å¸',
      'roleSwitchLaterBody':
          'Ã™Å Ã™â€¦Ã™Æ’Ã™â€ Ã™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã™â€žÃ˜Â§Ã˜Â­Ã™â€šÃ˜Â§Ã™â€¹. Ã™â€¡Ã˜Â°Ã˜Â§ Ã™Å Ã˜Â­Ã˜Â¯Ã˜Â¯ Ã™ÂÃ™â€šÃ˜Â· Ã™â€¦Ã˜Â§ Ã˜ÂªÃ˜Â±Ã˜Â§Ã™â€¡ Ã˜Â£Ã™Ë†Ã™â€žÃ˜Â§Ã™â€¹.',
      'roleRunStoreTitle': 'Ã˜Â£Ã™â€ Ã˜Â§ Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'roleRunStoreBody':
          'Ã˜Â§Ã˜Â¸Ã™â€¡Ã˜Â± Ã™â€žÃ™â€žÃ™â€¦Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€šÃ™Å Ã™â€  Ã˜Â¹Ã˜Â¨Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã˜Å’ Ã™Ë†Ã˜Â§Ã™â€ Ã˜Â´Ã˜Â± Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã˜Â¬Ã˜Â²Ã˜Å’ Ã™Ë†Ã˜Â£Ã˜Â¯Ã˜Â± Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Æ’ Ã™â€¦Ã™â€  Ã˜Â£Ã™Ë†Ã™â€žÃ™â€¡Ã˜Â§ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â¢Ã˜Â®Ã˜Â±Ã™â€¡Ã˜Â§.',
      'roleShopTitle': 'Ã˜Â£Ã™â€ Ã˜Â§ Ã™â€¡Ã™â€ Ã˜Â§ Ã™â€žÃ™â€žÃ˜ÂªÃ˜Â³Ã™Ë†Ã™â€š',
      'roleShopBody':
          'Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â± Ã™â€žÃ™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ™â€šÃ˜Â±Ã™Å Ã˜Â¨Ã˜Â©Ã˜Å’ Ã™Ë†Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹ Ã™â€¦Ã˜Â§ Ã™Å Ã˜Â¹Ã˜Â¬Ã˜Â¨Ã™Æ’ Ã™â€¦Ã™â€ Ã™â€¡Ã˜Â§Ã˜Å’ Ã™Ë†Ã˜Â§Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€žÃ˜Â§Ã™â€¹ Ã˜Â£Ã™Ë† Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ™â€¦ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.',
      'roleContinueLabel': 'Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â©',
      'roleChooseOneHint': 'Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â± Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â§Ã™â€¹ Ã™â€žÃ™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â©.',
      'roleContinueAsShopper': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã™Æ’Ã™â€¦Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€š',
      'roleContinueAsStore': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¨Ã˜Â¹Ã˜Â© Ã™Æ’Ã˜ÂµÃ˜Â§Ã˜Â­Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'roleNextForShopper': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã™â€žÃ™Å : Ã˜Â§Ã˜Â³Ã™â€¦Ã™Æ’ Ã™Ë†Ã˜Â±Ã™â€šÃ™â€¦ Ã™â€¡Ã˜Â§Ã˜ÂªÃ™ÂÃ™Æ’ Ã™Ë†Ã˜ÂµÃ™Ë†Ã˜Â±Ã˜Â© Ã˜Â¥Ã™â€  Ã˜Â£Ã˜Â±Ã˜Â¯Ã˜Âª.',
      'roleNextForStore': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â§Ã™â€žÃ™Å : Ã˜Â§Ã˜Â³Ã™â€¦ Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’ Ã™Ë†Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹Ã™â€¡ Ã™Ë†Ã˜Â³Ã˜Â§Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â¹Ã™â€¦Ã™â€ž.',
      'rolePreparingTitle': 'Ã™â€ Ã˜Â¬Ã™â€¡Ã™â€˜Ã˜Â² Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’',
      'rolePreparingBody': 'Ã™â€ Ã˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â¯Ã™Ë†Ã˜Â±Ã™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸ Ã™â€šÃ˜Â¨Ã™â€ž Ã˜Â£Ã™â€  Ã™â€ Ã˜Â³Ã˜Â£Ã™â€žÃ™Æ’ Ã˜Â£Ã™Å  Ã˜Â´Ã™Å Ã˜Â¡.',
      'roleVerifyFailedTitle': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’ Ã˜Â­Ã˜ÂªÃ™â€° Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'roleVerifyFailedBody':
          'Ã˜Â£Ã˜Â¹Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™Ë†Ã˜Â³Ã™â€ Ã˜Â¬Ã™â€žÃ˜Â¨ Ã™â€¦Ã™â€žÃ™ÂÃ™Æ’ Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°. Ã™â€žÃ™â€¦ Ã™Å Ã™ÂÃ˜Â­Ã™ÂÃ˜Â¸ Ã˜Â£Ã™Å  Ã˜Â´Ã™Å Ã˜Â¡.',
      'roleWelcomeBackTitle': 'Ã˜Â£Ã™â€¡Ã™â€žÃ˜Â§Ã™â€¹ Ã˜Â¨Ã˜Â¹Ã™Ë†Ã˜Â¯Ã˜ÂªÃ™Æ’',
      'roleWelcomeBackBody': 'Ã™â€žÃ™â€šÃ˜Â¯ Ã˜Â§Ã˜Â®Ã˜ÂªÃ˜Â±Ã˜Âª Ã™â€¦Ã™â€  Ã™â€šÃ˜Â¨Ã™â€ž. Ã™â€ Ã˜Â£Ã˜Â®Ã˜Â°Ã™Æ’ Ã˜Â¥Ã™â€žÃ™â€° Ã™â€¡Ã™â€ Ã˜Â§Ã™Æ’ Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ .',
      'roleSaveFailedTitle': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã˜Â®Ã˜ÂªÃ™Å Ã˜Â§Ã˜Â±Ã™Æ’',
      // Ã˜Â´Ã˜Â§Ã˜Â´Ã˜Â© 2b Ã¢â‚¬â€ Ã™â€¦Ã™â€žÃ™Â Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± (Ã˜Â§Ã™â€žÃ˜ÂºÃ™â€žÃ˜Â§Ã™ÂÃ˜Å’ Ã˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â±Ã™â€šÃ˜Â§Ã™â€¦Ã˜Å’ Ã˜Â£Ã˜Â²Ã˜Â±Ã˜Â§Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¬Ã˜Â±Ã˜Â§Ã˜Â¡Ã˜Â§Ã˜ÂªÃ˜Å’ Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ˜Â³Ã˜Â§Ã™â€¦).
      'storeRankEyebrow': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'storeScoreEyebrow': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'storeDistanceEyebrow': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â§Ã™ÂÃ˜Â©',
      'storeRankedInLive': 'Ã™ÂÃ™Å  {category}Ã˜Å’ Ã™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â±',
      'storeRankedOverallLive': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã™â€¦Ã˜Å’ Ã™â€¦Ã˜Â¨Ã˜Â§Ã˜Â´Ã˜Â±',
      'storeMovedUpThisMonth': 'Ã˜ÂµÃ˜Â¹Ã˜Â¯ {count} Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ˜Â´Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â§Ã˜Â¶Ã™Å ',
      'storeMovedDownThisMonth': 'Ã™â€ Ã˜Â²Ã™â€ž {count} Ã˜Â¹Ã™â€  Ã˜Â§Ã™â€žÃ˜Â´Ã™â€¡Ã˜Â± Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â§Ã˜Â¶Ã™Å ',
      'storeServiceDelivery': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™Ë†Ã˜ÂµÃ™Å Ã™â€ž Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'storeServiceInStore': 'Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã™ÂÃ™â€šÃ˜Â·',
      'storeChatAction': 'Ã™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â©',
      'storeKmUnit': 'Ã™Æ’Ã™â€¦',
      'storeChatUnavailable': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã™ÂÃ˜ÂªÃ˜Â­ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã˜Â¯Ã˜Â«Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ .',
      // Screen 1c Ã¢â‚¬â€ Search (products and stores, never mixed).
      'searchSplitHint': 'Ã˜Â§Ã˜Â¨Ã˜Â­Ã˜Â« Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™Ë†Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'searchClearQuery': 'Ã™â€¦Ã˜Â³Ã˜Â­ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â«',
      'searchSegmentProducts': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª',
      'searchSegmentStores': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±',
      'searchCountsSummary': '{products} Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã‚Â· {stores} Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'searchOrderBestRanked': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€žÃ™â€° Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã™â€¹Ã˜Â§',
      'searchOrderNewest': 'Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â­Ã˜Â¯Ã˜Â«',
      'searchOrderPriceLowHigh': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±: Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ™â€ž Ã˜Â£Ã™Ë†Ã™â€žÃ˜Â§Ã™â€¹',
      'searchOrderPriceHighLow': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±: Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â£Ã™Ë†Ã™â€žÃ˜Â§Ã™â€¹',
      'searchOrderTooltip': 'Ã˜ÂªÃ˜ÂºÃ™Å Ã™Å Ã˜Â± Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'searchFilterPrice': 'Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±',
      'searchFilterCategory': 'Ã˜Â§Ã™â€žÃ™ÂÃ˜Â¦Ã˜Â©',
      'searchFilterLocation': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™Ë†Ã™â€šÃ˜Â¹',
      'searchPriceUnder': 'Ã˜Â£Ã™â€šÃ™â€ž Ã™â€¦Ã™â€  {max} Ã˜Â¬.Ã™â€¦',
      'searchPriceBetween': '{min}Ã¢â‚¬â€œ{max} Ã˜Â¬.Ã™â€¦',
      'searchClearFilter': 'Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© {filter}',
      'searchPromotedEyebrow': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€žÃ™â€° Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã™â€¹Ã˜Â§ Ã™â€žÃ™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â«',
      'searchPromotedRankInCategory': 'Ã™ÂÃ™Å  {category}',
      'searchPromotedRankOverall': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â§Ã™â€¦',
      'searchOpenStore': 'Ã˜Â§Ã™ÂÃ˜ÂªÃ˜Â­',
      'searchStoreMatchesOne': 'Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯ Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€š',
      'searchStoreMatchesOther': '{count} Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€š',
      'searchStoreMatchedByName': 'Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€š Ã˜Â¨Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã™â€¦',
      'searchStoreUnranked': 'Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂµÃ™â€ Ã™â€˜Ã™Â Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'searchNoProductsTitle': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€šÃ˜Â©',
      'searchNoProductsBody':
          'Ã™â€¦Ã˜Â§ Ã˜Â²Ã˜Â§Ã™â€žÃ˜Âª Ã™â€¡Ã™â€ Ã˜Â§Ã™Æ’ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€šÃ˜Â© Ã™â€žÃ™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â«. Ã˜Â§Ã™â€ Ã˜ÂªÃ™â€šÃ™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€žÃ™â€¦Ã˜Â¹Ã˜Â±Ã™ÂÃ˜ÂªÃ™â€¡Ã˜Â§.',
      'searchNoStoresTitle': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â± Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€šÃ˜Â©',
      'searchNoStoresBody':
          'Ã™â€¦Ã˜Â§ Ã˜Â²Ã˜Â§Ã™â€žÃ˜Âª Ã™â€¡Ã™â€ Ã˜Â§Ã™Æ’ Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€¦Ã˜Â·Ã˜Â§Ã˜Â¨Ã™â€šÃ˜Â© Ã™â€žÃ™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â­Ã˜Â«. Ã˜Â§Ã™â€ Ã˜ÂªÃ™â€šÃ™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª Ã™â€žÃ˜Â¹Ã˜Â±Ã˜Â¶Ã™â€¡Ã˜Â§.',
      'searchNothingTitle': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã™â€ Ã˜ÂªÃ˜Â§Ã˜Â¦Ã˜Â¬',
      'searchNothingBody': 'Ã˜Â¬Ã˜Â±Ã™â€˜Ã˜Â¨ Ã™Æ’Ã™â€žÃ™â€¦Ã˜Â§Ã˜Âª Ã˜Â£Ã™â€šÃ™â€žÃ˜Å’ Ã˜Â£Ã™Ë† Ã˜Â£Ã˜Â²Ã™â€ž Ã˜Â£Ã˜Â­Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â´Ã˜Â­Ã˜Â§Ã˜Âª.',
      'searchResultsUnavailable': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€ Ã˜ÂªÃ˜Â§Ã˜Â¦Ã˜Â¬ Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ .',
      'searchAddToCartFailed': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â±Ã˜Âª Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ .',
      'searchAddToCartPending': 'Ã˜Â¬Ã˜Â§Ã˜Â±Ã™Â Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€šÃ™â€š Ã™â€¦Ã™â€  Ã˜Â¬Ã™â€žÃ˜Â³Ã˜ÂªÃ™Æ’Ã¢â‚¬Â¦',
      'storeProfileMissingTitle': 'Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'storeProfileMissingBody':
          'Ã™â€šÃ˜Â¯ Ã™Å Ã™Æ’Ã™Ë†Ã™â€  Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â§Ã˜Â¨Ã˜Â· Ã™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â§Ã™â€¹Ã˜Å’ Ã˜Â£Ã™Ë† Ã˜ÂªÃ™â€¦Ã˜Âª Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.',
      // Ã˜Â´Ã˜Â§Ã˜Â´Ã˜Â© 1d Ã¢â‚¬â€ Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ (Ã˜Â§Ã™â€žÃ˜ÂµÃ™Ë†Ã˜Â±Ã˜Â©Ã˜Å’ Ã˜Â§Ã™â€žÃ˜Â³Ã˜Â¹Ã˜Â±Ã˜Å’ Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã˜Å’ Ã˜Â´Ã˜Â±Ã™Å Ã˜Â· Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¬Ã˜Â±Ã˜Â§Ã˜Â¡Ã˜Â§Ã˜Âª).
      'productReviewsTile': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª',
      'productFromYou': 'Ã™â€¦Ã™â€  Ã™â€¦Ã™Ë†Ã™â€šÃ˜Â¹Ã™Æ’',
      'productStoreCityTile': 'Ã™â€¦Ã˜Â¯Ã™Å Ã™â€ Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'productBuyNow': 'Ã˜Â§Ã˜Â´Ã˜ÂªÃ˜Â±Ã™Â Ã˜Â§Ã™â€žÃ˜Â¢Ã™â€ ',
      'productInStock': 'Ã™â€¦Ã˜ÂªÃ™Ë†Ã™ÂÃ˜Â±',
      'productInStorePickup': 'Ã˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ˜Â§Ã™â€¦ Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'productNoDescription': 'Ã™â€žÃ™â€¦ Ã™Å Ã™Æ’Ã˜ÂªÃ˜Â¨ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â± Ã™Ë†Ã˜ÂµÃ™ÂÃ˜Â§Ã™â€¹ Ã™â€žÃ™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜Â¨Ã˜Â¹Ã˜Â¯.',
      'productLinkCopied': 'Ã˜ÂªÃ™â€¦ Ã™â€ Ã˜Â³Ã˜Â® Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â§Ã˜Â¨Ã˜Â·',
      'productSignInToSave': 'Ã˜Â³Ã˜Â¬Ã™â€˜Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â¯Ã˜Â®Ã™Ë†Ã™â€ž Ã™â€žÃ˜Â­Ã™ÂÃ˜Â¸ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬Ã˜Â§Ã˜Âª.',
      'productMissingTitle': 'Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬ Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã˜ÂªÃ˜Â§Ã˜Â­',
      'productMissingBody': 'Ã™â€šÃ˜Â¯ Ã™Å Ã™Æ’Ã™Ë†Ã™â€  Ã˜Â§Ã™â€žÃ˜Â±Ã˜Â§Ã˜Â¨Ã˜Â· Ã™â€šÃ˜Â¯Ã™Å Ã™â€¦Ã˜Â§Ã™â€¹Ã˜Å’ Ã˜Â£Ã™Ë† Ã˜ÂªÃ™â€¦Ã˜Âª Ã˜Â¥Ã˜Â²Ã˜Â§Ã™â€žÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬.',
      // Ã˜Â¥Ã˜ÂµÃ™â€žÃ˜Â§Ã˜Â­Ã˜Â§Ã˜Âª: Ã™â€¦Ã™ÂÃ˜ÂªÃ˜Â§Ã˜Â­Ã˜Â§ language Ã™Ë†theme Ã™â€žÃ™â€¦ Ã™Å Ã™Æ’Ã™Ë†Ã™â€ Ã˜Â§ Ã™ÂÃ™Å  Ã˜Â£Ã™Å  Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Å Ã˜Â·Ã˜ÂªÃ™Å Ã™â€ .
      // Ã™Ë†Ã™â€¦Ã™ÂÃ˜ÂªÃ˜Â§Ã˜Â­Ã˜Â§ settings Ã™Ë†myOrders Ã™â€¦Ã™Ë†Ã˜Â¬Ã™Ë†Ã˜Â¯Ã˜Â§Ã™â€  Ã˜Â¨Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â±Ã˜Â¨Ã™Å Ã˜Â© Ã˜Â£Ã˜Â¹Ã™â€žÃ˜Â§Ã™â€¡.
      'language': 'Ã˜Â§Ã™â€žÃ™â€žÃ˜ÂºÃ˜Â©',
      'theme': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¸Ã™â€¡Ã˜Â±',
      // Ã˜Â´Ã˜Â§Ã˜Â´Ã˜Â© 2g Ã¢â‚¬â€ Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Å  (Ã˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™ÂÃ˜Å’ Ã˜Â´Ã˜Â¨Ã™Æ’Ã˜Â© Ã˜Â§Ã™â€žÃ˜Â¨Ã˜Â·Ã˜Â§Ã™â€šÃ˜Â§Ã˜ÂªÃ˜Å’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜ÂªÃ˜Å’ Ã˜Â§Ã™â€žÃ˜Â¥Ã˜Â¹Ã˜Â¯Ã˜Â§Ã˜Â¯Ã˜Â§Ã˜Âª).
      'youEditAction': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž',
      'youAddYourName': 'Ã˜Â£Ã˜Â¶Ã™Â Ã˜Â§Ã˜Â³Ã™â€¦Ã™Æ’',
      'youFavouritesLabel': 'Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â©',
      'youSavedNone': 'Ã™â€žÃ˜Â§ Ã˜Â´Ã™Å Ã˜Â¡ Ã™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸ Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'youSavedOne': 'Ã˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'youSavedMany': '{count} Ã˜Â¹Ã™â€ Ã˜Â§Ã˜ÂµÃ˜Â± Ã™â€¦Ã˜Â­Ã™ÂÃ™Ë†Ã˜Â¸Ã˜Â©',
      'youOrdersActiveNone': 'Ã™â€žÃ˜Â§ Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã™â€ Ã˜Â´Ã˜Â·Ã˜Â©',
      'youOrdersActiveOne': 'Ã˜Â·Ã™â€žÃ˜Â¨ Ã™â€ Ã˜Â´Ã˜Â· Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'youOrdersActiveMany': '{count} Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã™â€ Ã˜Â´Ã˜Â·Ã˜Â©',
      'youCartNone': 'Ã˜Â§Ã™â€žÃ˜Â³Ã™â€žÃ˜Â© Ã™ÂÃ˜Â§Ã˜Â±Ã˜ÂºÃ˜Â©',
      'youCartOne': 'Ã˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'youCartMany': '{count} Ã˜Â¹Ã™â€ Ã˜Â§Ã˜ÂµÃ˜Â±',
      'youChatsNone': 'Ã™â€žÃ˜Â§ Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯',
      'youChatsOne': 'Ã˜Â±Ã˜Â³Ã˜Â§Ã™â€žÃ˜Â© Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â© Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡Ã˜Â©',
      'youChatsMany': '{count} Ã˜Â±Ã˜Â³Ã˜Â§Ã˜Â¦Ã™â€ž Ã˜ÂºÃ™Å Ã˜Â± Ã™â€¦Ã™â€šÃ˜Â±Ã™Ë†Ã˜Â¡Ã˜Â©',
      'youReviewsTitle': 'Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜ÂªÃ™Æ’ Ã˜ÂªÃ˜Â­Ã˜Â±Ã™â€˜Ã™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'youReviewsBody':
          '{reviews} Ã‚Â· Ã™Ë†Ã˜Â¬Ã˜Â¯Ã™â€¡Ã˜Â§ {helpful} Ã™â€¦Ã™â€  Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€šÃ™Å Ã™â€  Ã™â€¦Ã™ÂÃ™Å Ã˜Â¯Ã˜Â©Ã˜Å’ Ã™Ë†Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã˜Â­Ã˜ÂªÃ™ÂÃ˜Â³Ã˜Â¨ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜ÂªÃ™â€žÃ™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±.',
      'youReviewsBodyNoHelpful': '{reviews}Ã˜Å’ Ã™Ë†Ã˜ÂªÃ™ÂÃ˜Â­Ã˜ÂªÃ˜Â³Ã˜Â¨ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜ÂªÃ™â€žÃ™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â§Ã˜Â¬Ã˜Â±.',
      'youReviewsOneWritten': 'Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â© Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â© Ã™â€¦Ã™Æ’Ã˜ÂªÃ™Ë†Ã˜Â¨Ã˜Â©',
      'youReviewsManyWritten': '{count} Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã™â€¦Ã™Æ’Ã˜ÂªÃ™Ë†Ã˜Â¨Ã˜Â©',
      'youReviewsEmptyTitle': 'Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã™â€¡Ã™Å  Ã™â€¦Ã˜Â§ Ã™Å Ã˜Â­Ã˜Â±Ã™â€˜Ã™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'youReviewsEmptyBody':
          'Ã™â€žÃ™â€¦ Ã˜ÂªÃ™Æ’Ã˜ÂªÃ˜Â¨ Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯Ã˜Â© Ã˜Â¨Ã˜Â¹Ã˜Â¯. Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â© Ã˜Â¨Ã˜Â¹Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨ Ã˜ÂªÃ™ÂÃ˜Â­Ã˜ÂªÃ˜Â³Ã˜Â¨ Ã™ÂÃ™Å  Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â°Ã™â€žÃ™Æ’ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.',
      'youSwitchToBusiness': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â¨Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â¥Ã™â€žÃ™â€° Ã™Ë†Ã˜Â¶Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€¦Ã˜Â§Ã™â€ž',
      'youSignOutConfirmTitle': 'Ã˜ÂªÃ˜Â³Ã˜Â¬Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â®Ã˜Â±Ã™Ë†Ã˜Â¬Ã˜Å¸',
      'youSignOutConfirmBody': 'Ã˜ÂªÃ˜Â¨Ã™â€šÃ™â€° Ã™â€¦Ã™ÂÃ˜Â¶Ã™â€žÃ˜Â§Ã˜ÂªÃ™Æ’ Ã™Ë†Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜ÂªÃ™Æ’ Ã™Ë†Ã˜Â³Ã™â€žÃ˜ÂªÃ™Æ’ Ã˜Â¹Ã™â€žÃ™â€° Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’.',
      'youLoadFailedTitle': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã˜Â­Ã˜Â³Ã˜Â§Ã˜Â¨Ã™Æ’',
      'youLoadFailedBody': 'Ã˜Â£Ã˜Â¹Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™Ë†Ã˜Â³Ã™â€ Ã˜Â¬Ã™â€žÃ˜Â¨Ã™â€¡ Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°. Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ˜ÂºÃ™Å Ã˜Â± Ã˜Â£Ã™Å  Ã˜Â´Ã™Å Ã˜Â¡.',
      // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 2f, Orders Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
      'ordersTabActive': 'Ã™â€ Ã˜Â´Ã˜Â·Ã˜Â©',
      'ordersTabCompleted': 'Ã™â€¦Ã™Æ’Ã˜ÂªÃ™â€¦Ã™â€žÃ˜Â©',
      'ordersStatusPreparing': 'Ã™â€šÃ™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã˜Â¶Ã™Å Ã˜Â±',
      'ordersStatusOnTheWay': 'Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â±Ã™Å Ã™â€š',
      'ordersStagePlaced': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'ordersStagePickedUp': 'Ã˜ÂªÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â§Ã˜Â³Ã˜ÂªÃ™â€žÃ˜Â§Ã™â€¦',
      'ordersItemsOne': 'Ã˜Â¹Ã™â€ Ã˜ÂµÃ˜Â± Ã™Ë†Ã˜Â§Ã˜Â­Ã˜Â¯',
      'ordersItemsMany': '{count} Ã˜Â¹Ã™â€ Ã˜Â§Ã˜ÂµÃ˜Â±',
      'ordersActiveEmptyTitle': 'Ã™â€žÃ˜Â§ Ã˜ÂªÃ™Ë†Ã˜Â¬Ã˜Â¯ Ã˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â±Ã™Å Ã™â€š',
      'ordersActiveEmptyBody': 'Ã™Å Ã˜Â¸Ã™â€¡Ã˜Â± Ã™â€¡Ã™â€ Ã˜Â§ Ã˜ÂªÃ™â€šÃ˜Â¯Ã™â€˜Ã™â€¦ Ã˜Â£Ã™Å  Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜ÂªÃ™â€šÃ™Ë†Ã™â€¦ Ã˜Â¨Ã™â€¡ Ã˜Â­Ã˜ÂªÃ™â€° Ã™Å Ã˜ÂµÃ™â€ž Ã˜Â¥Ã™â€žÃ™Å Ã™Æ’.',
      'ordersCompletedEmptyTitle': 'Ã™â€žÃ™â€¦ Ã™Å Ã™Æ’Ã˜ÂªÃ™â€¦Ã™â€ž Ã˜Â£Ã™Å  Ã˜Â·Ã™â€žÃ˜Â¨ Ã˜Â¨Ã˜Â¹Ã˜Â¯',
      'ordersCompletedEmptyBody':
          'Ã˜ÂªÃ˜Â¨Ã™â€šÃ™â€° Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ˜ÂªÃ™Å  Ã™Ë†Ã˜ÂµÃ™â€žÃ˜Âª Ã™Ë†Ã˜Â§Ã™â€žÃ˜ÂªÃ™Å  Ã˜Â£Ã™ÂÃ™â€žÃ˜ÂºÃ™Å Ã˜Âª Ã™â€¡Ã™â€ Ã˜Â§Ã˜Å’ Ã™â€¦Ã˜Â¹ Ã™â€¦Ã˜Â§ Ã˜Â¯Ã™ÂÃ˜Â¹Ã˜ÂªÃ™â€¡.',
      'ordersDetailsTitle': 'Ã˜ÂªÃ™ÂÃ˜Â§Ã˜ÂµÃ™Å Ã™â€ž Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'ordersReferenceLabel': 'Ã˜Â±Ã™â€šÃ™â€¦ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨',
      'ordersPaymentLabel': 'Ã˜Â§Ã™â€žÃ˜Â¯Ã™ÂÃ˜Â¹',
      'ordersNoTimelineForCancelled': 'Ã˜ÂªÃ™â€¦ Ã˜Â¥Ã™â€žÃ˜ÂºÃ˜Â§Ã˜Â¡ Ã™â€¡Ã˜Â°Ã˜Â§ Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨.',
      // Ã˜Â§Ã™â€žÃ˜Â´Ã˜Â§Ã˜Â´Ã˜Â© 2h Ã¢â‚¬â€ Ã™â€žÃ™Ë†Ã˜Â­Ã˜Â© Ã˜ÂªÃ˜Â­Ã™Æ’Ã™â€¦ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±.
      'dashboardModeEyebrow': 'Ã™Ë†Ã˜Â¶Ã˜Â¹ Ã˜Â§Ã™â€žÃ˜Â£Ã˜Â¹Ã™â€¦Ã˜Â§Ã™â€ž',
      'dashboardSwitchToShopping': 'Ã˜Â§Ã™â€žÃ˜Â¹Ã™Ë†Ã˜Â¯Ã˜Â© Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â³Ã™Ë†Ã™â€š',
      'dashboardYourStore': 'Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’',
      'dashboardRankEyebrow': 'Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã™Æ’',
      'dashboardRankedIn': 'Ã™ÂÃ™Å  {category}',
      'dashboardRankedOverall': 'Ã˜Â¥Ã˜Â¬Ã™â€¦Ã˜Â§Ã™â€žÃ˜Â§Ã™â€¹',
      'dashboardScoreEyebrow': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'dashboardOutOfFive': 'Ã™â€¦Ã™â€  5.0',
      'dashboardOrdersEyebrow': 'Ã˜Â§Ã™â€žÃ˜Â·Ã™â€žÃ˜Â¨Ã˜Â§Ã˜Âª',
      'dashboardToday': 'Ã˜Â§Ã™â€žÃ™Å Ã™Ë†Ã™â€¦',
      'dashboardClimbTitle': 'Ã™Æ’Ã™Å Ã™Â Ã˜ÂªÃ˜Â±Ã˜ÂªÃ™â€šÃ™Å  Ã™â€¦Ã™â€  #{rank}',
      'dashboardClimbTitleUnranked': 'Ã™Æ’Ã™Å Ã™Â Ã™Å Ã˜Â¹Ã™â€¦Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨',
      'dashboardRatingWeightTerm': 'Ã™Ë†Ã˜Â²Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦',
      'dashboardRatingWeightNote':
          'Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦Ã™Æ’ {score} Ã™Å Ã™ÂÃ˜Â­Ã˜ÂªÃ˜Â³Ã˜Â¨ Ã˜Â¨Ã˜Â¬Ã˜Â²Ã˜Â¡ Ã™â€¦Ã™â€  Ã™Ë†Ã˜Â²Ã™â€ Ã™â€¡ Ã˜Â­Ã˜ÂªÃ™â€° Ã˜ÂªÃ˜Â³Ã˜Â¹ Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã¢â‚¬â€ Ã˜Â¨Ã™â€šÃ™Å Ã˜Âª {count}.',
      'dashboardFreshnessTerm': 'Ã™â€¦Ã™Æ’Ã˜Â§Ã™ÂÃ˜Â£Ã˜Â© Ã˜Â§Ã™â€žÃ™â€ Ã˜Â´Ã˜Â§Ã˜Â· Ã˜Â§Ã™â€žÃ˜Â­Ã˜Â¯Ã™Å Ã˜Â«',
      'dashboardHelpfulnessTerm': 'Ã™â€¦Ã™Æ’Ã˜Â§Ã™ÂÃ˜Â£Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã™ÂÃ™Å Ã˜Â¯Ã˜Â©',
      'dashboardOfWord': 'Ã™â€¦Ã™â€ ',
      'dashboardOfCap': '{value} Ã™â€¦Ã™â€  {cap}',
      'dashboardGainRatingWeight':
          'Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â± Ã™â€¦Ã™Æ’Ã˜Â³Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¨Ã™â€šÃ™Â Ã™â€žÃ™Æ’ Ã™â€¡Ã™Ë† Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª. Ã˜Â¹Ã™â€ Ã˜Â¯ Ã˜ÂªÃ˜Â³Ã˜Â¹ Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã™Å Ã˜Â­Ã™â€¦Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã™Ë†Ã˜Â²Ã™â€ Ã™â€¡ Ã˜Â§Ã™â€žÃ™Æ’Ã˜Â§Ã™â€¦Ã™â€ž Ã™ÂÃ™Å  Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨Ã˜Å’ Ã™Ë†Ã˜ÂªÃ˜Â­Ã˜ÂªÃ˜Â§Ã˜Â¬ {count} Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°.',
      'dashboardGainHelpfulness':
          'Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â± Ã™â€¦Ã™Æ’Ã˜Â³Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¨Ã™â€šÃ™Â Ã™â€žÃ™Æ’ Ã™â€¡Ã™Ë† Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã™Å Ã˜ÂµÃ™ÂÃ™â€¡Ã˜Â§ Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â³Ã™Ë†Ã™â€šÃ™Ë†Ã™â€  Ã˜Â¨Ã˜Â£Ã™â€ Ã™â€¡Ã˜Â§ Ã™â€¦Ã™ÂÃ™Å Ã˜Â¯Ã˜Â©. Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â¯Ã˜Â¯ Ã™Ë†Ã˜Â­Ã˜Â¯Ã™â€¡ Ã™â€žÃ™â€  Ã™Å Ã™ÂÃ™Å Ã˜Â¯ Ã¢â‚¬â€ Ã™Ë†Ã˜Â²Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã˜Â¨Ã™â€žÃ˜Âº Ã˜Â­Ã˜Â¯Ã™â€¡ Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ˜ÂµÃ™â€° Ã˜Â¹Ã™â€ Ã˜Â¯ {count} Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â©.',
      'dashboardGainFreshness':
          'Ã˜Â£Ã™Æ’Ã˜Â¨Ã˜Â± Ã™â€¦Ã™Æ’Ã˜Â³Ã˜Â¨ Ã™â€¦Ã˜ÂªÃ˜Â¨Ã™â€šÃ™Â Ã™â€žÃ™Æ’ Ã™â€¡Ã™Ë† Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â© Ã™â€¦Ã™Æ’Ã˜ÂªÃ™Ë†Ã˜Â¨Ã˜Â© Ã˜Â­Ã˜Â¯Ã™Å Ã˜Â«Ã˜Â§Ã™â€¹. Ã˜Â§Ã™â€žÃ˜Â¹Ã˜Â¯Ã˜Â¯ Ã™Ë†Ã˜Â­Ã˜Â¯Ã™â€¡ Ã™â€žÃ™â€  Ã™Å Ã™ÂÃ™Å Ã˜Â¯ Ã¢â‚¬â€ Ã™Ë†Ã˜Â²Ã™â€  Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã˜Â¨Ã™â€žÃ˜Âº Ã˜Â­Ã˜Â¯Ã™â€¡ Ã˜Â§Ã™â€žÃ˜Â£Ã™â€šÃ˜ÂµÃ™â€° Ã˜Â¹Ã™â€ Ã˜Â¯ {count} Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â©.',
      'dashboardGainNone':
          'Ã™Æ’Ã™â€ž Ã™â€¦Ã™Æ’Ã˜Â§Ã™ÂÃ˜Â¢Ã˜Âª Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â¹Ã˜Â§Ã˜Â¯Ã™â€žÃ˜Â© Ã˜Â¨Ã™â€žÃ˜ÂºÃ˜Âª Ã˜Â³Ã™â€šÃ™ÂÃ™â€¡Ã˜Â§. Ã™â€¦Ã™â€  Ã™â€¡Ã™â€ Ã˜Â§ Ã™â€žÃ˜Â§ Ã™Å Ã˜ÂªÃ˜Â­Ã˜Â±Ã™Æ’ Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã˜Â¥Ã™â€žÃ˜Â§ Ã˜Â¨Ã™â€¦Ã˜ÂªÃ™Ë†Ã˜Â³Ã˜Â· Ã˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã˜Â£Ã˜Â¹Ã™â€žÃ™â€°.',
      'dashboardNoReviewsBody':
          'Ã™â€žÃ™â€¦ Ã™Å Ã™ÂÃ™â€šÃ™Å½Ã˜Â³ Ã˜Â´Ã™Å Ã˜Â¡ Ã˜Â¨Ã˜Â¹Ã˜Â¯. Ã™Å Ã˜Â¨Ã˜Â¯Ã˜Â£ Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â±Ã˜ÂªÃ™Å Ã˜Â¨ Ã˜Â¨Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜ÂªÃ˜Å’ Ã™Ë†Ã˜Â¹Ã™â€ Ã˜Â¯ Ã˜ÂªÃ˜Â³Ã˜Â¹ Ã™â€¦Ã˜Â±Ã˜Â§Ã˜Â¬Ã˜Â¹Ã˜Â§Ã˜Âª Ã™Å Ã˜Â­Ã™â€¦Ã™â€ž Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€šÃ™Å Ã™Å Ã™â€¦ Ã™Ë†Ã˜Â²Ã™â€ Ã™â€¡ Ã˜Â§Ã™â€žÃ™Æ’Ã˜Â§Ã™â€¦Ã™â€ž Ã¢â‚¬â€ Ã˜ÂªÃ™â€žÃ™Æ’ Ã™â€¡Ã™Å  Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â³Ã˜Â§Ã™ÂÃ˜Â© Ã™Æ’Ã™â€žÃ™â€¡Ã˜Â§ Ã˜Â¥Ã™â€žÃ™â€° Ã˜Â§Ã™â€žÃ™â€¦Ã™â€ Ã˜Â§Ã™ÂÃ˜Â³Ã˜Â©.',
      'dashboardRunTheStore': 'Ã˜Â¥Ã˜Â¯Ã˜Â§Ã˜Â±Ã˜Â© Ã˜Â§Ã™â€žÃ™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±',
      'dashboardAddProduct': 'Ã˜Â¥Ã˜Â¶Ã˜Â§Ã™ÂÃ˜Â© Ã™â€¦Ã™â€ Ã˜ÂªÃ˜Â¬',
      'dashboardNewPost': 'Ã™â€¦Ã™â€ Ã˜Â´Ã™Ë†Ã˜Â± Ã˜Â¬Ã˜Â¯Ã™Å Ã˜Â¯',
      'dashboardAnalytics': 'Ã˜Â§Ã™â€žÃ˜ÂªÃ˜Â­Ã™â€žÃ™Å Ã™â€žÃ˜Â§Ã˜Âª',
      'dashboardEditProfile': 'Ã˜ÂªÃ˜Â¹Ã˜Â¯Ã™Å Ã™â€ž Ã˜Â§Ã™â€žÃ™â€¦Ã™â€žÃ™Â',
      'dashboardTables': 'Ã˜Â§Ã™â€žÃ˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â§Ã˜Âª',
      'dashboardOpenOrders': '{count} Ã™â€šÃ™Å Ã˜Â¯ Ã˜Â§Ã™â€žÃ˜ÂªÃ™â€ Ã™ÂÃ™Å Ã˜Â°',
      'dashboardUnavailableTitle': 'Ã˜ÂªÃ˜Â¹Ã˜Â°Ã˜Â± Ã˜ÂªÃ˜Â­Ã™â€¦Ã™Å Ã™â€ž Ã™â€¦Ã˜ÂªÃ˜Â¬Ã˜Â±Ã™Æ’',
      'dashboardUnavailableBody':
          'Ã˜Â£Ã˜Â¹Ã˜Â¯ Ã˜Â§Ã™â€žÃ™â€¦Ã˜Â­Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© Ã™Ë†Ã˜Â³Ã™â€ Ã˜Â¬Ã™â€žÃ˜Â¨Ã™â€¡ Ã™â€¦Ã˜Â±Ã˜Â© Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°. Ã™â€žÃ™â€¦ Ã™Å Ã˜ÂªÃ˜ÂºÃ™Å Ã˜Â± Ã˜Â£Ã™Å  Ã˜Â´Ã™Å Ã˜Â¡.',
    }
  };

  // Map-based translations
  String _translate(String key) {
    final langMap = _localizedValues[deviceLanguage] ?? _localizedValues['en'];
    return langMap?[key] ?? '';
  }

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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Feed, spec screen 2a Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  String get feedTabForYou => _translate('feedTabForYou');
  String get feedTabFollowing => _translate('feedTabFollowing');
  String get feedTabTopRanked => _translate('feedTabTopRanked');
  String get followStore => _translate('followStore');
  String get followingStore => _translate('followingStore');
  String get unfollowStore => _translate('unfollowStore');
  String get shopThisPost => _translate('shopThisPost');
  String get followingFeedEmpty => _translate('followingFeedEmpty');
  String get followingFeedSignedOut => _translate('followingFeedSignedOut');
  String get captionMore => _translate('captionMore');
  String get captionLess => _translate('captionLess');

  // Both keys existed in the en and ar maps with no getter, so nothing could
  // reach them.
  String get youAreOffline => _translate('youAreOffline');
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
  String get customerOrderHistoryHint => _translate('customerOrderHistoryHint');
  String get storeNoOrdersHint => _translate('storeNoOrdersHint');
  String get noStoresCategoryHint => _translate('noStoresCategoryHint');
  String get offlineBannerMessage => _translate('offlineBannerMessage');
  String get feed => _translate('feed');
  String get confirmDeleteProduct => _translate('confirmDeleteProduct');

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
      return '+$count Ã˜Â£Ã˜Â®Ã˜Â±Ã™â€°';
    }
    return '+$count more';
  }

  String qtyShort(int count) {
    if (deviceLanguage == 'ar') {
      return 'Ã˜Â§Ã™â€žÃ™Æ’Ã™â€¦Ã™Å Ã˜Â© $count';
    }
    return 'Qty $count';
  }

  String orderLabelWithNumber(String number) {
    if (deviceLanguage == 'ar') {
      return 'Ã˜Â·Ã™â€žÃ˜Â¨ #$number';
    }
    return 'Order #$number';
  }

  String welcomeToTableLabel(String tableNumber) {
    return _translate('welcomeToTable')
        .replaceAll('{tableNumber}', tableNumber);
  }

  String tableWithNumber(String tableNumber) {
    if (deviceLanguage == 'ar') {
      return 'Ã˜Â·Ã˜Â§Ã™Ë†Ã™â€žÃ˜Â© $tableNumber';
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
      return '$value Ã˜Â¯Ã™â€šÃ™Å Ã™â€šÃ˜Â©';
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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 1a Ã¢â‚¬â€ Ranked Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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

  // Screen 2i Ã¢â‚¬â€ onboarding, role selection.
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

  String rankedInCity(String city) =>
      _translate('rankedInCity').replaceAll('{city}', city);

  String rankedTopCount(String count) =>
      _translate('rankedTopCount').replaceAll('{count}', count);

  String rankedReviewCount(int count, String formattedCount) {
    if (count == 1) return _translate('rankedReviewCountOne');
    return _translate('rankedReviewCountOther')
        .replaceAll('{count}', formattedCount);
  }

  String rankedKmAway(String km) =>
      _translate('rankedKmAway').replaceAll('{km}', km);

  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 1e Ã¢â‚¬â€ Near me, map-first Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  String get nearMeSearchHint => _translate('nearMeSearchHint');
  String get nearMeSheetEyebrow => _translate('nearMeSheetEyebrow');
  String get nearMeLeaderLegend => _translate('nearMeLeaderLegend');
  String get nearMeNoDistances => _translate('nearMeNoDistances');
  String get nearMeNoMappedStores => _translate('nearMeNoMappedStores');

  String nearMeStoreCount(int count, String formattedCount) {
    if (count == 1) return _translate('nearMeStoreCountOne');
    return _translate('nearMeStoreCountOther')
        .replaceAll('{count}', formattedCount);
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 2b Ã¢â‚¬â€ Store profile Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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

  // Screen 1c Ã¢â‚¬â€ Search (products and stores, never mixed).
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
  /// The rank numeral is *not* part of this string. It is a plate Ã¢â‚¬â€ Western
  /// digits at weight 900 in both languages Ã¢â‚¬â€ and embedding "#1" inside an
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
  String searchStoreMatches(int count, String formattedCount) {
    if (count == 1) return _translate('searchStoreMatchesOne');
    return _translate('searchStoreMatchesOther')
        .replaceAll('{count}', formattedCount);
  }

  String get searchStoreMatchedByName =>
      _translate('searchStoreMatchedByName');
  String get searchStoreUnranked => _translate('searchStoreUnranked');
  String get searchNoProductsTitle => _translate('searchNoProductsTitle');
  String get searchNoProductsBody => _translate('searchNoProductsBody');
  String get searchNoStoresTitle => _translate('searchNoStoresTitle');
  String get searchNoStoresBody => _translate('searchNoStoresBody');
  String get searchNothingTitle => _translate('searchNothingTitle');
  String get searchNothingBody => _translate('searchNothingBody');
  String get searchResultsUnavailable =>
      _translate('searchResultsUnavailable');
  String get searchAddToCartFailed => _translate('searchAddToCartFailed');
  String get searchAddToCartPending => _translate('searchAddToCartPending');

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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 1d Ã¢â‚¬â€ Product detail Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  String get productReviewsTile => _translate('productReviewsTile');
  String get productFromYou => _translate('productFromYou');
  String get productStoreCityTile => _translate('productStoreCityTile');
  String get productBuyNow => _translate('productBuyNow');
  String get productInStock => _translate('productInStock');
  String get productInStorePickup => _translate('productInStorePickup');
  String get productNoDescription => _translate('productNoDescription');
  String get productLinkCopied => _translate('productLinkCopied');
  String get productSignInToSave => _translate('productSignInToSave');
  String get productMissingTitle => _translate('productMissingTitle');
  String get productMissingBody => _translate('productMissingBody');
  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 2g Ã¢â‚¬â€ You Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 2h Ã¢â‚¬â€ Business dashboard Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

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

  /// [rank] arrives already formatted in Western digits Ã¢â‚¬â€ the spec keeps every
  /// rank numeral Latin in both languages, so this must not re-format it.
  String dashboardClimbTitle(String rank) =>
      _translate('dashboardClimbTitle').replaceAll('{rank}', rank);

  /// [count] follows the locale's digits (it reads as prose); [score] does not
  /// (it is the same numeral the SCORE tile shows).
  String dashboardRatingWeightNote(String count, String score) =>
      _translate('dashboardRatingWeightNote')
          .replaceAll('{count}', count)
          .replaceAll('{score}', score);

  /// The bonus and its ceiling, spelled out for assistive technology Ã¢â‚¬â€ the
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

  /// The four tile subtitles. Each carries an explicit zero, one and many
  /// form: this file has no plural machinery, and "1 items" is the kind of
  /// detail the redesign exists to stop shipping. [formattedCount] follows the
  /// locale's digits Ã¢â‚¬â€ these are prose, not rank numerals.
  ///
  /// The twelve keys are spelled out rather than assembled from a prefix. A
  /// key built by interpolation is invisible to the grep that checks a string
  /// appears three times Ã¢â‚¬â€ en map, ar map, getter Ã¢â‚¬â€ and that grep is the only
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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Screen 2f, Orders Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬

  /// Already in both maps Ã¢â‚¬â€ the getter was the missing third edit, which is
  /// the bug AGENT_BRIEF Ã‚Â§6 exists to stop. `orders.status` defaults to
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

  /// "2 items" under a store's name on an order card.
  ///
  /// No zero form: an order with no items is not an order, and the card drops
  /// the clause instead of saying "0 items" Ã¢â‚¬â€ see `orders_data.dart`. The two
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

  /// "6 reviews" / "One review" Ã¢â‚¬â€ the subject of [youReviewsImpact].
  String youReviewsWritten(int count, String formattedCount) =>
      count == 1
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
