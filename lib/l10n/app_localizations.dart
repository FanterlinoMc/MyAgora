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
      // â”€â”€ Feed, spec screen 2a â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
          'Follow a store and its posts land here. Nothing else changes â€” following is not the same as saving.',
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
      'likePost': 'Like',
      'unlikePost': 'Unlike',
      'sharePost': 'Share',
      'checkOutThisPost': 'Check out this store on MyAgoraz',
      'monthlyMovers': 'Monthly movers',
      'monthlyMoversSubtitle': 'Biggest rank changes since last month',
      // Shown for the first month after launch, and whenever a category has
      // too few stores for movement to mean anything. Explains *why* it is
      // empty â€” "no data" reads as broken.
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
      // Screen 1a â€” Ranked (hero storefront + ladder).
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
      // Screen 1e â€” Near me, map-first.
      'nearMeSearchHint': 'Search stores near you',
      'nearMeSheetEyebrow': 'Stores by rank',
      'nearMeStoreCountOne': '1 store',
      'nearMeStoreCountOther': '{count} stores',
      'nearMeLeaderLegend': 'The filled pin leads the ranking',
      'nearMeNoDistances': 'Turn on location to see distances',
      'nearMeNoMappedStores': 'No store here has map coordinates yet',
      // Screen 2i â€” onboarding, role selection.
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
      // Screen 2b â€” Store profile (cover, stat tiles, action pills, sections).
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
      // Screen 1d â€” Product detail (media, price, store standing, CTA dock).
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
      // string everywhere â€” including on the live Settings page. The settings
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
      // Screen 2g â€” You (profile card, tile grid, reviews callout, settings).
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
          '{reviews} written Â· {helpful} shoppers found them helpful, which counted toward those stores\' rank.',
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
      // Screen 1c â€” Search (products and stores, never mixed).
      'searchSplitHint': 'Search products and stores',
      'searchClearQuery': 'Clear search',
      'searchSegmentProducts': 'Products',
      'searchSegmentStores': 'Stores',
      'searchCountsSummary': '{products} products Â· {stores} stores',
      'searchOrderBestRanked': 'Best ranked',
      'searchOrderNewest': 'Newest',
      'searchOrderPriceLowHigh': 'Price: low first',
      'searchOrderPriceHighLow': 'Price: high first',
      'searchOrderTooltip': 'Change order',
      'searchFilterPrice': 'Price',
      'searchFilterCategory': 'Category',
      'searchFilterLocation': 'Location',
      'searchPriceUnder': 'Under {max} EGP',
      'searchPriceBetween': '{min}â€“{max} EGP',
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
      'searchAddToCartPending': 'Checking your sessionâ€¦',
      // â”€â”€ Screen 2f, Orders â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
      // Screen 2h â€” Business dashboard. The score formula as a growth tool.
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
          'Your {score} carries only part of its weight until nine reviews â€” {count} to go.',
      'dashboardFreshnessTerm': 'Recent-activity bonus',
      'dashboardHelpfulnessTerm': 'Helpful-review bonus',
      'dashboardOfWord': 'of',
      'dashboardOfCap': '{value} of {cap}',
      'dashboardGainRatingWeight':
          'Your biggest remaining gain is reviews. Nine is where a rating carries its full weight in the ranking, and you need {count} more.',
      'dashboardGainHelpfulness':
          'Your biggest remaining gain is reviews other shoppers mark helpful. Volume alone will not help â€” rating weight is already maxed at {count} reviews.',
      'dashboardGainFreshness':
          'Your biggest remaining gain is a review written recently. Volume alone will not help â€” rating weight is already maxed at {count} reviews.',
      'dashboardGainNone':
          'Every bonus in the formula is at its ceiling. From here the score moves only on a higher average rating.',
      'dashboardNoReviewsBody':
          'Nothing has been measured yet. Ranking starts with reviews, and nine is where a rating carries its full weight â€” that is the whole distance to competing.',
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
      'welcomeTitle': 'Ø£Ù‡Ù„Ø§Ù‹ Ø¨Ùƒ ÙÙŠ MyAgoraz',
      'welcomeSubtitle1': 'Ø§ÙƒØªØ´Ù. Ù‚Ø§Ø±Ù†. Ø§Ø·Ù„Ø¨ Ø¨Ø°ÙƒØ§Ø¡ Ø£ÙƒØ¨Ø±.',
      'welcomeSubtitle2':
          'Ø§Ø¹Ø«Ø± Ø¹Ù„Ù‰ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ø§Ù„Ù…ÙÙŠØ¯Ø© Ø¨Ø³Ø±Ø¹Ø©ØŒ ÙˆØ§Ø³ØªÙƒØ´Ù Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù‚Ø±ÙŠØ¨Ø©ØŒ ÙˆØªØ³ÙˆÙ‚ Ø¨Ø³Ù‡ÙˆÙ„Ø© Ø£ÙƒØ¨Ø±.',
      'signInIntroBody':
          'Ø³Ø¬Ù„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„ÙØªØ­ Ù…ÙˆØ¬Ø² Ø§Ù„Ø§ÙƒØªØ´Ø§Ù ÙˆØ§Ù„Ù…ÙØ¶Ù„Ø© ÙˆØ³Ø¬Ù„ Ø§Ù„Ø·Ù„Ø¨Ø§Øª ÙˆÙ…Ù„Ù Ø´Ø®ØµÙŠ ÙŠØ¬Ø¹Ù„ Ø§Ù„ØªØ·Ø¨ÙŠÙ‚ Ø£ÙƒØ«Ø± ÙØ§Ø¦Ø¯Ø© ÙÙŠ ÙƒÙ„ Ù…Ø±Ø© ØªØ¹ÙˆØ¯ ÙÙŠÙ‡Ø§.',
      'signInFeatureDiscover': 'Ø§ÙƒØªØ´Ù Ù…Ù†ØªØ¬Ø§Øª ÙˆÙ…ØªØ§Ø¬Ø± Ù‚Ø±ÙŠØ¨Ø©',
      'signInFeatureSave': 'Ø§Ø­ÙØ¸ Ù…Ø§ ÙŠÙ‡Ù…Ùƒ',
      'signInFeatureCheckout': 'Ø§Ø¯ÙØ¹ Ø¨Ø³Ù‡ÙˆÙ„Ø© Ø£ÙƒØ¨Ø±',
      'signInFooter':
          'ØªØ³Ø¬ÙŠÙ„ Ø¯Ø®ÙˆÙ„ ÙˆØ§Ø­Ø¯ ÙŠÙ…Ù†Ø­Ùƒ Ù…Ù„ÙÙƒ Ø§Ù„Ø´Ø®ØµÙŠ ÙˆØ·Ù„Ø¨Ø§ØªÙƒ ÙˆØªØ¬Ø±Ø¨Ø© Ø§ÙƒØªØ´Ø§Ù Ù…Ø®ØµØµØ© Ø¯Ø§Ø®Ù„ MyAgoraz.',
      'openingGoogleSignIn': 'Ø¬Ø§Ø±Ù ÙØªØ­ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø¹Ø¨Ø± Google...',
      'googleSignInOpenFailed':
          'ØªØ¹Ø°Ø± ÙØªØ­ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø¹Ø¨Ø± Google. ÙŠØ±Ø¬Ù‰ Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø§Ù„Ø§ØªØµØ§Ù„ ÙˆØ§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'customer': 'Ø¹Ù…ÙŠÙ„',
      'customerDesc': 'ØªØ³ÙˆÙ‚ØŒ Ø§ÙƒØªØ´Ù Ø§Ù„Ø¹Ø±ÙˆØ¶ØŒ ÙˆØ§Ø¯ÙØ¹ Ø¨Ø³Ù‡ÙˆÙ„Ø©.',
      'storeOwner': 'ØµØ§Ø­Ø¨ Ù…ØªØ¬Ø±',
      'storeOwnerDesc':
          'Ø£Ø¶Ù Ø§Ù„Ù…Ù†ØªØ¬Ø§ØªØŒ Ø£Ø¯ÙØ± Ø§Ù„Ø·Ù„Ø¨Ø§ØªØŒ ÙˆÙˆØµÙ„ Ø¥Ù„Ù‰ Ø§Ù„Ù…Ø²ÙŠØ¯ Ù…Ù† Ø§Ù„Ø¹Ù…Ù„Ø§Ø¡.',
      'choose': 'Ø§Ø®ØªÙŠØ§Ø±',
      'welcomeSignUp': 'Ù…Ø±Ø­Ø¨Ù‹Ø§ Ø¨Ùƒ ÙÙŠ MyAgoraz',
      'loginAsCustomer': 'Ø¬Ø§Ø±ÙŠ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ ÙƒØ¹Ù…ÙŠÙ„...',
      'loginAsStore': 'Ø¬Ø§Ø±ÙŠ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ ÙƒØµØ§Ø­Ø¨ Ù…ØªØ¬Ø±...',
      'customerButton': 'Ø¹Ù…ÙŠÙ„',
      'storeOwnerButton': 'ØµØ§Ø­Ø¨ Ù…ØªØ¬Ø±',
      'shopSmart': 'ØªØ³ÙˆÙ‚ Ø¨Ø°ÙƒØ§Ø¡ØŒ ØªØ³ÙˆÙ‚ Ù…Ø­Ù„ÙŠØ§Ù‹',
      'signUpWithGoogle': 'Ø§Ù„ØªØ³Ø¬ÙŠÙ„ Ø¨Ø§Ø³ØªØ®Ø¯Ø§Ù… Ø¬ÙˆØ¬Ù„',
      'addProduct': 'Ø¥Ø¶Ø§ÙØ© Ù…Ù†ØªØ¬',
      'editProduct': 'ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„Ù…Ù†ØªØ¬',
      'productName': 'Ø§Ù„Ø§Ø³Ù…',
      'businessName': 'Ø§Ø³Ù… Ø§Ù„Ø¹Ù…Ù„',
      'productDescription': 'Ø§Ù„ÙˆØµÙ',
      'enterDescription': 'Ø£Ø¯Ø®Ù„ ÙˆØµÙ Ø§Ù„Ù…Ù†ØªØ¬',
      'price': 'Ø§Ù„Ø³Ø¹Ø±',
      'enterPrice': 'Ø£Ø¯Ø®Ù„ Ø§Ù„Ø³Ø¹Ø±',
      'quantity': 'Ø§Ù„ÙƒÙ…ÙŠØ©',
      'enterQuantity': 'Ø£Ø¯Ø®Ù„ Ø§Ù„ÙƒÙ…ÙŠØ©',
      'createOffer': 'Ø¥Ù†Ø´Ø§Ø¡ Ø¹Ø±Ø¶',
      'offerDetails': 'ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø¹Ø±Ø¶',
      'updateStore': 'ØªØ­Ø¯ÙŠØ« Ø§Ù„Ù…ØªØ¬Ø±',
      'imageUploadFailed': 'ÙØ´Ù„ ØªØ­Ù…ÙŠÙ„ Ø§Ù„ØµÙˆØ±Ø©. ÙŠØ±Ø¬Ù‰ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'storeUpdatedSuccessfully': 'ØªÙ… ØªØ­Ø¯ÙŠØ« Ø§Ù„Ù…ØªØ¬Ø± Ø¨Ù†Ø¬Ø§Ø­!',
      'noChangesToUpdate': 'Ù„Ø§ ØªÙˆØ¬Ø¯ ØªØºÙŠÙŠØ±Ø§Øª Ù„Ù„ØªØ­Ø¯ÙŠØ«.',
      'failedToUpdateProduct': 'ÙØ´Ù„ ÙÙŠ ØªØ­Ø¯ÙŠØ« Ø§Ù„Ù…Ù†ØªØ¬: {error}',
      'incompleteProductData': 'Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ù…Ù†ØªØ¬ ØºÙŠØ± Ù…ÙƒØªÙ…Ù„Ø©!',
      'missingFieldsLabel': 'Ù…ÙÙ‚ÙˆØ¯: {fields}',
      'saveProduct': 'Ø­ÙØ¸ Ø§Ù„Ù…Ù†ØªØ¬',
      'describeOfferHint': 'ØµÙ Ø¹Ø±Ø¶Ùƒ (Ù…Ø«Ø§Ù„: Ø®ØµÙ… 20%)',
      'remove': 'Ø¥Ø²Ø§Ù„Ø©',
      'productSavedSuccessfully': 'ØªÙ… Ø­ÙØ¸ Ø§Ù„Ù…Ù†ØªØ¬ Ø¨Ù†Ø¬Ø§Ø­!',
      'visitStore': 'Ø²ÙŠØ§Ø±Ø© Ø§Ù„Ù…ØªØ¬Ø±',
      'addToCart': 'Ø£Ø¶Ù Ø¥Ù„Ù‰ Ø§Ù„Ø³Ù„Ø©',
      'checkout': 'Ø§Ù„Ø¯ÙØ¹',
      'savingProduct': 'Ø¬Ø§Ø±ÙŠ Ø­ÙØ¸ Ø§Ù„Ù…Ù†ØªØ¬...',
      'fillFields': 'ÙŠØ±Ø¬Ù‰ Ù…Ù„Ø¡ Ø¬Ù…ÙŠØ¹ Ø§Ù„Ø­Ù‚ÙˆÙ„ Ø§Ù„Ù…Ø·Ù„ÙˆØ¨Ø© Ø¨Ø´ÙƒÙ„ ØµØ­ÙŠØ­',
      'businessPhone': 'Ù‡Ø§ØªÙ Ø§Ù„Ø¹Ù…Ù„',
      'enterPhone': 'Ø£Ø¯Ø®Ù„ Ø±Ù‚Ù… Ø§Ù„Ù‡Ø§ØªÙ',
      'businessAddress': 'Ø¹Ù†ÙˆØ§Ù† Ø§Ù„Ø¹Ù…Ù„',
      'enterAddress': 'Ø£Ø¯Ø®Ù„ Ø¹Ù†ÙˆØ§Ù† Ø§Ù„Ø¹Ù…Ù„',
      'enter business details': 'Ø£Ø¯Ø®Ù„ ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø¹Ù…Ù„',
      'enterbusinessdetails': 'Ø£Ø¯Ø®Ù„ ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø¹Ù…Ù„',
      'city': 'Ø§Ù„Ù…Ø¯ÙŠÙ†Ø©',
      'enterCity': 'Ø£Ø¯Ø®Ù„ Ø§Ø³Ù… Ø§Ù„Ù…Ø¯ÙŠÙ†Ø©',
      'workingHours': 'Ø³Ø§Ø¹Ø§Øª Ø§Ù„Ø¹Ù…Ù„',
      'enterHours': 'Ù…Ø«Ø§Ù„: 9:00 ØµØ¨Ø§Ø­Ø§Ù‹ - 5:00 Ù…Ø³Ø§Ø¡Ù‹',
      'webAddress': 'Ø¹Ù†ÙˆØ§Ù† Ø§Ù„Ù…ÙˆÙ‚Ø¹',
      'enterWeb': 'https://example.com (Ø§Ø®ØªÙŠØ§Ø±ÙŠ)',
      'more': 'Ø§Ù„Ù…Ø²ÙŠØ¯',
      'categories': 'Ø§Ù„ÙØ¦Ø§Øª',
      'fashion': 'Ø§Ù„Ø£Ø²ÙŠØ§Ø¡',
      'techStores': 'Ù…ØªØ§Ø¬Ø± Ø§Ù„ØªÙ‚Ù†ÙŠØ©',
      'pets': 'Ø­ÙŠÙˆØ§Ù†Ø§Øª Ø§Ù„Ø£Ù„ÙŠÙØ©',
      'cinema': 'Ø§Ù„Ø³ÙŠÙ†Ù…Ø§',
      'hotAndNew': 'Ø¬Ø¯ÙŠØ¯ ÙˆØ±Ø§Ø¦Ø¬',
      'healthMedical': 'Ø§Ù„ØµØ­Ø© ÙˆØ§Ù„Ø·Ø¨',
      'homeRepair': 'Ø®Ø¯Ù…Ø§Øª Ø§Ù„Ù…Ù†Ø²Ù„ ÙˆØ§Ù„ØµÙŠØ§Ù†Ø©',
      'hotelTravel': 'Ø§Ù„ÙÙ†Ø§Ø¯Ù‚ ÙˆØ§Ù„Ø³ÙØ±',
      'localFlavor': 'Ø§Ù„Ù†ÙƒÙ‡Ø© Ø§Ù„Ù…Ø­Ù„ÙŠØ©',
      'restaurant': 'Ø§Ù„Ù…Ø·Ø§Ø¹Ù…',
      'eventPlanning': 'ØªØ®Ø·ÙŠØ· Ø§Ù„Ù…Ù†Ø§Ø³Ø¨Ø§Øª ÙˆØ§Ù„Ø®Ø¯Ù…Ø§Øª',
      'orders': 'Ø§Ù„Ø·Ù„Ø¨Ø§Øª',
      'myOrder': 'Ø·Ù„Ø¨Ø§ØªÙŠ',
      'cart': 'Ø§Ù„Ø³Ù„Ø©',
      'favorite': 'Ø§Ù„Ù…ÙØ¶Ù„Ø©',
      'chats': 'Ø§Ù„Ù…Ø­Ø§Ø¯Ø«Ø§Øª',
      'chatList': 'Ù‚Ø§Ø¦Ù…Ø© Ø§Ù„Ù…Ø­Ø§Ø¯Ø«Ø§Øª',
      'typeMessage': 'Ø§ÙƒØªØ¨ Ø±Ø³Ø§Ù„Ø©...',
      'noMessages': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø±Ø³Ø§Ø¦Ù„ Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†. Ø§Ø¨Ø¯Ø£ Ø§Ù„Ù…Ø­Ø§Ø¯Ø«Ø©!',
      'recentActivity': 'Ø§Ù„Ù†Ø´Ø§Ø· Ø§Ù„Ø£Ø®ÙŠØ±',
      'about': 'Ø¹Ù† Ø§Ù„Ù…ØªØ¬Ø±',
      'review': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ…Ø§Øª',
      'location': 'Ø§Ù„Ù…ÙˆÙ‚Ø¹',
      'trackOrder': 'ØªØªØ¨Ø¹ Ø§Ù„Ø·Ù„Ø¨',
      'details': 'Ø§Ù„ØªÙØ§ØµÙŠÙ„',
      'noStores': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…ØªØ§Ø¬Ø± Ù…ØªØ§Ø­Ø© ÙÙŠ Ù‡Ø°Ù‡ Ø§Ù„ÙØ¦Ø©',
      'refresh': 'ØªØ­Ø¯ÙŠØ«',
      'dismiss': 'Ø¥ØºÙ„Ø§Ù‚',
      'error': 'Ø®Ø·Ø£',
      'errorLoading': 'Ø®Ø·Ø£ ÙÙŠ ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ù…Ø­Ø§Ø¯Ø«Ø§Øª',
      'errorLoadingNotifications': 'Ø®Ø·Ø£ ÙÙŠ ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'myCart': 'Ø³Ù„Ø© Ø§Ù„Ù…Ø´ØªØ±ÙŠØ§Øª',
      'storeName': 'Ø§Ø³Ù… Ø§Ù„Ù…ØªØ¬Ø±',
      'currency': 'Ø¬.Ù…',
      'noImage': 'Ù„Ø§ ØªÙˆØ¬Ø¯ ØµÙˆØ±Ø©',
      'appTitle': 'Agroa',
      'searchHint': 'Ø§Ø¨Ø­Ø« Ø¹Ù† Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù‚Ø±ÙŠØ¨Ø©...',
      // near_me page specific
      'searchStoresHint': 'Ø§Ø¨Ø­Ø« Ø¹Ù† Ø§Ù„Ù…ØªØ§Ø¬Ø± ÙˆØ§Ù„ÙØ¦Ø§Øª ÙˆØ§Ù„Ù…ÙˆØ§Ù‚Ø¹',
      'discoverStores': 'Ø§Ø³ØªÙƒØ´Ø§Ù Ø£Ø¬ÙˆØ±Ø§',
      'list': 'Ù‚Ø§Ø¦Ù…Ø©',
      'map': 'Ø®Ø±ÙŠØ·Ø©',
      'storesLabel': 'Ø§Ù„Ù…ØªØ§Ø¬Ø±',
      'noStoresShort': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…ØªØ§Ø¬Ø±',
      'noStoresMatchYourSearch': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…ØªØ§Ø¬Ø± ØªØ·Ø§Ø¨Ù‚ Ø¨Ø­Ø«Ùƒ',
      'locateMe': 'ØªØ­Ø¯ÙŠØ¯ Ù…ÙˆÙ‚Ø¹ÙŠ',
      'storeProfile': 'Ù…Ù„Ù Ø§Ù„Ù…ØªØ¬Ø±',
      // enhanced_feed specific
      'commentsComingSoon': 'Ø§Ù„ØªØ¹Ù„ÙŠÙ‚Ø§Øª Ù‚Ø§Ø¯Ù…Ø© Ù‚Ø±ÙŠØ¨Ù‹Ø§',
      'shareComingSoon': 'Ø§Ù„Ù…Ø´Ø§Ø±ÙƒØ© Ù‚Ø§Ø¯Ù…Ø© Ù‚Ø±ÙŠØ¨Ù‹Ø§',
      'liked': 'ØªÙ… Ø§Ù„Ø¥Ø¹Ø¬Ø§Ø¨!',
      'moreOptionsComingSoon': 'Ø§Ù„Ù…Ø²ÙŠØ¯ Ù…Ù† Ø§Ù„Ø®ÙŠØ§Ø±Ø§Øª Ù‚Ø§Ø¯Ù…Ø© Ù‚Ø±ÙŠØ¨Ù‹Ø§',
      'youAreOffline': 'Ø£Ù†Øª Ø¨Ø¯ÙˆÙ† Ø§ØªØµØ§Ù„',
      'offlineConnectMessage': 'Ø§ØªØµÙ„ Ø¨Ø§Ù„Ø¥Ù†ØªØ±Ù†Øª Ù„Ù…Ø´Ø§Ù‡Ø¯Ø© Ø§Ù„ÙÙŠØ¯ÙŠÙˆÙ‡Ø§Øª',
      'retryConnection': 'Ø¥Ø¹Ø§Ø¯Ø© Ù…Ø­Ø§ÙˆÙ„Ø© Ø§Ù„Ø§ØªØµØ§Ù„',
      'backToFeed': 'Ø§Ù„Ø¹ÙˆØ¯Ø© Ø¥Ù„Ù‰ Ø§Ù„Ù…ÙˆØ¬Ø²',
      'loadingOptimizedVideo': 'Ø¬Ø§Ø±Ù ØªØ­Ù…ÙŠÙ„ Ø§Ù„ÙÙŠØ¯ÙŠÙˆ Ø§Ù„Ù…Ø­Ø³Ù‘Ù†...',
      'videoFailedToPlay': 'ÙØ´Ù„ ØªØ´ØºÙŠÙ„ Ø§Ù„ÙÙŠØ¯ÙŠÙˆ',
      'originalAudio': 'Ø§Ù„ØµÙˆØª Ø§Ù„Ø£ØµÙ„ÙŠ',
      'follow': 'Ù…ØªØ§Ø¨Ø¹Ø©',
      'searcProducthHint': 'Ø§Ø¨Ø­Ø« Ø¹Ù† Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ø§Ù„Ù‚Ø±ÙŠØ¨Ø©...',
      'nearbyStores': 'Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù‚Ø±ÙŠØ¨Ø©',
      'storeDetails': 'ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ù…ØªØ¬Ø±',
      'noStoresFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ù…ØªØ§Ø¬Ø± Ù‚Ø±ÙŠØ¨Ø©',
      'noProductFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ù‚Ø±ÙŠØ¨Ø©',
      'errorOccurred': 'Ø­Ø¯Ø« Ø®Ø·Ø£',
      'tryAgain': 'Ø­Ø§ÙˆÙ„ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰',
      'loading': 'Ø¬Ø§Ø±Ù Ø§Ù„ØªØ­Ù…ÙŠÙ„...',
      'distance': 'Ø§Ù„Ù…Ø³Ø§ÙØ©',
      'activeLife': 'Ø§Ù„Ø­ÙŠØ§Ø© Ø§Ù„Ù†Ø´Ø·Ø©',
      'artEntertainment': 'Ø§Ù„ÙÙ† ÙˆØ§Ù„ØªØ±ÙÙŠÙ‡',
      'beautySpas': 'Ø§Ù„Ø¬Ù…Ø§Ù„ ÙˆØ§Ù„Ù…Ù†ØªØ¬Ø¹Ø§Øª Ø§Ù„ØµØ­ÙŠØ©',
      'favouredProducts': 'Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ø§Ù„Ù…ÙØ¶Ù„Ø©',
      'favouredStores': 'Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù…ÙØ¶Ù„Ø©',
      'notifications': 'Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'markAllAsRead': 'ØªØ­Ø¯ÙŠØ¯ ÙƒÙ„ Ù…Ù‚Ø±ÙˆØ¡',
      'filters': 'Ø§Ù„Ù…Ø±Ø´Ø­Ø§Øª',
      'settings': 'Ø§Ù„Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª',
      'notificationSettings': 'Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'notificationTypes': 'Ø£Ù†ÙˆØ§Ø¹ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'notificationPreferences': 'ØªÙØ¶ÙŠÙ„Ø§Øª Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'newOrdersSubtitle': 'Ø§Ø­ØµÙ„ Ø¹Ù„Ù‰ Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø¹Ù†Ø¯ Ù‚ÙŠØ§Ù… Ø§Ù„Ø¹Ù…Ù„Ø§Ø¡ Ø¨ÙˆØ¶Ø¹ Ø·Ù„Ø¨Ø§Øª Ø¬Ø¯ÙŠØ¯Ø©',
      'newMessagesSubtitle': 'Ø§Ø­ØµÙ„ Ø¹Ù„Ù‰ Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø¹Ù†Ø¯ Ø¥Ø±Ø³Ø§Ù„ Ø§Ù„Ø¹Ù…Ù„Ø§Ø¡ Ø±Ø³Ø§Ø¦Ù„',
      'orderStatusUpdatesSubtitle': 'Ø§Ø­ØµÙ„ Ø¹Ù„Ù‰ Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø¹Ù†Ø¯ ØªØºÙŠÙŠØ± Ø­Ø§Ù„Ø© Ø§Ù„Ø·Ù„Ø¨',
      'dailySummarySubtitle': 'Ø§Ø­ØµÙ„ Ø¹Ù„Ù‰ Ù…Ù„Ø®Øµ ÙŠÙˆÙ…ÙŠ Ù„Ù„Ø·Ù„Ø¨Ø§Øª ÙˆØ§Ù„Ø±Ø³Ø§Ø¦Ù„',
      'sound': 'Ø§Ù„ØµÙˆØª',
      'soundSubtitle': 'ØªØ´ØºÙŠÙ„ Ø§Ù„ØµÙˆØª Ù„Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'vibration': 'Ø§Ù„Ø§Ù‡ØªØ²Ø§Ø²',
      'vibrationSubtitle': 'Ø§Ù‡ØªØ²Ø§Ø² Ù„Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'newOrderReceived': 'ØªÙ… Ø§Ø³ØªÙ„Ø§Ù… Ø·Ù„Ø¨ Ø¬Ø¯ÙŠØ¯',
      'newMessageFrom': 'Ø±Ø³Ø§Ù„Ø© Ø¬Ø¯ÙŠØ¯Ø© Ù…Ù† {senderName}',
      'orderStatusUpdated': 'ØªÙ… ØªØ­Ø¯ÙŠØ« Ø­Ø§Ù„Ø© Ø§Ù„Ø·Ù„Ø¨',
      'dailySummaryTitle': 'Ø§Ù„Ù…Ù„Ø®Øµ Ø§Ù„ÙŠÙˆÙ…ÙŠ',
      'orderNumber': 'Ø§Ù„Ø·Ù„Ø¨ #{orderNumber}',
      'noOrdersYet': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø·Ù„Ø¨Ø§Øª Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†',
      'processing': 'Ù‚ÙŠØ¯ Ø§Ù„Ù…Ø¹Ø§Ù„Ø¬Ø©',
      'shipped': 'ØªÙ… Ø§Ù„Ø´Ø­Ù†',
      'delivered': 'ØªÙ… Ø§Ù„ØªÙˆØµÙŠÙ„',
      'cancelled': 'ØªÙ… Ø§Ù„Ø¥Ù„ØºØ§Ø¡',
      'inStoreOrder': 'Ø·Ù„Ø¨ Ø¯Ø§Ø®Ù„ Ø§Ù„Ù…ØªØ¬Ø±',
      'orderInformationIsMissing': 'Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ø·Ù„Ø¨ ØºÙŠØ± Ù…ÙƒØªÙ…Ù„Ø©.',
      'couldNotLoadThisOrder': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ù‡Ø°Ø§ Ø§Ù„Ø·Ù„Ø¨.',
      'thisOrderIsNoLongerAvailable': 'Ù‡Ø°Ø§ Ø§Ù„Ø·Ù„Ø¨ Ù„Ù… ÙŠØ¹Ø¯ Ù…ØªØ§Ø­Ø§Ù‹.',
      'backToMenu': 'Ø§Ù„Ø¹ÙˆØ¯Ø© Ø¥Ù„Ù‰ Ø§Ù„Ù…Ù†ÙŠÙˆ',
      'addMoreItems': 'Ø¥Ø¶Ø§ÙØ© Ø£ØµÙ†Ø§Ù Ø£Ø®Ø±Ù‰',
      'tableLabel': 'Ø·Ø§ÙˆÙ„Ø©',
      'total': 'Ø§Ù„Ø¥Ø¬Ù…Ø§Ù„ÙŠ',
      'invalidTable': 'Ø·Ø§ÙˆÙ„Ø© ØºÙŠØ± ØµØ§Ù„Ø­Ø©',
      'invalidLink': 'Ø±Ø§Ø¨Ø· ØºÙŠØ± ØµØ§Ù„Ø­',
      'missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain':
          'Ù…Ø¹Ø±Ù‘Ù Ø§Ù„Ù…ØªØ¬Ø± Ø£Ùˆ Ø§Ù„Ø·Ø§ÙˆÙ„Ø© ØºÙŠØ± Ù…ÙˆØ¬ÙˆØ¯. Ø§Ù…Ø³Ø­ Ø±Ù…Ø² Ø§Ù„Ù€ QR Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'tableLoading': 'Ø¬Ø§Ø±Ù ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ø·Ø§ÙˆÙ„Ø©...',
      'tableNotFound': 'Ø§Ù„Ø·Ø§ÙˆÙ„Ø© ØºÙŠØ± Ù…ÙˆØ¬ÙˆØ¯Ø©',
      'thisTableMayHaveBeenRemovedOrTheLinkIsInvalid':
          'Ù‚Ø¯ ØªÙƒÙˆÙ† Ù‡Ø°Ù‡ Ø§Ù„Ø·Ø§ÙˆÙ„Ø© Ø£Ø²ÙŠÙ„Øª Ø£Ùˆ Ø£Ù† Ø§Ù„Ø±Ø§Ø¨Ø· ØºÙŠØ± ØµØ§Ù„Ø­.',
      'connectionError': 'Ù…Ø´ÙƒÙ„Ø© ÙÙŠ Ø§Ù„Ø§ØªØµØ§Ù„',
      'unableToLoadTableInformationPleaseCheckYourConnection':
          'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ø·Ø§ÙˆÙ„Ø©. ØªØ£ÙƒØ¯ Ù…Ù† Ø§Ù„Ø§ØªØµØ§Ù„ ÙˆØ­Ø§ÙˆÙ„ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'loadingMenu': 'Ø¬Ø§Ø±Ù ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ù…Ù†ÙŠÙˆ...',
      'goBack': 'Ø±Ø¬ÙˆØ¹',
      'welcomeToTable': 'Ø£Ù‡Ù„Ø§Ù‹ Ø¨Ùƒ ÙÙŠ Ø·Ø§ÙˆÙ„Ø© {tableNumber}',
      'scanThisTablesQrCodeToOrder': 'Ø§Ù…Ø³Ø­ QR Ø§Ù„Ø®Ø§Øµ Ø¨Ø§Ù„Ø·Ø§ÙˆÙ„Ø© Ù„Ø¨Ø¯Ø¡ Ø§Ù„Ø·Ù„Ø¨',
      'redirectingToMenu': 'Ø¬Ø§Ø±Ù ØªØ­ÙˆÙŠÙ„Ùƒ Ø¥Ù„Ù‰ Ø§Ù„Ù…Ù†ÙŠÙˆ...',
      'pleaseWaitAMoment': 'Ø§Ù†ØªØ¸Ø± Ù„Ø­Ø¸Ø©',
      'moreOptions': 'Ø®ÙŠØ§Ø±Ø§Øª Ø¥Ø¶Ø§ÙÙŠØ©',
      'seats': 'Ù…Ù‚Ø§Ø¹Ø¯',
      'totalTables': 'Ø§Ù„Ø¥Ø¬Ù…Ø§Ù„ÙŠ',
      'available': 'Ù…ØªØ§Ø­Ø©',
      'occupied': 'Ù…Ø´ØºÙˆÙ„Ø©',
      'reserved': 'Ù…Ø­Ø¬ÙˆØ²Ø©',
      'outOfOrder': 'Ø®Ø§Ø±Ø¬ Ø§Ù„Ø®Ø¯Ù…Ø©',
      'tableNumberLabel': 'Ø±Ù‚Ù… Ø§Ù„Ø·Ø§ÙˆÙ„Ø©',
      'capacity': 'Ø§Ù„Ø³Ø¹Ø©',
      'notes': 'Ù…Ù„Ø§Ø­Ø¸Ø§Øª',
      'refineResults': 'ÙÙ„ØªØ±Ø© Ø§Ù„Ù†ØªØ§Ø¦Ø¬',
      'errorLoadingCategories': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø§Ù„ÙØ¦Ø§Øª',
      'errorLoadingLocations': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ù…Ù†Ø§Ø·Ù‚',
      'priceRange': 'Ù†Ø·Ø§Ù‚ Ø§Ù„Ø³Ø¹Ø±',
      'sortBy': 'Ø§Ù„ØªØ±ØªÙŠØ¨ Ø­Ø³Ø¨',
      'newestFirst': 'Ø§Ù„Ø£Ø­Ø¯Ø« Ø£ÙˆÙ„Ø§Ù‹',
      'oldestFirst': 'Ø§Ù„Ø£Ù‚Ø¯Ù… Ø£ÙˆÙ„Ø§Ù‹',
      'priceLowToHigh': 'Ø§Ù„Ø³Ø¹Ø±: Ù…Ù† Ø§Ù„Ø£Ù‚Ù„ Ù„Ù„Ø£Ø¹Ù„Ù‰',
      'priceHighToLow': 'Ø§Ù„Ø³Ø¹Ø±: Ù…Ù† Ø§Ù„Ø£Ø¹Ù„Ù‰ Ù„Ù„Ø£Ù‚Ù„',
      'nameAToZ': 'Ø§Ù„Ø§Ø³Ù…: Ø£ Ø¥Ù„Ù‰ ÙŠ',
      'nameZToA': 'Ø§Ù„Ø§Ø³Ù…: ÙŠ Ø¥Ù„Ù‰ Ø£',
      'discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed':
          'Ø§ÙƒØªØ´Ù Ù…ØªØ§Ø¬Ø± Ù…Ø­Ù„ÙŠØ© Ù…Ù…ÙŠØ²Ø© Ù‚Ø±ÙŠØ¨Ø© Ù…Ù†Ùƒ. Ø§Ø³ØªØ®Ø¯Ù… Ø§Ù„ÙÙ„Ø§ØªØ± Ù„Ù„ÙˆØµÙˆÙ„ Ù„Ù„ÙŠ ÙŠÙ†Ø§Ø³Ø¨Ùƒ Ø£Ø³Ø±Ø¹.',
      'viewMap': 'Ø¹Ø±Ø¶ Ø§Ù„Ø®Ø±ÙŠØ·Ø©',
      'clearCartQuestion': 'Ù…Ø³Ø­ Ø§Ù„Ø³Ù„Ø©ØŸ',
      'clearCart': 'Ù…Ø³Ø­ Ø§Ù„Ø³Ù„Ø©',
      'clearCartConfirmationMessage':
          'Ù‡Ù„ Ø£Ù†Øª Ù…ØªØ£ÙƒØ¯ Ø£Ù†Ùƒ ØªØ±ÙŠØ¯ Ø­Ø°Ù Ø§Ù„Ø£ØµÙ†Ø§Ù Ù…Ù† Ø§Ù„Ø³Ù„Ø©ØŸ ÙŠÙ…ÙƒÙ†Ùƒ Ø§Ù„Ø¨Ø¯Ø¡ Ù…Ù† Ø¬Ø¯ÙŠØ¯ ÙˆØ¥Ø¶Ø§ÙØ© Ø£ØµÙ†Ø§Ù Ø£Ø®Ø±Ù‰.',
      'cartClearedSuccessfully': 'ØªÙ… Ù…Ø³Ø­ Ø§Ù„Ø³Ù„Ø© Ø¨Ù†Ø¬Ø§Ø­',
      'logInOrSignUpToContinueToCheckout':
          'Ø³Ø¬Ù‘Ù„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø£Ùˆ Ø£Ù†Ø´Ø¦ Ø­Ø³Ø§Ø¨Ø§Ù‹ Ù„Ù„Ù…ØªØ§Ø¨Ø¹Ø© Ø¥Ù„Ù‰ Ø§Ù„Ø¯ÙØ¹.',
      'productMissingIdCannotBeAdded':
          'Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ Ù„Ø§ ÙŠØ­ØªÙˆÙŠ Ø¹Ù„Ù‰ Ù…Ø¹Ø±Ù ÙˆÙ„Ø§ ÙŠÙ…ÙƒÙ† Ø¥Ø¶Ø§ÙØªÙ‡.',
      'productAlreadyInCartMessage': 'Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ Ù…ÙˆØ¬ÙˆØ¯ Ø¨Ø§Ù„ÙØ¹Ù„ ÙÙŠ Ø³Ù„ØªÙƒ.',
      'removeFromCart': 'Ø¥Ø²Ø§Ù„Ø© Ù…Ù† Ø§Ù„Ø³Ù„Ø©',
      'analyticsDashboard': 'Ù„ÙˆØ­Ø© Ø§Ù„ØªØ­Ù„ÙŠÙ„Ø§Øª',
      'storeIdNotFoundPleaseLogInAgain':
          'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ù…Ø¹Ø±Ù Ø§Ù„Ù…ØªØ¬Ø±. ÙŠØ±Ø¬Ù‰ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'completeSomeOrdersToSeeAnalytics': 'Ø£ÙƒÙ…Ù„ Ø¨Ø¹Ø¶ Ø§Ù„Ø·Ù„Ø¨Ø§Øª Ù„Ø¹Ø±Ø¶ Ø§Ù„ØªØ­Ù„ÙŠÙ„Ø§Øª',
      'errorLoadingAnalytics': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø§Ù„ØªØ­Ù„ÙŠÙ„Ø§Øª',
      'todaysPerformance': 'Ø£Ø¯Ø§Ø¡ Ø§Ù„ÙŠÙˆÙ…',
      'todayRevenue': 'Ø¥ÙŠØ±Ø§Ø¯ Ø§Ù„ÙŠÙˆÙ…',
      'todayOrders': 'Ø·Ù„Ø¨Ø§Øª Ø§Ù„ÙŠÙˆÙ…',
      'totalRevenueLabel': 'Ø¥Ø¬Ù…Ø§Ù„ÙŠ Ø§Ù„Ø¥ÙŠØ±Ø§Ø¯Ø§Øª',
      'totalOrdersLabel': 'Ø¥Ø¬Ù…Ø§Ù„ÙŠ Ø§Ù„Ø·Ù„Ø¨Ø§Øª',
      'avgOrderValueLabel': 'Ù…ØªÙˆØ³Ø· Ù‚ÙŠÙ…Ø© Ø§Ù„Ø·Ù„Ø¨',
      'avgOrderTimeLabel': 'Ù…ØªÙˆØ³Ø· ÙˆÙ‚Øª Ø§Ù„Ø·Ù„Ø¨',
      'peakHourLabel': 'Ø³Ø§Ø¹Ø© Ø§Ù„Ø°Ø±ÙˆØ©',
      'revenueOverview': 'Ù†Ø¸Ø±Ø© Ø¹Ù„Ù‰ Ø§Ù„Ø¥ÙŠØ±Ø§Ø¯Ø§Øª',
      'mostOrderedItems': 'Ø§Ù„Ø£ØµÙ†Ø§Ù Ø§Ù„Ø£ÙƒØ«Ø± Ø·Ù„Ø¨Ø§Ù‹',
      'ordersOverTime': 'Ø§Ù„Ø·Ù„Ø¨Ø§Øª Ø¨Ù…Ø±ÙˆØ± Ø§Ù„ÙˆÙ‚Øª',
      'notAvailableShort': 'ØºÙŠØ± Ù…ØªØ§Ø­',
      'from': 'Ù…Ù†: {storeName}',
      'shoppingFeed': 'Ø³ÙˆÙ‚ Ø£Ø¬ÙˆØ±Ø§',
      'shoppingFeedGuidance':
          'Ø£Ø­Ø¯Ø« Ø§Ù„Ù…Ù†Ø´ÙˆØ±Ø§Øª Ù…Ù† Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù…Ø­Ù„ÙŠØ©. Ø§Ø³ØªÙƒØ´Ù Ø§Ù„Ù…Ø²ÙŠØ¯.',
      'exploreAction': 'Ø§Ø³ØªÙƒØ´Ù',
      'searchAction': 'Ø¨Ø­Ø«',
      // â”€â”€ Feed, spec screen 2a â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      'feedTabForYou': 'Ù„Ùƒ',
      'feedTabFollowing': 'Ø£ØªØ§Ø¨Ø¹Ù‡Ø§',
      'feedTabTopRanked': 'Ø§Ù„Ø£Ø¹Ù„Ù‰ ØªØ±ØªÙŠØ¨Ù‹Ø§',
      'followStore': 'Ù…ØªØ§Ø¨Ø¹Ø©',
      'followingStore': 'ØªØªØ§Ø¨Ø¹Ù‡',
      'unfollowStore': 'Ø¥Ù„ØºØ§Ø¡ Ø§Ù„Ù…ØªØ§Ø¨Ø¹Ø©',
      'shopThisPost': 'ØªØ³ÙˆÙ‘Ù‚ Ù…Ù† Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†Ø´ÙˆØ±',
      'followingFeedEmpty':
          'ØªØ§Ø¨Ø¹ Ù…ØªØ¬Ø±Ù‹Ø§ Ù„ØªØ¸Ù‡Ø± Ù…Ù†Ø´ÙˆØ±Ø§ØªÙ‡ Ù‡Ù†Ø§. Ø§Ù„Ù…ØªØ§Ø¨Ø¹Ø© Ù„ÙŠØ³Øª ÙƒØ§Ù„Ø­ÙØ¸ ÙÙŠ Ø§Ù„Ù…ÙØ¶Ù„Ø©.',
      'followingFeedSignedOut':
          'Ø³Ø¬Ù‘Ù„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„Ù…ØªØ§Ø¨Ø¹Ø© Ø§Ù„Ù…ØªØ§Ø¬Ø± ÙˆÙ…Ù„Ø¡ Ù‡Ø°Ø§ Ø§Ù„ØªØ¨ÙˆÙŠØ¨.',
      'captionMore': 'Ø§Ù„Ù…Ø²ÙŠØ¯',
      'captionLess': 'Ø£Ù‚Ù„',
      // 'preview' was missing from the Arabic map, so it rendered empty.
      'preview': 'Ù…Ø¹Ø§ÙŠÙ†Ø©',
      'reviewStepOf': 'Ø§Ù„Ø®Ø·ÙˆØ© {current} Ù…Ù† {total}',
      'selectARatingToContinue': 'Ø§Ø¶ØºØ· Ø¹Ù„Ù‰ Ù†Ø¬Ù…Ø© Ù„ØªÙ‚ÙŠÙŠÙ… Ù‡Ø°Ø§ Ø§Ù„Ù…ØªØ¬Ø±',
      'ratingPoor': 'Ø¶Ø¹ÙŠÙ',
      'ratingFair': 'Ù…Ù‚Ø¨ÙˆÙ„',
      'ratingGood': 'Ø¬ÙŠØ¯',
      'ratingVeryGood': 'Ø¬ÙŠØ¯ Ø¬Ø¯Ù‹Ø§',
      'ratingExcellent': 'Ù…Ù…ØªØ§Ø²',
      'ratingStarsLabel': '{count} Ù…Ù† 5 Ù†Ø¬ÙˆÙ…',
      'editYourReview': 'ØªØ¹Ø¯ÙŠÙ„ ØªÙ‚ÙŠÙŠÙ…Ùƒ',
      'editingExistingReview':
          'Ù„Ù‚Ø¯ Ù‚ÙŠÙ‘Ù…Øª Ù‡Ø°Ø§ Ø§Ù„Ù…ØªØ¬Ø± Ù…Ù† Ù‚Ø¨Ù„. Ø§Ù„Ø¥Ø±Ø³Ø§Ù„ Ø³ÙŠØ­Ø¯Ù‘Ø« ØªÙ‚ÙŠÙŠÙ…Ùƒ Ø§Ù„Ø­Ø§Ù„ÙŠ.',
      'reviewUpdated': 'ØªÙ… ØªØ­Ø¯ÙŠØ« ØªÙ‚ÙŠÙŠÙ…Ùƒ',
      'youCannotReviewYourOwnStore': 'Ù„Ø§ ÙŠÙ…ÙƒÙ†Ùƒ ØªÙ‚ÙŠÙŠÙ… Ù…ØªØ¬Ø±Ùƒ Ø§Ù„Ø®Ø§Øµ',
      'reviewTooLong': 'Ø§Ù„Ø­Ø¯ Ø§Ù„Ø£Ù‚ØµÙ‰ Ù„Ù„ØªÙ‚ÙŠÙŠÙ… {max} Ø­Ø±Ù',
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
          'Ø³ÙŠØ¸Ù‡Ø± Ø§Ù„ØªØºÙŠØ± Ù‡Ù†Ø§ Ø¨Ù…Ø¬Ø±Ø¯ ØªÙˆÙØ± Ø³Ø¬Ù„ ØªØ±ØªÙŠØ¨ Ù„Ø´Ù‡Ø± ÙƒØ§Ù…Ù„ Ù„Ù„Ù…Ù‚Ø§Ø±Ù†Ø©.',
      'monthlyMoversClimbed': 'ØµØ¹ÙˆØ¯ {count}',
      'monthlyMoversFell': 'Ù‡Ø¨ÙˆØ· {count}',
      'productDiscovery': 'Ø§ÙƒØªØ´Ø§Ù Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª',
      'selectDeliveryLocation': 'Ø§Ø®ØªØ± Ù…ÙˆÙ‚Ø¹ Ø§Ù„ØªÙˆØµÙŠÙ„',
      'selectedLocation': 'Ø§Ù„Ù…ÙˆÙ‚Ø¹ Ø§Ù„Ù…Ø­Ø¯Ø¯',
      'storeLocation': 'Ù…ÙˆÙ‚Ø¹ Ø§Ù„Ù…ØªØ¬Ø±',
      'editProducts': 'ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª',
      'myOrders': 'Ø·Ù„Ø¨Ø§ØªÙŠ',
      'commentFeatureComingSoon': 'Ù…ÙŠØ²Ø© Ø§Ù„ØªØ¹Ù„ÙŠÙ‚Ø§Øª Ù‚Ø§Ø¯Ù…Ø© Ù‚Ø±ÙŠØ¨Ø§Ù‹!',
      'shareFeatureComingSoon': 'Ù…ÙŠØ²Ø© Ø§Ù„Ù…Ø´Ø§Ø±ÙƒØ© Ù‚Ø§Ø¯Ù…Ø© Ù‚Ø±ÙŠØ¨Ø§Ù‹!',
      'comingSoon': 'Ù‚Ø§Ø¯Ù… Ù‚Ø±ÙŠØ¨Ø§Ù‹',
      'comingSoonMessage': 'Ù‚Ø§Ø¯Ù… Ù‚Ø±ÙŠØ¨Ø§Ù‹ ÙÙŠ Ø§Ù„ØªØ­Ø¯ÙŠØ« Ø§Ù„Ù‚Ø§Ø¯Ù…',
      'editPost': 'ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„Ù…Ù†Ø´ÙˆØ±',
      'savePost': 'Ø­ÙØ¸ Ø§Ù„Ù…Ù†Ø´ÙˆØ±',
      'deletePost': 'Ø­Ø°Ù Ø§Ù„Ù…Ù†Ø´ÙˆØ±',
      'done': 'ØªÙ…',
      'profileError': 'Ø®Ø·Ø£ ÙÙŠ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ',
      'selectProductCategory': 'Ø§Ø®ØªØ± ÙØ¦Ø© Ø§Ù„Ù…Ù†ØªØ¬',
      'noDataAvailable': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¨ÙŠØ§Ù†Ø§Øª Ù…ØªØ§Ø­Ø©',
      'privacyPolicy': 'Ø³ÙŠØ§Ø³Ø© Ø§Ù„Ø®ØµÙˆØµÙŠØ©',
      'signInCancelled': 'ØªÙ… Ø¥Ù„ØºØ§Ø¡ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„',
      'signInFailed': 'ÙØ´Ù„ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„: Ù„Ù… ÙŠØªÙ… Ø§Ø³ØªÙ„Ø§Ù… Ù…Ø¹Ø±Ù Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù…',
      'welcomeUser': 'Ù…Ø±Ø­Ø¨Ø§Ù‹ØŒ {userName}!',
      'signInError': 'Ø®Ø·Ø£ ÙÙŠ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„: {error}',
      'noProductsAvailable': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…Ù†ØªØ¬Ø§Øª Ù…ØªØ§Ø­Ø©',
      'nameRequired': 'Ø§Ù„Ø§Ø³Ù… Ù…Ø·Ù„ÙˆØ¨.',
      'priceRequired': 'Ø§Ù„Ø³Ø¹Ø± Ù…Ø·Ù„ÙˆØ¨.',
      'priceValidNumber': 'ÙŠØ¬Ø¨ Ø£Ù† ÙŠÙƒÙˆÙ† Ø§Ù„Ø³Ø¹Ø± Ø±Ù‚Ù…Ø§Ù‹ ØµØ­ÙŠØ­Ø§Ù‹.',
      'quantityValidInteger': 'ÙŠØ¬Ø¨ Ø£Ù† ØªÙƒÙˆÙ† Ø§Ù„ÙƒÙ…ÙŠØ© Ø±Ù‚Ù…Ø§Ù‹ ØµØ­ÙŠØ­Ø§Ù‹.',
      'noProductDataFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ù…Ù†ØªØ¬.',
      'fillMissingInfo': 'Ø§Ù…Ù„Ø£ Ø§Ù„Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„Ù…ÙÙ‚ÙˆØ¯Ø©',
      // localized earlier
      'savingBusinessDetails': 'Ø¬Ø§Ø±ÙŠ Ø­ÙØ¸ ØªÙØ§ØµÙŠÙ„ Ø¹Ù…Ù„Ùƒ...',
      'businessSavedSuccessfully': 'ØªÙ… Ø­ÙØ¸ Ø§Ù„Ø¹Ù…Ù„ Ø¨Ù†Ø¬Ø§Ø­!',
      'signedOutSuccessfully': 'ØªÙ… ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø®Ø±ÙˆØ¬ Ø¨Ù†Ø¬Ø§Ø­',
      'errorSigningOut': 'Ø®Ø·Ø£ ÙÙŠ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø®Ø±ÙˆØ¬: {error}',
      'noPostsFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ù…Ù†Ø´ÙˆØ±Ø§Øª.',
      'unableToLoadProducts': 'ØºÙŠØ± Ù‚Ø§Ø¯Ø± Ø¹Ù„Ù‰ ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª',
      'notificationTest': 'Ø§Ø®ØªØ¨Ø§Ø± Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'manageYourBusiness': 'Ø¥Ø¯Ø§Ø±Ø© Ø¹Ù…Ù„Ùƒ ÙˆÙ…Ù†ØªØ¬Ø§ØªÙƒ',
      'discoverAndShop': 'Ø§ÙƒØªØ´Ù ÙˆØªØ³ÙˆÙ‚ Ù…Ù†ØªØ¬Ø§Øª Ù…Ø°Ù‡Ù„Ø©',
      'orderFrom': 'Ø·Ù„Ø¨ Ù…Ù† {customerName}: {productSummary}',
      'orderStatusBody': 'Ø·Ù„Ø¨Ùƒ #{orderId} Ù…Ù† {storeName} Ø£ØµØ¨Ø­ Ø§Ù„Ø¢Ù† {status}',
      'dailySummaryBody':
          'Ù„Ù‚Ø¯ ØªÙ„Ù‚ÙŠØª {totalOrders} Ø·Ù„Ø¨Ø§Øª Ø¬Ø¯ÙŠØ¯Ø© Ùˆ {totalMessages} Ø±Ø³Ø§Ø¦Ù„ Ø¬Ø¯ÙŠØ¯Ø© Ø§Ù„ÙŠÙˆÙ…',
      'navigateToOrder': 'Ø§Ù†ØªÙ‚Ù„ Ø¥Ù„Ù‰ Ø§Ù„Ø·Ù„Ø¨',
      'navigateToChat': 'Ø§Ù†ØªÙ‚Ù„ Ø¥Ù„Ù‰ Ø§Ù„Ù…Ø­Ø§Ø¯Ø«Ø©',
      'allNotificationsMarkedAsRead': 'ØªÙ… ØªØ­Ø¯ÙŠØ¯ Ø¬Ù…ÙŠØ¹ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª ÙƒÙ…Ù‚Ø±ÙˆØ¡Ø©',
      'orderNotifications': 'Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø§Ù„Ø·Ù„Ø¨Ø§Øª',
      'communication': 'Ø§Ù„ØªÙˆØ§ØµÙ„',
      'summaryNotifications': 'Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø§Ù„Ù…Ù„Ø®Øµ',
      'resetToDefaults': 'Ø¥Ø¹Ø§Ø¯Ø© ØªØ¹ÙŠÙŠÙ† Ø¥Ù„Ù‰ Ø§Ù„Ø§ÙØªØ±Ø§Ø¶ÙŠ',
      'noNotificationsYet': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†',
      'markAsRead': 'ØªØ­Ø¯ÙŠØ¯ ÙƒÙ…Ù‚Ø±ÙˆØ¡',
      'delete': 'Ø­Ø°Ù',
      'mark_read': 'ØªØ­Ø¯ÙŠØ¯ ÙƒÙ…Ù‚Ø±ÙˆØ¡',
      'justNow': 'Ø§Ù„Ø¢Ù†',
      'minutesAgo': 'Ù…Ù†Ø° {minutes} Ø¯Ù‚ÙŠÙ‚Ø©',
      'hoursAgo': 'Ù…Ù†Ø° {hours} Ø³Ø§Ø¹Ø©',
      'daysAgo': 'Ù…Ù†Ø° {days} ÙŠÙˆÙ…',
      'retry': 'Ø­Ø§ÙˆÙ„ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰',
      'testNotification': 'Ø§Ø®ØªØ¨Ø§Ø± Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'pleaseLogInToTestNotifications': 'Ø§Ù„Ø±Ø¬Ø§Ø¡ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„Ø§Ø®ØªØ¨Ø§Ø± Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'testNotificationSent': 'ØªÙ… Ø¥Ø±Ø³Ø§Ù„ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø± Ø¨Ù†Ø¬Ø§Ø­! ÙŠØ±Ø¬Ù‰ Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø¬Ù‡Ø§Ø²Ùƒ.',
      'errorSendingTestNotification': 'ÙØ´Ù„ Ø¥Ø±Ø³Ø§Ù„ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±: {error}',
      'testFCMNotification': 'Ø§Ø®ØªØ¨Ø§Ø± Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª FCM',
      'somethingWentWrong': 'Ø­Ø¯Ø« Ø®Ø·Ø£ Ù…Ø§',
      'noData': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¨ÙŠØ§Ù†Ø§Øª',
      'updateAddress': 'ØªØ­Ø¯ÙŠØ« Ø§Ù„Ø¹Ù†ÙˆØ§Ù†',
      'noProductsFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ù…Ù†ØªØ¬Ø§Øª',
      'deleteProduct': 'Ø­Ø°Ù Ø§Ù„Ù…Ù†ØªØ¬',
      'areYouSureYouWantToDeleteThisProduct':
          'Ù‡Ù„ Ø£Ù†Øª Ù…ØªØ£ÙƒØ¯ Ù…Ù† Ø£Ù†Ùƒ ØªØ±ÙŠØ¯ Ø­Ø°Ù Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ØŸ',
      'back': 'Ø±Ø¬ÙˆØ¹',
      'productAlreadyInCart': 'Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ Ù…ÙˆØ¬ÙˆØ¯ Ø¨Ø§Ù„ÙØ¹Ù„ ÙÙŠ Ø³Ù„Ø© Ø§Ù„ØªØ³ÙˆÙ‚.',
      'signOut': 'ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø®Ø±ÙˆØ¬',
      'userNotAuthenticated': 'Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù… ØºÙŠØ± Ù…ØµØ±Ø­ Ø¨Ù‡',
      'itemRemovedFromCart': 'ØªÙ… Ø¥Ø²Ø§Ù„Ø© Ø§Ù„Ø¹Ù†ØµØ± Ù…Ù† Ø³Ù„Ø© Ø§Ù„ØªØ³ÙˆÙ‚',
      'failedToRemoveItem': 'ÙØ´Ù„ ÙÙŠ Ø¥Ø²Ø§Ù„Ø© Ø§Ù„Ø¹Ù†ØµØ± Ù…Ù† Ø³Ù„Ø© Ø§Ù„ØªØ³ÙˆÙ‚',
      'cartEmpty': 'Ø³Ù„Ø© Ø§Ù„ØªØ³ÙˆÙ‚ ÙØ§Ø±ØºØ©',
      //'remove': 'Ø¥Ø²Ø§Ù„Ø©',
      'totalItems': 'Ø¥Ø¬Ù…Ø§Ù„ÙŠ Ø§Ù„Ø¹Ù†Ø§ØµØ±:',
      'totalPrice': 'Ø¥Ø¬Ù…Ø§Ù„ÙŠ Ø§Ù„Ø³Ø¹Ø±:',
      'errorView': 'Ø¹Ø±Ø¶ Ø§Ù„Ø®Ø·Ø£',
      'errorLoadingProfile': 'Ø®Ø·Ø£ ÙÙŠ ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ',
      'noAboutInfoAvailable': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø¹Ù† Ø§Ù„Ù…ØªØ¬Ø±',
      'noStoreDataAvailable': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¨ÙŠØ§Ù†Ø§Øª Ù…ØªØ§Ø­Ø© Ù„Ù„Ù…ØªØ¬Ø±.',
      'share': 'Ù…Ø´Ø§Ø±ÙƒØ©',
      'orderSummary': 'Ù…Ù„Ø®Øµ Ø§Ù„Ø·Ù„Ø¨',
      'errorLoadingProductPrice': 'Ø®Ø·Ø£ ÙÙŠ ØªØ­Ù…ÙŠÙ„ Ø³Ø¹Ø± Ø§Ù„Ù…Ù†ØªØ¬',
      'proceedToConfirm': 'Ø§Ø³ØªÙ…Ø± ÙÙŠ Ø§Ù„ØªØ£ÙƒÙŠØ¯',
      'orderPlacedSuccessfully': 'ØªÙ… ÙˆØ¶Ø¹ Ø§Ù„Ø·Ù„Ø¨ Ø¨Ù†Ø¬Ø§Ø­',
      'orderNumberPlacedSuccessfully': 'ØªÙ… ÙˆØ¶Ø¹ Ø§Ù„Ø·Ù„Ø¨ #{orderNumber} Ø¨Ù†Ø¬Ø§Ø­!',
      'noStoresAvailable': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…ØªØ§Ø¬Ø± Ù…ØªØ§Ø­Ø©',
      'view': 'Ø¹Ø±Ø¶',
      'close': 'Ø¥ØºÙ„Ø§Ù‚',
      'reset': 'Ø¥Ø¹Ø§Ø¯Ø© ØªØ¹ÙŠÙŠÙ†',
      'filterNotifications': 'ØªØµÙÙŠØ© Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'markAllRead': 'ØªØ­Ø¯ÙŠØ¯ ÙƒÙ„ Ù…Ù‚Ø±ÙˆØ¡',
      'noNotifications': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'noNotificationsMessage':
          'Ø³ØªØ±Ù‰ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ù‡Ù†Ø§ Ø¹Ù†Ø¯ Ø§Ø³ØªÙ„Ø§Ù… Ø·Ù„Ø¨Ø§Øª Ø¬Ø¯ÙŠØ¯Ø© Ø£Ùˆ Ø±Ø³Ø§Ø¦Ù„',
      'unreadNotification': 'Ø¥Ø´Ø¹Ø§Ø± ÙˆØ§Ø­Ø¯ ØºÙŠØ± Ù…Ù‚Ø±ÙˆØ¡',
      'unreadNotifications': '{count} Ø¥Ø´Ø¹Ø§Ø±Ø§Øª ØºÙŠØ± Ù…Ù‚Ø±ÙˆØ¡Ø©',
      'addSomeProductsToGetStarted': 'Ø£Ø¶Ù Ø¨Ø¹Ø¶ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ù„Ù„Ø¨Ø¯Ø¡!',
      'unreadNotificationCount':
          '{count} Ø¥Ø´Ø¹Ø§Ø± ØºÙŠØ± Ù…Ù‚Ø±ÙˆØ¡{count == 1 ? "" : "s"}',
      'date': 'Ø§Ù„ØªØ§Ø±ÙŠØ®: {date}',
      'totalOrders': 'Ø¥Ø¬Ù…Ø§Ù„ÙŠ Ø§Ù„Ø·Ù„Ø¨Ø§Øª: {count}',
      'totalMessages': 'Ø¥Ø¬Ù…Ø§Ù„ÙŠ Ø§Ù„Ø±Ø³Ø§Ø¦Ù„: {count}',
      'newOrders': 'Ø·Ù„Ø¨Ø§Øª Ø¬Ø¯ÙŠØ¯Ø©',
      'newMessages': 'Ø±Ø³Ø§Ø¦Ù„ Ø¬Ø¯ÙŠØ¯Ø©',
      'orderStatusUpdates': 'ØªØ­Ø¯ÙŠØ«Ø§Øª Ø­Ø§Ù„Ø© Ø§Ù„Ø·Ù„Ø¨',
      'dailySummaries': 'Ø§Ù„Ù…Ù„Ø®ØµØ§Øª Ø§Ù„ÙŠÙˆÙ…ÙŠØ©',
      'readNotifications': 'Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø§Ù„Ù…Ù‚Ø±ÙˆØ¡Ø©',
      'welcome': 'Ù…Ø±Ø­Ø¨Ø§Ù‹',
      'joinCommunityAndExplore': 'Ø§Ù†Ø¶Ù… Ø¥Ù„Ù‰ Ø§Ù„Ù…Ø¬ØªÙ…Ø¹ ÙˆØ§Ø³ØªÙƒØ´Ù Ø§Ù„Ø³ÙˆÙ‚',
      'continueWithGoogle': 'Ø§Ù„Ù…ØªØ§Ø¨Ø¹Ø© Ø¨Ø§Ø³ØªØ®Ø¯Ø§Ù… Ø¬ÙˆØ¬Ù„',
      'defineYourJourney': 'Ø­Ø¯Ø¯ Ù…Ø³Ø§Ø±Ùƒ',
      'selectRoleDescription': 'Ø§Ø®ØªØ± Ø§Ù„Ø¯ÙˆØ± Ø§Ù„Ø°ÙŠ ÙŠØµÙ Ø£Ù‡Ø¯Ø§ÙÙƒ ÙÙŠ Ø£Ø¬ÙˆØ±Ø§ Ø¨Ø´ÙƒÙ„ Ø£ÙØ¶Ù„',
      'becomeAShopper': 'ÙƒÙ† Ù…ØªØ³ÙˆÙ‚Ø§Ù‹',
      'igniteYourBusiness': 'Ø£Ø·Ù„Ù‚ Ø¹Ù…Ù„Ùƒ Ø§Ù„ØªØ¬Ø§Ø±ÙŠ',
      'shopperDescription':
          'Ø§ÙØªØ­ Ø¹Ø§Ù„Ù…Ø§Ù‹ Ù…Ù† Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ø§Ù„Ù…Ø­Ù„ÙŠØ© ÙˆØ§Ù„Ø¹Ø±ÙˆØ¶ Ø§Ù„Ø­ØµØ±ÙŠØ© Ø§Ù„Ù…ØµÙ…Ù…Ø© Ø®ØµÙŠØµØ§Ù‹ Ù„Ùƒ.',
      'businessDescription':
          'Ø§Ù†Ø·Ù„Ù‚ Ø¨Ù…ØªØ¬Ø±Ùƒ Ø§Ù„ÙØ¹Ù„ÙŠ Ø¥Ù„Ù‰ Ø§Ù„ÙˆØ§Ø¬Ù‡Ø© Ø§Ù„Ø±Ù‚Ù…ÙŠØ© ÙˆÙˆØ³Ø¹ Ù†Ø·Ø§Ù‚ ØªÙˆØ§Ø¬Ø¯Ùƒ.',
      'personalFeed': 'Ù…ÙˆØ¬Ø² ØªØ³ÙˆÙ‚ Ù…Ø®ØµØµ',
      'directChat': 'Ø¯Ø±Ø¯Ø´Ø© Ù…Ø¨Ø§Ø´Ø±Ø© Ù…Ø¹ Ø£ØµØ­Ø§Ø¨ Ø§Ù„Ù…ØªØ§Ø¬Ø±',
      'nearMeDeals': 'Ø¹Ø±ÙˆØ¶ Ù…Ø­Ù„ÙŠØ© Ø­ØµØ±ÙŠØ© "Ø¨Ø§Ù„Ù‚Ø±Ø¨ Ù…Ù†ÙŠ"',
      'secureCheckout': 'Ø¯ÙØ¹ Ø±Ù‚Ù…ÙŠ Ø¢Ù…Ù† ÙˆØ³Ø±ÙŠØ¹',
      'zeroCommission': 'Ø³ÙˆÙ‚ Ø¨Ø¯ÙˆÙ† Ø¹Ù…ÙˆÙ„Ø©',
      'businessAnalytics': 'ØªØ­Ù„ÙŠÙ„Ø§Øª Ø£Ø¹Ù…Ø§Ù„ Ù…ØªÙ‚Ø¯Ù…Ø©',
      'inventoryManagement': 'Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ù…Ø®Ø²ÙˆÙ† ÙˆØ§Ù„Ø·Ù„Ø¨Ø§Øª',
      'instantStoreUrl': 'Ø±Ø§Ø¨Ø· Ù…ØªØ¬Ø± ÙÙˆØ±ÙŠ (myagoraz.com/you)',
      'continueToProfileSetup': 'Ø§Ù„Ù…ØªØ§Ø¨Ø¹Ø© Ù„Ø¥Ø¹Ø¯Ø§Ø¯ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ',
      'step1of2': 'Ø§Ù„Ø®Ø·ÙˆØ© 1 Ù…Ù† 2',
      'step2of2': 'Ø§Ù„Ø®Ø·ÙˆØ© 2 Ù…Ù† 2',
      'step3of3': 'Ø§Ù„Ø®Ø·ÙˆØ© 3 Ù…Ù† 3',
      'addPhoto': 'Ø¥Ø¶Ø§ÙØ© ØµÙˆØ±Ø©',
      'completeProfile': 'Ø£ÙƒÙ…Ù„ Ù…Ù„ÙÙƒ Ø§Ù„Ø´Ø®ØµÙŠ',
      'skipForNow': 'Ø§Ù„ØªØ®Ø·ÙŠ Ø§Ù„Ø¢Ù†',
      'saveAndContinue': 'Ø­ÙØ¸ ÙˆÙ…ØªØ§Ø¨Ø¹Ø©',
      'profileSavedSuccessfully': 'ØªÙ… Ø­ÙØ¸ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ Ø¨Ù†Ø¬Ø§Ø­!',
      'errorSavingProfile': 'Ø®Ø·Ø£ ÙÙŠ Ø­ÙØ¸ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ',
      'egp': 'Ø¬.Ù…',
      'missingRequiredChatData': 'Ø§Ù„Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ù…Ø·Ù„ÙˆØ¨Ø© Ù„Ù„Ù…Ø­Ø§Ø¯Ø«Ø© Ù…ÙÙ‚ÙˆØ¯Ø©',
      'user': 'Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù…',
      'localNotificationSystemTest': 'Ø§Ø®ØªØ¨Ø§Ø± Ù†Ø¸Ø§Ù… Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø§Ù„Ù…Ø­Ù„ÙŠ',
      'loggedInAs': 'ØªÙ… ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ ÙƒÙ€: {email}',
      'testNewOrderNotification': 'Ø§Ø®ØªØ¨Ø§Ø± Ø¥Ø´Ø¹Ø§Ø± Ø·Ù„Ø¨ Ø¬Ø¯ÙŠØ¯',
      'testNewMessageNotification': 'Ø§Ø®ØªØ¨Ø§Ø± Ø¥Ø´Ø¹Ø§Ø± Ø±Ø³Ø§Ù„Ø© Ø¬Ø¯ÙŠØ¯Ø©',
      'testOrderStatusUpdate': 'Ø§Ø®ØªØ¨Ø§Ø± ØªØ­Ø¯ÙŠØ« Ø­Ø§Ù„Ø© Ø§Ù„Ø·Ù„Ø¨',
      'testDailySummaryNotification': 'Ø§Ø®ØªØ¨Ø§Ø± Ø¥Ø´Ø¹Ø§Ø± Ù…Ù„Ø®Øµ ÙŠÙˆÙ…ÙŠ',
      'newOrder': 'Ø·Ù„Ø¨ Ø¬Ø¯ÙŠØ¯',
      'orderStatus': 'Ø­Ø§Ù„Ø© Ø§Ù„Ø·Ù„Ø¨',
      'newMessage': 'Ø±Ø³Ø§Ù„Ø© Ø¬Ø¯ÙŠØ¯Ø©',
      'dailySummary': 'Ù…Ù„Ø®Øµ ÙŠÙˆÙ…ÙŠ',
      'instructions': 'Ø§Ù„ØªØ¹Ù„ÙŠÙ…Ø§Øª:',
      'tapAnyTestButton': '1. Ø§Ø¶ØºØ· Ø¹Ù„Ù‰ Ø£ÙŠ Ø²Ø± Ø§Ø®ØªØ¨Ø§Ø± Ù„Ø¥Ø±Ø³Ø§Ù„ Ø¥Ø´Ø¹Ø§Ø±',
      'checkDeviceForNotification': '2. ØªØ­Ù‚Ù‚ Ù…Ù† Ø¬Ù‡Ø§Ø²Ùƒ Ù„Ù„Ø¥Ø´Ø¹Ø§Ø±',
      'tapNotificationToTestNavigation': '3. Ø§Ø¶ØºØ· Ø¹Ù„Ù‰ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø± Ù„Ø§Ø®ØªØ¨Ø§Ø± Ø§Ù„ØªÙ†Ù‚Ù„',
      'notificationsSavedToFirestore':
          '4. ÙŠØªÙ… Ø­ÙØ¸ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª ÙÙŠ Firestore Ù„Ù„Ø§Ø³ØªÙ…Ø±Ø§Ø±ÙŠØ©',
      'newOrderNotificationSent': 'ØªÙ… Ø¥Ø±Ø³Ø§Ù„ Ø¥Ø´Ø¹Ø§Ø± Ø·Ù„Ø¨ Ø¬Ø¯ÙŠØ¯!',
      'newMessageNotificationSent': 'ØªÙ… Ø¥Ø±Ø³Ø§Ù„ Ø¥Ø´Ø¹Ø§Ø± Ø±Ø³Ø§Ù„Ø© Ø¬Ø¯ÙŠØ¯Ø©!',
      'orderStatusUpdateNotificationSent': 'ØªÙ… Ø¥Ø±Ø³Ø§Ù„ Ø¥Ø´Ø¹Ø§Ø± ØªØ­Ø¯ÙŠØ« Ø­Ø§Ù„Ø© Ø§Ù„Ø·Ù„Ø¨!',
      'welcomeToAgroa': 'Ù…Ø±Ø­Ø¨Ø§Ù‹ Ø¨Ùƒ ÙÙŠ MyAgoraz',
      'shopWorldsBestBrands':
          'ØªØ³ÙˆÙ‚ Ø£ÙØ¶Ù„ Ø§Ù„Ø¹Ù„Ø§Ù…Ø§Øª Ø§Ù„ØªØ¬Ø§Ø±ÙŠØ© ÙˆØ§Ù„Ø¹Ø±ÙˆØ¶ ÙˆØ§Ù„ØªØ¬Ø§Ø±Ø¨ ÙÙŠ Ø§Ù„Ø¹Ø§Ù„Ù….',
      'searchForProductsBrandsCategories':
          'Ø§Ø¨Ø­Ø« Ø¹Ù† Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª ÙˆØ§Ù„Ø¹Ù„Ø§Ù…Ø§Øª Ø§Ù„ØªØ¬Ø§Ø±ÙŠØ© ÙˆØ§Ù„ÙØ¦Ø§Øª...',
      'enterYourName': 'Ø£Ø¯Ø®Ù„ Ø§Ø³Ù…Ùƒ',
      'nameIsRequired': 'Ø§Ù„Ø§Ø³Ù… Ù…Ø·Ù„ÙˆØ¨',
      'name': 'Ø§Ù„Ø§Ø³Ù…',
      'pleaseEnterYourName': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø§Ø³Ù…Ùƒ',
      'enterYourPhoneNumber': 'Ø£Ø¯Ø®Ù„ Ø±Ù‚Ù… Ù‡Ø§ØªÙÙƒ',
      'enterYourDeliveryAddress': 'Ø£Ø¯Ø®Ù„ Ø¹Ù†ÙˆØ§Ù† Ø§Ù„ØªÙˆØµÙŠÙ„ Ø§Ù„Ø®Ø§Øµ Ø¨Ùƒ',
      'enterYourCompleteAddress': 'Ø£Ø¯Ø®Ù„ Ø¹Ù†ÙˆØ§Ù†Ùƒ Ø§Ù„ÙƒØ§Ù…Ù„',
      'defaultCity': 'Ø§Ù„Ù…Ø¯ÙŠÙ†Ø© Ø§Ù„Ø§ÙØªØ±Ø§Ø¶ÙŠØ©',
      'clearAddress': 'Ù…Ø³Ø­ Ø§Ù„Ø¹Ù†ÙˆØ§Ù†',
      'useCurrentLocation': 'Ø§Ø³ØªØ®Ø¯Ù… Ø§Ù„Ù…ÙˆÙ‚Ø¹ Ø§Ù„Ø­Ø§Ù„ÙŠ',
      'pleaseEnterYourAddress': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø¹Ù†ÙˆØ§Ù†Ùƒ',
      'confirmOrder': 'ØªØ£ÙƒÙŠØ¯ Ø§Ù„Ø·Ù„Ø¨',
      'feed': 'Ø§Ù„ØªØºØ°ÙŠØ©',
      'products': 'Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª',
      'dashboard': 'Ù„ÙˆØ­Ø© Ø§Ù„ØªØ­ÙƒÙ…',
      'phoneNumber': 'Ø±Ù‚Ù… Ø§Ù„Ù‡Ø§ØªÙ',
      'checkOut': 'Ø§Ù„Ø¯ÙØ¹',
      'confirm': 'ØªØ£ÙƒÙŠØ¯',
      'featured': 'Ù…Ù…ÙŠØ²',
      'featuredProduct': 'Ø§Ù„Ù…Ù†ØªØ¬ Ø§Ù„Ù…Ù…ÙŠØ² {index}',
      'amazingDealOnTopBrands': 'ØµÙÙ‚Ø© Ù…Ø°Ù‡Ù„Ø© Ø¹Ù„Ù‰ Ø£ÙØ¶Ù„ Ø§Ù„Ø¹Ù„Ø§Ù…Ø§Øª Ø§Ù„ØªØ¬Ø§Ø±ÙŠØ©!',
      'pleaseCompleteFollowingSteps': 'ÙŠØ±Ø¬Ù‰ Ø¥ÙƒÙ…Ø§Ù„ Ø§Ù„Ø®Ø·ÙˆØ§Øª Ø§Ù„ØªØ§Ù„ÙŠØ©:',
      'productPrice': 'Ø³Ø¹Ø± Ø§Ù„Ù…Ù†ØªØ¬',
      'deliveryFee': 'Ø±Ø³ÙˆÙ… Ø§Ù„ØªÙˆØµÙŠÙ„',
      'totalAmount': 'Ø§Ù„Ù…Ø¨Ù„Øº Ø§Ù„Ø¥Ø¬Ù…Ø§Ù„ÙŠ',
      'viewAllComments': 'Ø¹Ø±Ø¶ Ø¬Ù…ÙŠØ¹ Ø§Ù„ØªØ¹Ù„ÙŠÙ‚Ø§Øª {count}',
      'timeAgo': 'Ù…Ù†Ø° {time}',
      'order': 'Ø§Ù„Ø·Ù„Ø¨',
      'deliveryTo': 'Ø§Ù„ØªÙˆØµÙŠÙ„ Ø¥Ù„Ù‰',
      'cardHolderName': 'Ø§Ø³Ù… Ø­Ø§Ù…Ù„ Ø§Ù„Ø¨Ø·Ø§Ù‚Ø©',
      'pleaseEnterCardHolderName': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø§Ø³Ù… Ø­Ø§Ù…Ù„ Ø§Ù„Ø¨Ø·Ø§Ù‚Ø©',
      'cardNumber': 'Ø±Ù‚Ù… Ø§Ù„Ø¨Ø·Ø§Ù‚Ø©',
      'pleaseEnterCardNumber': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø±Ù‚Ù… Ø§Ù„Ø¨Ø·Ø§Ù‚Ø©',
      'validUntil': 'ØµØ§Ù„Ø­ Ø­ØªÙ‰',
      'pleaseEnterExpiryDate': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ ØªØ§Ø±ÙŠØ® Ø§Ù†ØªÙ‡Ø§Ø¡ Ø§Ù„ØµÙ„Ø§Ø­ÙŠØ©',
      'cvc': 'Ø±Ù…Ø² Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø§Ù„Ø¨Ø·Ø§Ù‚Ø©',
      'pleaseEnterCvc': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø±Ù…Ø² Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø§Ù„Ø¨Ø·Ø§Ù‚Ø©',
      'saveCardDataForFuturePayments':
          'Ø§Ø­ÙØ¸ Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ø¨Ø·Ø§Ù‚Ø© Ù„Ù„Ù…Ø¯ÙÙˆØ¹Ø§Øª Ø§Ù„Ù…Ø³ØªÙ‚Ø¨Ù„ÙŠØ©',
      'personalInformation': 'Ø§Ù„Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„Ø´Ø®ØµÙŠØ©',
      'fullName': 'Ø§Ù„Ø§Ø³Ù… Ø§Ù„ÙƒØ§Ù…Ù„',
      'pleaseEnterYourPhoneNumber': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø±Ù‚Ù… Ù‡Ø§ØªÙÙƒ',
      'pleaseEnterYourDeliveryAddress': 'ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø¹Ù†ÙˆØ§Ù† Ø§Ù„ØªÙˆØµÙŠÙ„ Ø§Ù„Ø®Ø§Øµ Ø¨Ùƒ',
      'deliveryAddress': 'Ø¹Ù†ÙˆØ§Ù† Ø§Ù„ØªÙˆØµÙŠÙ„',
      'viewOnMap': 'Ø¹Ø±Ø¶ Ø¹Ù„Ù‰ Ø§Ù„Ø®Ø±ÙŠØ·Ø©',
      'confirmedAddress': 'Ø§Ù„Ø¹Ù†ÙˆØ§Ù† Ø§Ù„Ù…Ø¤ÙƒØ¯',
      'estimatedDistance': 'Ø§Ù„Ù…Ø³Ø§ÙØ© Ø§Ù„Ù…Ù‚Ø¯Ø±Ø©',
      'active': 'Ù†Ø´Ø·',
      // Theme / settings helpers
      'system': 'Ø§Ù„Ù†Ø¸Ø§Ù…',
      'light': 'ÙØ§ØªØ­',
      'dark': 'Ø¯Ø§ÙƒÙ†',
      'resetLanguageToDevice': 'Ø¥Ø¹Ø§Ø¯Ø© ØªØ¹ÙŠÙŠÙ† Ø§Ù„Ù„ØºØ© Ø¥Ù„Ù‰ Ù„ØºØ© Ø§Ù„Ø¬Ù‡Ø§Ø²',
      'noProductStreamAvailable': 'Ù„Ø§ ÙŠÙˆØ¬Ø¯ ØªØ¯ÙÙ‚ Ù…Ù†ØªØ¬Ø§Øª Ù…ØªØ§Ø­',
      'tryAdjustingYourSearch': 'Ø­Ø§ÙˆÙ„ ØªØ¹Ø¯ÙŠÙ„ Ø¨Ø­Ø«Ùƒ',
      'addProducts': 'Ø¥Ø¶Ø§ÙØ© Ù…Ù†ØªØ¬Ø§Øª',
      'editProfile': 'ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ',
      'post': 'Ù…Ù†Ø´ÙˆØ±',
      'signIn': 'ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„',
      'manageYourBusinessAndProducts': 'Ø¥Ø¯Ø§Ø±Ø© Ø¹Ù…Ù„Ùƒ ÙˆÙ…Ù†ØªØ¬Ø§ØªÙƒ',
      'discoverAndShopAmazingProducts': 'Ø§ÙƒØªØ´Ù ÙˆØªØ³ÙˆÙ‚ Ù…Ù†ØªØ¬Ø§Øª Ù…Ø°Ù‡Ù„Ø©',
      'authenticationRequired': 'Ø§Ù„Ù…ØµØ§Ø¯Ù‚Ø© Ù…Ø·Ù„ÙˆØ¨Ø©. ÙŠØ±Ø¬Ù‰ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø£ÙˆÙ„Ø§Ù‹.',
      'settingUpCustomerAccount': 'Ø¬Ø§Ø±ÙŠ Ø¥Ø¹Ø¯Ø§Ø¯ Ø­Ø³Ø§Ø¨ Ø§Ù„Ø¹Ù…ÙŠÙ„...',
      'settingUpStoreAccount': 'Ø¬Ø§Ø±ÙŠ Ø¥Ø¹Ø¯Ø§Ø¯ Ø­Ø³Ø§Ø¨ ØµØ§Ø­Ø¨ Ø§Ù„Ù…ØªØ¬Ø±...',
      'welcomeCustomer': 'Ù…Ø±Ø­Ø¨Ø§Ù‹! Ø£Ù†Øª Ø§Ù„Ø¢Ù† Ø¹Ù…ÙŠÙ„.',
      'welcomeStoreOwner': 'Ù…Ø±Ø­Ø¨Ø§Ù‹! Ø£Ù†Øª Ø§Ù„Ø¢Ù† ØµØ§Ø­Ø¨ Ù…ØªØ¬Ø±.',
      'errorPrefix': 'Ø®Ø·Ø£: ',
      'ok': 'Ù…ÙˆØ§ÙÙ‚',
      'item': 'Ø¹Ù†ØµØ±',
      'items': 'Ø¹Ù†Ø§ØµØ±',
      'noCheckoutDataFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ø¯ÙØ¹',
      'pending': 'Ù‚ÙŠØ¯ Ø§Ù„Ø§Ù†ØªØ¸Ø§Ø±',
      'unknownStore': 'Ù…ØªØ¬Ø± ØºÙŠØ± Ù…Ø¹Ø±ÙˆÙ',
      'deliveryInformation': 'Ù…Ø¹Ù„ÙˆÙ…Ø§Øª Ø§Ù„ØªÙˆØµÙŠÙ„',
      // Checkout-related missing translations
      'youHaveAlreadyPlacedOrderForProduct': 'Ù„Ù‚Ø¯ Ù‚Ù…Øª Ø¨Ø§Ù„ÙØ¹Ù„ Ø¨Ø·Ù„Ø¨ Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬.',
      'failedToPlaceOrder': 'ÙØ´Ù„ ÙÙŠ ØªÙ‚Ø¯ÙŠÙ… Ø§Ù„Ø·Ù„Ø¨. ÙŠØ±Ø¬Ù‰ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'errorPlacingOrder': 'Ø®Ø·Ø£ ÙÙŠ ØªÙ‚Ø¯ÙŠÙ… Ø§Ù„Ø·Ù„Ø¨. ÙŠØ±Ø¬Ù‰ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      // (removed duplicate settings/theme entries)
      'gettingCurrentLocation': 'Ø¬Ø§Ø±ÙŠ Ø§Ù„Ø­ØµÙˆÙ„ Ø¹Ù„Ù‰ Ù…ÙˆÙ‚Ø¹Ùƒ Ø§Ù„Ø­Ø§Ù„ÙŠ...',
      'locationFound': 'ØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ø§Ù„Ù…ÙˆÙ‚Ø¹: {address}',
      'failedToGetLocation':
          'ÙØ´Ù„ ÙÙŠ Ø§Ù„Ø­ØµÙˆÙ„ Ø¹Ù„Ù‰ Ø§Ù„Ù…ÙˆÙ‚Ø¹. ÙŠØ±Ø¬Ù‰ Ø¥Ø¯Ø®Ø§Ù„ Ø§Ù„Ø¹Ù†ÙˆØ§Ù† ÙŠØ¯ÙˆÙŠØ§Ù‹.',

      'itemsOrder': '{count} Ø·Ù„Ø¨ Ù…Ø¹ {itemCount} Ø¹Ù†Ø§ØµØ±',
      'singleItemOrder': 'Ø·Ù„Ø¨ ÙˆØ§Ø­Ø¯ Ù…Ø¹ Ø¹Ù†ØµØ± ÙˆØ§Ø­Ø¯',
      'checkOutTitle': 'Ø§Ù„Ø¯ÙØ¹',
      'distanceLabel': 'Ø§Ù„Ù…Ø³Ø§ÙØ©:',
      'deliveryFeeLabel': 'Ø±Ø³ÙˆÙ… Ø§Ù„ØªÙˆØµÙŠÙ„:',
      'orderPlacedSuccessfullyWithNumber': 'ØªÙ… ÙˆØ¶Ø¹ Ø§Ù„Ø·Ù„Ø¨ #{orderNumber} Ø¨Ù†Ø¬Ø§Ø­!',
      'totalAmountEGP': 'Ø§Ù„Ù…Ø¨Ù„Øº Ø§Ù„Ø¥Ø¬Ù…Ø§Ù„ÙŠ: {amount} Ø¬Ù†ÙŠÙ‡',
      'productPriceLabel': 'Ø³Ø¹Ø± Ø§Ù„Ù…Ù†ØªØ¬',
      'noPostsYet': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…Ù†Ø´ÙˆØ±Ø§Øª Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†',
      'customerOrderHistoryHint':
          'Ø³ÙˆÙ ÙŠØ¸Ù‡Ø± ØªØ§Ø±ÙŠØ® Ø·Ù„Ø¨Ø§ØªÙƒ Ù‡Ù†Ø§ Ø¨Ù…Ø¬Ø±Ø¯ Ø¥Ø¬Ø±Ø§Ø¡ Ø£ÙˆÙ„ Ø¹Ù…Ù„ÙŠØ© Ø´Ø±Ø§Ø¡ Ù„Ùƒ',
      'storeNoOrdersHint':
          'Ø³ÙˆÙ ØªØ¸Ù‡Ø± Ø·Ù„Ø¨Ø§Øª Ø§Ù„Ø¹Ù…Ù„Ø§Ø¡ Ù‡Ù†Ø§. ØªØ£ÙƒØ¯ Ù…Ù† Ø£Ù† Ù…Ù†ØªØ¬Ø§ØªÙƒ Ù…Ø±Ø¦ÙŠØ©!',
      'noStoresCategoryHint':
          'Ù„Ù… Ù†ØªÙ…ÙƒÙ† Ù…Ù† Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ Ø£ÙŠ Ù…ØªØ§Ø¬Ø± ÙÙŠ Ù‡Ø°Ù‡ Ø§Ù„ÙØ¦Ø© Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†. ØªØ­Ù‚Ù‚ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰ Ù„Ø§Ø­Ù‚Ø§Ù‹!',
      'offlineBannerMessage':
          'Ø£Ù†Øª ØºÙŠØ± Ù…ØªØµÙ„ Ø¨Ø§Ù„Ø¥Ù†ØªØ±Ù†Øª. Ù‚Ø¯ ØªÙƒÙˆÙ† Ø¨Ø¹Ø¶ Ø§Ù„Ù…ÙŠØ²Ø§Øª ØºÙŠØ± Ù…ØªØ§Ø­Ø©.',
      'allCaughtUp': 'Ø£Ù†Øª Ù…ØªØ§Ø¨Ø¹ Ù„ÙƒÙ„ Ø´ÙŠØ¡!',
      'noNewNotifications': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø¬Ø¯ÙŠØ¯Ø© ÙÙŠ Ø§Ù„ÙˆÙ‚Øª Ø§Ù„Ø­Ø§Ù„ÙŠ',
      'validatingForm': 'Ø¬Ø§Ø±ÙŠ Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø§Ù„Ù†Ù…ÙˆØ°Ø¬...',
      'pleaseSelectPhoto': 'ÙŠØ±Ø¬Ù‰ Ø§Ø®ØªÙŠØ§Ø± ØµÙˆØ±Ø© Ù„ÙˆØ§Ø¬Ù‡Ø© Ù…ØªØ¬Ø±Ùƒ.',
      'uploadingIdentity': 'Ø¬Ø§Ø±ÙŠ Ø±ÙØ¹ Ø§Ù„Ù‡ÙˆÙŠØ©...',
      'pinpointingLocation': 'Ø¬Ø§Ø±ÙŠ ØªØ­Ø¯ÙŠØ¯ Ø§Ù„Ù…ÙˆÙ‚Ø¹...',
      'launchingStore': 'Ø¬Ø§Ø±ÙŠ Ø¥Ø·Ù„Ø§Ù‚ Ø§Ù„Ù…ØªØ¬Ø±...',
      'identityUploadFailed': 'ÙØ´Ù„ Ø±ÙØ¹ Ø§Ù„Ù‡ÙˆÙŠØ©. ÙŠØ±Ø¬Ù‰ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'invalidBusinessName': 'Ø§Ø³Ù… ØªØ¬Ø§Ø±ÙŠ ØºÙŠØ± ØµØ§Ù„Ø­ (3 Ø£Ø­Ø±Ù Ø¹Ù„Ù‰ Ø§Ù„Ø£Ù‚Ù„)',
      'invalidPhoneFormat': 'ØªÙ†Ø³ÙŠÙ‚ Ø±Ù‚Ù… Ø§Ù„Ù‡Ø§ØªÙ ØºÙŠØ± ØµØ§Ù„Ø­',
      'pleaseProvideFullAddress': 'ÙŠØ±Ø¬Ù‰ ØªÙ‚Ø¯ÙŠÙ… Ø¹Ù†ÙˆØ§Ù† ÙƒØ§Ù…Ù„ Ù„Ù„Ù…Ø­Ù„',
      'cityNameTooShort': 'Ø§Ø³Ù… Ø§Ù„Ù…Ø¯ÙŠÙ†Ø© Ù‚ØµÙŠØ± Ø¬Ø¯Ø§Ù‹',
      'workingHoursFormatIncorrect': 'ØªÙ†Ø³ÙŠÙ‚ Ø³Ø§Ø¹Ø§Øª Ø§Ù„Ø¹Ù…Ù„ ØºÙŠØ± ØµØ­ÙŠØ­',
      'invalidEmailWebsite': 'Ø¹Ù†ÙˆØ§Ù† Ø¨Ø±ÙŠØ¯ Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ/Ù…ÙˆÙ‚Ø¹ ØºÙŠØ± ØµØ§Ù„Ø­',
      'correctHighlightedErrors': 'ÙŠØ±Ø¬Ù‰ ØªØµØ­ÙŠØ­ Ø§Ù„Ø£Ø®Ø·Ø§Ø¡ Ø§Ù„Ù…ÙˆØ¶Ø­Ø© ÙÙŠ Ø§Ù„Ù†Ù…ÙˆØ°Ø¬.',
      'successStoreLaunched': 'Ù†Ø¬Ø§Ø­! ØªÙ… Ø¥Ø·Ù„Ø§Ù‚ Ø§Ù„Ù…ØªØ¬Ø±.',
      'digitalIdentity': 'Ø§Ù„Ù‡ÙˆÙŠØ© Ø§Ù„Ø±Ù‚Ù…ÙŠØ©',
      'setupStorefrontMinutes': 'Ù‚Ù… Ø¨Ø¥Ø¹Ø¯Ø§Ø¯ ÙˆØ§Ø¬Ù‡Ø© Ù…ØªØ¬Ø±Ùƒ Ø§Ù„Ø¹Ø§Ù„Ù…ÙŠØ© ÙÙŠ Ø¯Ù‚Ø§Ø¦Ù‚.',
      'synchronizingUpdates': 'Ø¬Ø§Ø±ÙŠ Ù…Ø²Ø§Ù…Ù†Ø© ØªØ­Ø¯ÙŠØ«Ø§Øª Ø§Ù„Ù…ØªØ¬Ø±...',
      'businessIdentity': 'Ù‡ÙˆÙŠØ© Ø§Ù„Ø¹Ù…Ù„',
      'businessNameExample': 'Ù…Ø«Ù„Ø§Ù‹: Ø²ÙŠÙ†ÙŠØª Ù„Ù„Ø³Ù„Ø¹ Ø§Ù„ÙØ§Ø®Ø±Ø©',
      'storeContact': 'Ø¬Ù‡Ø© Ø§ØªØµØ§Ù„ Ø§Ù„Ù…ØªØ¬Ø±',
      'emailWebAddress': 'Ø§Ù„Ø¨Ø±ÙŠØ¯ Ø§Ù„Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ / Ù…ÙˆÙ‚Ø¹ Ø§Ù„ÙˆÙŠØ¨',
      'physicalLocation': 'Ø§Ù„Ù…ÙˆÙ‚Ø¹ Ø§Ù„Ø¬ØºØ±Ø§ÙÙŠ',
      'addressHint': 'Ø§Ù„Ø´Ø§Ø±Ø¹ØŒ Ø§Ù„Ù…Ø¨Ù†Ù‰ØŒ Ø§Ù„Ø´Ù‚Ø©',
      'cityServiceArea': 'Ù…Ù†Ø·Ù‚Ø© Ø®Ø¯Ù…Ø© Ø§Ù„Ù…Ø¯ÙŠÙ†Ø©',
      'operatingHours': 'Ø³Ø§Ø¹Ø§Øª Ø§Ù„Ø¹Ù…Ù„',
      'storefrontBanner': 'Ø¨Ù†Ø± ÙˆØ§Ø¬Ù‡Ø© Ø§Ù„Ù…ØªØ¬Ø±',
      'establishStore': 'Ø¥Ù†Ø´Ø§Ø¡ Ø§Ù„Ù…ØªØ¬Ø±',
      'saveUpdates': 'Ø­ÙØ¸ Ø§Ù„ØªØ­Ø¯ÙŠØ«Ø§Øª',
      'notBusinessOwner': 'Ù„Ø³Øª ØµØ§Ø­Ø¨ Ø¹Ù…Ù„ØŸ ØªØ¨Ø¯ÙŠÙ„ Ø§Ù„Ù…Ù„Ù Ø§Ù„Ø´Ø®ØµÙŠ',
      'switchToShopper': 'Ø§Ù„ØªØ¨Ø¯ÙŠÙ„ Ø¥Ù„Ù‰ Ù…ØªØ³ÙˆÙ‚ØŸ',
      'switchToShopperDesc': 'Ø³ÙŠØ¤Ø¯ÙŠ Ù‡Ø°Ø§ Ø¥Ù„Ù‰ ØªØ­Ø¯ÙŠØ« Ù†ÙˆØ¹ Ø­Ø³Ø§Ø¨Ùƒ Ø¥Ù„Ù‰ Ø¹Ù…ÙŠÙ„.',
      'stay': 'Ø¨Ù‚Ø§Ø¡',
      'switch_text': 'ØªØ¨Ø¯ÙŠÙ„',
      'confirmDeleteProduct': 'Ù‡Ù„ Ø£Ù†Øª Ù…ØªØ£ÙƒØ¯ Ù…Ù† Ø£Ù†Ùƒ ØªØ±ÙŠØ¯ Ø­Ø°Ù Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ØŸ',
      'authError': 'Ø®Ø·Ø£ ÙÙŠ Ø§Ù„Ù…ØµØ§Ø¯Ù‚Ø©: {error}',
      'errorLoadingAuthentication': 'Ø®Ø·Ø£ ÙÙŠ ØªØ­Ù…ÙŠÙ„ Ø¨ÙŠØ§Ù†Ø§Øª Ø§Ù„Ù…ØµØ§Ø¯Ù‚Ø©',
      'pleaseSignInToAccessThisFeature':
          'ÙŠØ±Ø¬Ù‰ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„Ù„ÙˆØµÙˆÙ„ Ø¥Ù„Ù‰ Ù‡Ø°Ù‡ Ø§Ù„Ù…ÙŠØ²Ø©',
      'signInCouldNotBeCompleted': 'ØªØ¹Ø°Ø± Ø¥ÙƒÙ…Ø§Ù„ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„',
      'pleaseWaitWhileWeConfirmYourGoogleSession':
          'ÙŠØ±Ø¬Ù‰ Ø§Ù„Ø§Ù†ØªØ¸Ø§Ø± Ø¨ÙŠÙ†Ù…Ø§ Ù†Ø¤ÙƒØ¯ Ø¬Ù„Ø³Ø© Google Ø§Ù„Ø®Ø§ØµØ© Ø¨Ùƒ.',
      'signedInButCouldNotLoadSavedAccountDataYet':
          'ØªÙ… ØªØ³Ø¬ÙŠÙ„ Ø¯Ø®ÙˆÙ„ÙƒØŒ Ù„ÙƒÙ† ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø¨ÙŠØ§Ù†Ø§Øª Ø­Ø³Ø§Ø¨Ùƒ Ø§Ù„Ù…Ø­ÙÙˆØ¸Ø© Ø­Ø§Ù„ÙŠØ§Ù‹.',
      'couldNotFinishLoadingYourAccountAfterGoogleSignIn':
          'ØªØ¹Ø°Ø± Ø¥ÙƒÙ…Ø§Ù„ ØªØ­Ù…ÙŠÙ„ Ø­Ø³Ø§Ø¨Ùƒ Ø¨Ø¹Ø¯ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø¹Ø¨Ø± Google.',
      'googleSignInDidNotFinishInTimePleaseTryAgain':
          'Ù„Ù… ÙŠÙƒØªÙ…Ù„ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ø¹Ø¨Ø± Google ÙÙŠ Ø§Ù„ÙˆÙ‚Øª Ø§Ù„Ù…Ø­Ø¯Ø¯. ÙŠØ±Ø¬Ù‰ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© Ù…Ø±Ø© Ø£Ø®Ø±Ù‰.',
      'signingYouIn': 'Ø¬Ø§Ø±Ù ØªØ³Ø¬ÙŠÙ„ Ø¯Ø®ÙˆÙ„Ùƒ...',
      'finishingYourAccountSetup': 'Ø¬Ø§Ø±Ù Ø¥ÙƒÙ…Ø§Ù„ Ø¥Ø¹Ø¯Ø§Ø¯ Ø­Ø³Ø§Ø¨Ùƒ...',
      'preparingYourAccount': 'Ø¬Ø§Ø±Ù ØªØ¬Ù‡ÙŠØ² Ø­Ø³Ø§Ø¨Ùƒ...',
      'copyErrorDetails': 'Ù†Ø³Ø® ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø®Ø·Ø£',
      'errorDetailsCopied': 'ØªÙ… Ù†Ø³Ø® ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø®Ø·Ø£ Ø¥Ù„Ù‰ Ø§Ù„Ø­Ø§ÙØ¸Ø©',
      'reviews': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ…Ø§Øª',
      'writeReview': 'Ø§ÙƒØªØ¨ ØªÙ‚ÙŠÙŠÙ…Ø§Ù‹',
      'noReviewsYet': 'Ù„Ø§ ØªÙˆØ¬Ø¯ ØªÙ‚ÙŠÙŠÙ…Ø§Øª Ø¨Ø¹Ø¯',
      'storeOwnersCannotWriteReviews': 'Ù„Ø§ ÙŠÙ…ÙƒÙ† Ù„Ø£ØµØ­Ø§Ø¨ Ø§Ù„Ù…ØªØ§Ø¬Ø± ÙƒØªØ§Ø¨Ø© ØªÙ‚ÙŠÙŠÙ…Ø§Øª.',
      'ratingLabel': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ…:',
      'reviewTitleOptional': 'Ø§Ù„Ø¹Ù†ÙˆØ§Ù† (Ø§Ø®ØªÙŠØ§Ø±ÙŠ)',
      'reviewTextLabel': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'pleaseWriteAtLeastFiveCharacters': 'ÙŠØ±Ø¬Ù‰ ÙƒØªØ§Ø¨Ø© 5 Ø£Ø­Ø±Ù Ø¹Ù„Ù‰ Ø§Ù„Ø£Ù‚Ù„',
      'submitReview': 'Ø¥Ø±Ø³Ø§Ù„ Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'pleaseSignInToSubmitReview': 'ÙŠØ±Ø¬Ù‰ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„Ø¥Ø±Ø³Ø§Ù„ ØªÙ‚ÙŠÙŠÙ…',
      'reviewSubmitted': 'ØªÙ… Ø¥Ø±Ø³Ø§Ù„ Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'failedToSubmitReview': 'ÙØ´Ù„ Ø¥Ø±Ø³Ø§Ù„ Ø§Ù„ØªÙ‚ÙŠÙŠÙ…: {error}',
      'verifiedPurchase': 'Ø¹Ù…Ù„ÙŠØ© Ø´Ø±Ø§Ø¡ Ù…ÙˆØ«Ù‚Ø©',
      'edit': 'ØªØ¹Ø¯ÙŠÙ„',
      'editReview': 'ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'save': 'Ø­ÙØ¸',
      'responseFromStoreOwner': 'Ø±Ø¯ Ù…Ù† ØµØ§Ø­Ø¨ Ø§Ù„Ù…ØªØ¬Ø±',
      'rateYourExperience': 'Ù‚ÙŠÙ‘Ù… ØªØ¬Ø±Ø¨ØªÙƒ',
      'shareDetails': 'Ø´Ø§Ø±Ùƒ Ø§Ù„ØªÙØ§ØµÙŠÙ„...',
      'noText': 'Ù„Ø§ ÙŠÙˆØ¬Ø¯ Ù†Øµ',
      'next': 'Ø§Ù„ØªØ§Ù„ÙŠ',
      'accountSettings': 'Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª Ø§Ù„Ø­Ø³Ø§Ø¨',
      'notSignedIn': 'Ù„Ù… ÙŠØªÙ… ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø¯Ø®ÙˆÙ„',
      'signInToAccessYourAccountSettingsAndManageYourOrders':
          'Ø³Ø¬Ù‘Ù„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„Ù„ÙˆØµÙˆÙ„ Ø¥Ù„Ù‰ Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª Ø­Ø³Ø§Ø¨Ùƒ ÙˆØ¥Ø¯Ø§Ø±Ø© Ø·Ù„Ø¨Ø§ØªÙƒ',
      'userAccount': 'Ø­Ø³Ø§Ø¨ Ø§Ù„Ù…Ø³ØªØ®Ø¯Ù…',
      'noEmail': 'Ù„Ø§ ÙŠÙˆØ¬Ø¯ Ø¨Ø±ÙŠØ¯ Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ',
      'accountType': 'Ù†ÙˆØ¹ Ø§Ù„Ø­Ø³Ø§Ø¨',
      'manageYourStoreAndReachCustomers': 'Ø£Ø¯Ø± Ù…ØªØ¬Ø±Ùƒ ÙˆØ§ØµÙ„ Ø¥Ù„Ù‰ Ø§Ù„Ø¹Ù…Ù„Ø§Ø¡',
      'storeDashboardSetupGuidance':
          'Ù…ØªØ¬Ø±Ùƒ Ø¨Ù‚Ù‰ Ø´ØºØ§Ù„. Ø§Ù„Ø®Ø·ÙˆØ© Ø§Ù„Ø¬Ø§ÙŠØ©: Ø¶ÙŠÙ Ø£ÙˆÙ„ Ù…Ù†ØªØ¬ Ø¹Ø´Ø§Ù† ØªØ¨Ø¯Ø£ ØªÙˆØµÙ„ Ù„Ø¹Ù…Ù„Ø§Ø¡.',
      'pleaseLogInToViewAnalytics': 'Ø³Ø¬Ù‘Ù„ Ø¯Ø®ÙˆÙ„Ùƒ Ø¹Ø´Ø§Ù† ØªØ´ÙˆÙ Ø§Ù„ØªØ­Ù„ÙŠÙ„Ø§Øª',
      'manageTables': 'Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ø·Ø§ÙˆÙ„Ø§Øª',
      'browseProductsAndPlaceOrders': 'ØªØµÙØ­ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª ÙˆÙ‚Ø¯Ù‘Ù… Ø§Ù„Ø·Ù„Ø¨Ø§Øª',
      'switching': 'Ø¬Ø§Ø±Ù Ø§Ù„ØªØ¨Ø¯ÙŠÙ„...',
      'switchRole': 'ØªØ¨Ø¯ÙŠÙ„ Ø§Ù„Ø¯ÙˆØ±',
      'switchRoleDialogContent':
          'Ø£Ù†Øª Ø­Ø§Ù„ÙŠØ§Ù‹ {currentRole}.\n\nÙ‡Ù„ ØªØ±ÙŠØ¯ Ø§Ù„ØªØ¨Ø¯ÙŠÙ„ Ø¥Ù„Ù‰ {targetRole}ØŸ',
      'switchToRoleButton': 'Ø§Ù„ØªØ¨Ø¯ÙŠÙ„ Ø¥Ù„Ù‰ {role}',
      'roleSwitchedSuccessfully': 'ØªÙ… ØªØ¨Ø¯ÙŠÙ„ Ø§Ù„Ø¯ÙˆØ± Ø¨Ù†Ø¬Ø§Ø­!',
      'failedToSwitchRole': 'ÙØ´Ù„ ØªØ¨Ø¯ÙŠÙ„ Ø§Ù„Ø¯ÙˆØ±',
      'security': 'Ø§Ù„Ø£Ù…Ø§Ù†',
      'dangerZone': 'Ù…Ù†Ø·Ù‚Ø© Ø®Ø·Ø±Ø©',
      'notSet': 'ØºÙŠØ± Ù…Ø­Ø¯Ø¯',
      'areYouSureYouWantToSignOut': 'Ù‡Ù„ Ø£Ù†Øª Ù…ØªØ£ÙƒØ¯ Ø£Ù†Ùƒ ØªØ±ÙŠØ¯ ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø®Ø±ÙˆØ¬ØŸ',
      'favoriteStore': 'Ø¥Ø¶Ø§ÙØ© Ø§Ù„Ù…ØªØ¬Ø± Ø¥Ù„Ù‰ Ø§Ù„Ù…ÙØ¶Ù„Ø©',
      'noReviewsFound': 'Ù„Ù… ÙŠØªÙ… Ø§Ù„Ø¹Ø«ÙˆØ± Ø¹Ù„Ù‰ ØªÙ‚ÙŠÙŠÙ…Ø§Øª',
      'showingStarReviews': 'Ø¹Ø±Ø¶ ØªÙ‚ÙŠÙŠÙ…Ø§Øª {stars} Ù†Ø¬ÙˆÙ…',
      'clearStarFilter': 'Ù…Ø³Ø­ ÙÙ„ØªØ± {stars} Ù†Ø¬ÙˆÙ…',
      'best': 'Ø§Ù„Ø£ÙØ¶Ù„',
      'helpful': 'Ø§Ù„Ø£ÙƒØ«Ø± ÙØ§Ø¦Ø¯Ø©',
      'loveReaction': 'Ø¥Ø¹Ø¬Ø§Ø¨',
      'funnyReaction': 'Ù…Ø¶Ø­Ùƒ',
      'newest': 'Ø§Ù„Ø£Ø­Ø¯Ø«',
      'lowest': 'Ø§Ù„Ø£Ù‚Ù„',
      'thisFeatureIsOnlyAvailableForStoreOwners':
          'Ù‡Ø°Ù‡ Ø§Ù„Ù…ÙŠØ²Ø© Ù…ØªØ§Ø­Ø© ÙÙ‚Ø· Ù„Ø£ØµØ­Ø§Ø¨ Ø§Ù„Ù…ØªØ§Ø¬Ø±',
      'emailLabel': 'Ø§Ù„Ø¨Ø±ÙŠØ¯ Ø§Ù„Ø¥Ù„ÙƒØªØ±ÙˆÙ†ÙŠ',
      'selectCategoryToViewMap': 'Ø§Ø®ØªØ± ÙØ¦Ø© Ù„Ø¹Ø±Ø¶ Ø§Ù„Ø®Ø±ÙŠØ·Ø©',
      'errorTitle': 'Ø®Ø·Ø£',
      'copyLink': 'Ù†Ø³Ø® Ø§Ù„Ø±Ø§Ø¨Ø·',
      'shareVia': 'Ù…Ø´Ø§Ø±ÙƒØ© Ø¹Ø¨Ø±...',
      'showQrCode': 'Ø¹Ø±Ø¶ Ø±Ù…Ø² QR',
      'linkCopied': 'ØªÙ… Ù†Ø³Ø® Ø§Ù„Ø±Ø§Ø¨Ø·',
      'checkThisProduct': 'Ø§Ø·Ù„Ø¹ Ø¹Ù„Ù‰ Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬',
      'enableNotifications': 'ØªÙØ¹ÙŠÙ„ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'notificationPermissionPrompt':
          'Ù„ØªÙ„Ù‚ÙŠ Ø§Ù„ØªØ­Ø¯ÙŠØ«Ø§Øª Ø§Ù„Ù…Ù‡Ù…Ø© Ø­ÙˆÙ„ Ø·Ù„Ø¨Ø§ØªÙƒ ÙˆØ±Ø³Ø§Ø¦Ù„ÙƒØŒ ÙŠØ±Ø¬Ù‰ ØªÙØ¹ÙŠÙ„ Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ù„ØªØ·Ø¨ÙŠÙ‚ MyAgoraz.',
      'notNow': 'Ù„ÙŠØ³ Ø§Ù„Ø¢Ù†',
      'enable': 'ØªÙØ¹ÙŠÙ„',
      'notificationPermissions': 'Ø£Ø°ÙˆÙ†Ø§Øª Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'notificationPermissionsRequired':
          'Ø£Ø°ÙˆÙ†Ø§Øª Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ù…Ø·Ù„ÙˆØ¨Ø© Ù„ØªÙ„Ù‚ÙŠ Ø§Ù„ØªØ­Ø¯ÙŠØ«Ø§Øª Ø§Ù„Ù…Ù‡Ù…Ø©. ÙŠØ±Ø¬Ù‰ ØªÙØ¹ÙŠÙ„Ù‡Ø§ Ù…Ù† Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª Ø¬Ù‡Ø§Ø²Ùƒ.',
      'openSettings': 'ÙØªØ­ Ø§Ù„Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª',
      'notificationsEnabled': 'Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ù…ÙØ¹Ù„Ø©',
      'notificationsDisabled': 'Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ù…Ø¹Ø·Ù„Ø©',
      'notificationPermissionNotDetermined': 'Ù„Ù… ÙŠØªÙ… ØªØ­Ø¯ÙŠØ¯ Ø¥Ø°Ù† Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª',
      'provisionalNotificationsEnabled': 'Ø§Ù„Ø¥Ø´Ø¹Ø§Ø±Ø§Øª Ø§Ù„Ù…Ø¤Ù‚ØªØ© Ù…ÙØ¹Ù„Ø©',
      'browseCuratedPicksNearby': 'ØªØµÙØ­ Ø§Ø®ØªÙŠØ§Ø±Ø§Øª Ù…Ù†Ø³Ù‚Ø© Ù‚Ø±ÙŠØ¨Ø© Ù…Ù†Ùƒ',
      'recommendationForYou': 'Ø§Ù‚ØªØ±Ø§Ø­Ø§Øª Ù„Ùƒ',
      'noRankingsAvailable': 'Ù„Ø§ ØªÙˆØ¬Ø¯ ØªØµÙ†ÙŠÙØ§Øª Ù…ØªØ§Ø­Ø©',
      'agoraRatings': 'ØªÙ‚ÙŠÙŠÙ…Ø§Øª Ø£ØºÙˆØ±Ø§',
      'viewAll': 'Ø¹Ø±Ø¶ Ø§Ù„ÙƒÙ„',
      'freshRecommendationsWillAppearHereAsNearbyStoresGoLive':
          'Ø³ØªØ¸Ù‡Ø± Ø§Ù„ØªÙˆØµÙŠØ§Øª Ø§Ù„Ø¬Ø¯ÙŠØ¯Ø© Ù‡Ù†Ø§ Ø¹Ù†Ø¯Ù…Ø§ ØªØµØ¨Ø­ Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù‚Ø±ÙŠØ¨Ø© Ù…ØªØ§Ø­Ø©.',
      'storesUnavailable': 'Ø§Ù„Ù…ØªØ§Ø¬Ø± ØºÙŠØ± Ù…ØªØ§Ø­Ø©',
      'couldNotLoadStoreRecommendationsRightNow':
          'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ ØªÙˆØµÙŠØ§Øª Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø­Ø§Ù„ÙŠØ§Ù‹.',
      'updatedSuccessfully': 'ØªÙ… Ø§Ù„ØªØ­Ø¯ÙŠØ« Ø¨Ù†Ø¬Ø§Ø­',
      'orderTrackingComingSoon': 'ØªØªØ¨Ø¹ Ø§Ù„Ø·Ù„Ø¨ Ø³ÙŠØªÙˆÙØ± Ù‚Ø±ÙŠØ¨Ø§Ù‹',
      'orderDetailsComingSoon': 'ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø·Ù„Ø¨ Ø³ØªØªÙˆÙØ± Ù‚Ø±ÙŠØ¨Ø§Ù‹',
      'unableToLoadOrders': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ø·Ù„Ø¨Ø§Øª',
      'productNotAvailable': 'Ø§Ù„Ù…Ù†ØªØ¬ ØºÙŠØ± Ù…ØªØ§Ø­',
      'storeUnavailable': 'Ø§Ù„Ù…ØªØ¬Ø± ØºÙŠØ± Ù…ØªØ§Ø­',
      'noDeliveryAddressAdded': 'Ù„Ù… ØªØªÙ… Ø¥Ø¶Ø§ÙØ© Ø¹Ù†ÙˆØ§Ù† Ø§Ù„ØªÙˆØµÙŠÙ„',
      'delivery': 'ØªÙˆØµÙŠÙ„',
      'pickup': 'Ø§Ø³ØªÙ„Ø§Ù…',
      'cash': 'ÙƒØ§Ø´',
      'card': 'Ø¨Ø·Ø§Ù‚Ø©',
      'online': 'Ø£ÙˆÙ†Ù„Ø§ÙŠÙ†',
      'wallet': 'Ù…Ø­ÙØ¸Ø©',
      'confirmed': 'ØªÙ… Ø§Ù„ØªØ£ÙƒÙŠØ¯',
      // Ø´Ø§Ø´Ø© 1a â€” Ø§Ù„ØªØ±ØªÙŠØ¨ (ÙˆØ§Ø¬Ù‡Ø© Ø§Ù„Ù…ØªØ¬Ø± Ø§Ù„Ø£ÙˆÙ„Ù‰ + Ø³Ù„Ù… Ø§Ù„Ù…Ù†Ø§ÙØ³Ø©).
      'rankedUpdatingLive': 'ØªØ­Ø¯ÙŠØ« Ù…Ø¨Ø§Ø´Ø±',
      'rankedInCity': 'Ø§Ù„ØªØ±ØªÙŠØ¨ ÙÙŠ {city}',
      'rankedLiveTitle': 'Ø§Ù„ØªØ±ØªÙŠØ¨ Ø§Ù„Ù…Ø¨Ø§Ø´Ø±',
      'rankedEarnedByReviews': 'Ù…ÙƒØªØ³Ø¨ Ø¨Ø§Ù„ØªÙ‚ÙŠÙŠÙ…Ø§ØªØŒ Ù„Ø§ Ø¨Ø§Ù„Ø¥Ø¹Ù„Ø§Ù†Ø§Øª',
      'rankedChasingTopSpot': 'Ø§Ù„Ù…Ù†Ø§ÙØ³Ø© Ø¹Ù„Ù‰ Ø§Ù„ØµØ¯Ø§Ø±Ø©',
      'rankedTopCount': 'Ø£ÙØ¶Ù„ {count}',
      'rankedGoldTier': 'Ø§Ù„ÙØ¦Ø© Ø§Ù„Ø°Ù‡Ø¨ÙŠØ©',
      'rankedRatingFullStrength': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ… Ø¨ÙƒØ§Ù…Ù„ ÙˆØ²Ù†Ù‡',
      'rankedRatingBuilding': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ… Ù‚ÙŠØ¯ Ø§Ù„ØªÙƒÙˆÙŠÙ†',
      'rankedReviewCountOne': 'ØªÙ‚ÙŠÙŠÙ… ÙˆØ§Ø­Ø¯',
      'rankedReviewCountOther': '{count} ØªÙ‚ÙŠÙŠÙ…',
      'rankedBuildingTrust': 'ÙŠØ¨Ù†ÙŠ Ø§Ù„Ø«Ù‚Ø©',
      'rankedNotRatedYet': 'Ù„Ù… ÙŠÙÙ‚ÙŠÙŽÙ‘Ù… Ø¨Ø¹Ø¯',
      'rankedJustMoved': 'ØªØ­Ø±Ùƒ Ù„Ù„ØªÙˆ',
      'rankedHoldingPosition': 'ÙŠØ­Ø§ÙØ¸ Ø¹Ù„Ù‰ Ù…Ø±ÙƒØ²Ù‡',
      'rankedNoChallengersYet': 'Ù„Ø§ ÙŠÙˆØ¬Ø¯ Ù…Ù†Ø§ÙØ³ÙˆÙ† Ø¨Ø¹Ø¯',
      'rankedNoChallengersBody':
          'Ù‡Ø°Ø§ Ù‡Ùˆ Ø§Ù„Ù…ØªØ¬Ø± Ø§Ù„ÙˆØ­ÙŠØ¯ Ø§Ù„Ù…ÙØ±ØªÙŽÙ‘Ø¨ Ù‡Ù†Ø§ Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†. ÙŠÙ…ØªÙ„Ø¦ Ø§Ù„Ø³Ù„Ù… ÙƒÙ„Ù…Ø§ Ø¬Ù…Ø¹Øª Ù…ØªØ§Ø¬Ø± Ø£Ø®Ø±Ù‰ ØªÙ‚ÙŠÙŠÙ…Ø§Øª.',
      'rankedBoardEmptyTitle': 'Ù„Ø§ ÙŠÙˆØ¬Ø¯ ØªØ±ØªÙŠØ¨ Ù‡Ù†Ø§ Ø¨Ø¹Ø¯',
      'rankedBoardEmptyBody':
          'ØªØ¸Ù‡Ø± Ø§Ù„Ù„ÙˆØ­Ø© Ø¨Ù…Ø¬Ø±Ø¯ Ø£Ù† ØªØ¨Ø¯Ø£ Ø§Ù„Ù…ØªØ§Ø¬Ø± ÙÙŠ Ø¬Ù…Ø¹ Ø§Ù„ØªÙ‚ÙŠÙŠÙ…Ø§Øª.',
      'rankedBoardUnavailable': 'Ø§Ù„ØªØ±ØªÙŠØ¨ Ø§Ù„Ù…Ø¨Ø§Ø´Ø± ØºÙŠØ± Ù…ØªØ§Ø­ Ø§Ù„Ø¢Ù†.',
      'rankedSearchTooltip': 'Ø§Ù„Ø¨Ø­Ø« Ø¹Ù† Ø§Ù„Ù…ØªØ§Ø¬Ø±',
      'rankedFiltersTooltip': 'Ø§Ù„ØªØ±ØªÙŠØ¨ ÙˆØ§Ù„ØªØµÙÙŠØ©',
      'rankedKmAway': '{km} ÙƒÙ…',
      // Screen 1e â€” Near me, map-first.
      'nearMeSearchHint': 'Ø§Ø¨Ø­Ø« Ø¹Ù† Ù…ØªØ§Ø¬Ø± Ù‚Ø±ÙŠØ¨Ø© Ù…Ù†Ùƒ',
      'nearMeSheetEyebrow': 'Ø§Ù„Ù…ØªØ§Ø¬Ø± Ø­Ø³Ø¨ Ø§Ù„ØªØ±ØªÙŠØ¨',
      'nearMeStoreCountOne': 'Ù…ØªØ¬Ø± ÙˆØ§Ø­Ø¯',
      'nearMeStoreCountOther': '{count} Ù…ØªØ¬Ø±',
      'nearMeLeaderLegend': 'Ø§Ù„Ø¯Ø¨ÙˆØ³ Ø§Ù„Ù…Ù…ØªÙ„Ø¦ ÙŠØªØµØ¯Ø± Ø§Ù„ØªØ±ØªÙŠØ¨',
      'nearMeNoDistances': 'ÙØ¹Ù‘Ù„ Ø§Ù„Ù…ÙˆÙ‚Ø¹ Ù„Ø¹Ø±Ø¶ Ø§Ù„Ù…Ø³Ø§ÙØ§Øª',
      'nearMeNoMappedStores': 'Ù„Ø§ ÙŠÙˆØ¬Ø¯ Ù…ØªØ¬Ø± Ù‡Ù†Ø§ Ù„Ù‡ Ø¥Ø­Ø¯Ø§Ø«ÙŠØ§Øª Ø¹Ù„Ù‰ Ø§Ù„Ø®Ø±ÙŠØ·Ø© Ø¨Ø¹Ø¯',
      // Screen 2i â€” onboarding, role selection.
      'roleWhichSideTitle': 'ÙÙŠ Ø£ÙŠ Ø¬Ø§Ù†Ø¨ Ù…Ù† Ø§Ù„Ø³ÙˆÙ‚ Ø£Ù†ØªØŸ',
      'roleSwitchLaterBody':
          'ÙŠÙ…ÙƒÙ†Ùƒ Ø§Ù„ØªØ¨Ø¯ÙŠÙ„ Ù„Ø§Ø­Ù‚Ø§Ù‹. Ù‡Ø°Ø§ ÙŠØ­Ø¯Ø¯ ÙÙ‚Ø· Ù…Ø§ ØªØ±Ø§Ù‡ Ø£ÙˆÙ„Ø§Ù‹.',
      'roleRunStoreTitle': 'Ø£Ù†Ø§ ØµØ§Ø­Ø¨ Ù…ØªØ¬Ø±',
      'roleRunStoreBody':
          'Ø§Ø¸Ù‡Ø± Ù„Ù„Ù…ØªØ³ÙˆÙ‚ÙŠÙ† Ø¹Ø¨Ø± Ø§Ù„ØªØ±ØªÙŠØ¨ØŒ ÙˆØ§Ù†Ø´Ø± ÙÙŠ Ø§Ù„Ù…ÙˆØ¬Ø²ØŒ ÙˆØ£Ø¯Ø± Ø·Ù„Ø¨Ø§ØªÙƒ Ù…Ù† Ø£ÙˆÙ„Ù‡Ø§ Ø¥Ù„Ù‰ Ø¢Ø®Ø±Ù‡Ø§.',
      'roleShopTitle': 'Ø£Ù†Ø§ Ù‡Ù†Ø§ Ù„Ù„ØªØ³ÙˆÙ‚',
      'roleShopBody':
          'ØªØ§Ø¨Ø¹ Ø§Ù„ØªØ±ØªÙŠØ¨ Ø§Ù„Ù…Ø¨Ø§Ø´Ø± Ù„Ù„Ù…ØªØ§Ø¬Ø± Ø§Ù„Ù‚Ø±ÙŠØ¨Ø©ØŒ ÙˆØªØ§Ø¨Ø¹ Ù…Ø§ ÙŠØ¹Ø¬Ø¨Ùƒ Ù…Ù†Ù‡Ø§ØŒ ÙˆØ§Ø·Ù„Ø¨ ØªÙˆØµÙŠÙ„Ø§Ù‹ Ø£Ùˆ Ø§Ø³ØªÙ„Ù… Ù…Ù† Ø§Ù„Ù…ØªØ¬Ø±.',
      'roleContinueLabel': 'Ù…ØªØ§Ø¨Ø¹Ø©',
      'roleChooseOneHint': 'Ø§Ø®ØªØ± ÙˆØ§Ø­Ø¯Ø§Ù‹ Ù„Ù„Ù…ØªØ§Ø¨Ø¹Ø©.',
      'roleContinueAsShopper': 'Ø§Ù„Ù…ØªØ§Ø¨Ø¹Ø© ÙƒÙ…ØªØ³ÙˆÙ‚',
      'roleContinueAsStore': 'Ø§Ù„Ù…ØªØ§Ø¨Ø¹Ø© ÙƒØµØ§Ø­Ø¨ Ù…ØªØ¬Ø±',
      'roleNextForShopper': 'Ø§Ù„ØªØ§Ù„ÙŠ: Ø§Ø³Ù…Ùƒ ÙˆØ±Ù‚Ù… Ù‡Ø§ØªÙÙƒ ÙˆØµÙˆØ±Ø© Ø¥Ù† Ø£Ø±Ø¯Øª.',
      'roleNextForStore': 'Ø§Ù„ØªØ§Ù„ÙŠ: Ø§Ø³Ù… Ù…ØªØ¬Ø±Ùƒ ÙˆÙ…ÙˆÙ‚Ø¹Ù‡ ÙˆØ³Ø§Ø¹Ø§Øª Ø§Ù„Ø¹Ù…Ù„.',
      'rolePreparingTitle': 'Ù†Ø¬Ù‡Ù‘Ø² Ø­Ø³Ø§Ø¨Ùƒ',
      'rolePreparingBody': 'Ù†ØªØ­Ù‚Ù‚ Ù…Ù† Ø¯ÙˆØ±Ùƒ Ø§Ù„Ù…Ø­ÙÙˆØ¸ Ù‚Ø¨Ù„ Ø£Ù† Ù†Ø³Ø£Ù„Ùƒ Ø£ÙŠ Ø´ÙŠØ¡.',
      'roleVerifyFailedTitle': 'ØªØ¹Ø°Ø± Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø­Ø³Ø§Ø¨Ùƒ Ø­ØªÙ‰ Ø§Ù„Ø¢Ù†',
      'roleVerifyFailedBody':
          'Ø£Ø¹Ø¯ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© ÙˆØ³Ù†Ø¬Ù„Ø¨ Ù…Ù„ÙÙƒ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰. Ù„Ù… ÙŠÙØ­ÙØ¸ Ø£ÙŠ Ø´ÙŠØ¡.',
      'roleWelcomeBackTitle': 'Ø£Ù‡Ù„Ø§Ù‹ Ø¨Ø¹ÙˆØ¯ØªÙƒ',
      'roleWelcomeBackBody': 'Ù„Ù‚Ø¯ Ø§Ø®ØªØ±Øª Ù…Ù† Ù‚Ø¨Ù„. Ù†Ø£Ø®Ø°Ùƒ Ø¥Ù„Ù‰ Ù‡Ù†Ø§Ùƒ Ø§Ù„Ø¢Ù†.',
      'roleSaveFailedTitle': 'ØªØ¹Ø°Ø± Ø­ÙØ¸ Ø§Ø®ØªÙŠØ§Ø±Ùƒ',
      // Ø´Ø§Ø´Ø© 2b â€” Ù…Ù„Ù Ø§Ù„Ù…ØªØ¬Ø± (Ø§Ù„ØºÙ„Ø§ÙØŒ Ø¨Ø·Ø§Ù‚Ø§Øª Ø§Ù„Ø£Ø±Ù‚Ø§Ù…ØŒ Ø£Ø²Ø±Ø§Ø± Ø§Ù„Ø¥Ø¬Ø±Ø§Ø¡Ø§ØªØŒ Ø§Ù„Ø£Ù‚Ø³Ø§Ù…).
      'storeRankEyebrow': 'Ø§Ù„ØªØ±ØªÙŠØ¨',
      'storeScoreEyebrow': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'storeDistanceEyebrow': 'Ø§Ù„Ù…Ø³Ø§ÙØ©',
      'storeRankedInLive': 'ÙÙŠ {category}ØŒ Ù…Ø¨Ø§Ø´Ø±',
      'storeRankedOverallLive': 'Ø§Ù„ØªØ±ØªÙŠØ¨ Ø§Ù„Ø¹Ø§Ù…ØŒ Ù…Ø¨Ø§Ø´Ø±',
      'storeMovedUpThisMonth': 'ØµØ¹Ø¯ {count} Ø¹Ù† Ø§Ù„Ø´Ù‡Ø± Ø§Ù„Ù…Ø§Ø¶ÙŠ',
      'storeMovedDownThisMonth': 'Ù†Ø²Ù„ {count} Ø¹Ù† Ø§Ù„Ø´Ù‡Ø± Ø§Ù„Ù…Ø§Ø¶ÙŠ',
      'storeServiceDelivery': 'Ø§Ù„ØªÙˆØµÙŠÙ„ Ù…ØªØ§Ø­',
      'storeServiceInStore': 'ÙÙŠ Ø§Ù„Ù…ØªØ¬Ø± ÙÙ‚Ø·',
      'storeChatAction': 'Ù…Ø­Ø§Ø¯Ø«Ø©',
      'storeKmUnit': 'ÙƒÙ…',
      'storeChatUnavailable': 'ØªØ¹Ø°Ø± ÙØªØ­ Ø§Ù„Ù…Ø­Ø§Ø¯Ø«Ø© Ø§Ù„Ø¢Ù†.',
      // Screen 1c â€” Search (products and stores, never mixed).
      'searchSplitHint': 'Ø§Ø¨Ø­Ø« ÙÙŠ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª ÙˆØ§Ù„Ù…ØªØ§Ø¬Ø±',
      'searchClearQuery': 'Ù…Ø³Ø­ Ø§Ù„Ø¨Ø­Ø«',
      'searchSegmentProducts': 'Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª',
      'searchSegmentStores': 'Ø§Ù„Ù…ØªØ§Ø¬Ø±',
      'searchCountsSummary': '{products} Ù…Ù†ØªØ¬ Â· {stores} Ù…ØªØ¬Ø±',
      'searchOrderBestRanked': 'Ø§Ù„Ø£Ø¹Ù„Ù‰ ØªØ±ØªÙŠØ¨Ù‹Ø§',
      'searchOrderNewest': 'Ø§Ù„Ø£Ø­Ø¯Ø«',
      'searchOrderPriceLowHigh': 'Ø§Ù„Ø³Ø¹Ø±: Ø§Ù„Ø£Ù‚Ù„ Ø£ÙˆÙ„Ø§Ù‹',
      'searchOrderPriceHighLow': 'Ø§Ù„Ø³Ø¹Ø±: Ø§Ù„Ø£Ø¹Ù„Ù‰ Ø£ÙˆÙ„Ø§Ù‹',
      'searchOrderTooltip': 'ØªØºÙŠÙŠØ± Ø§Ù„ØªØ±ØªÙŠØ¨',
      'searchFilterPrice': 'Ø§Ù„Ø³Ø¹Ø±',
      'searchFilterCategory': 'Ø§Ù„ÙØ¦Ø©',
      'searchFilterLocation': 'Ø§Ù„Ù…ÙˆÙ‚Ø¹',
      'searchPriceUnder': 'Ø£Ù‚Ù„ Ù…Ù† {max} Ø¬.Ù…',
      'searchPriceBetween': '{min}â€“{max} Ø¬.Ù…',
      'searchClearFilter': 'Ø¥Ø²Ø§Ù„Ø© {filter}',
      'searchPromotedEyebrow': 'Ø§Ù„Ù…ØªØ¬Ø± Ø§Ù„Ø£Ø¹Ù„Ù‰ ØªØ±ØªÙŠØ¨Ù‹Ø§ Ù„Ù‡Ø°Ø§ Ø§Ù„Ø¨Ø­Ø«',
      'searchPromotedRankInCategory': 'ÙÙŠ {category}',
      'searchPromotedRankOverall': 'Ø§Ù„ØªØ±ØªÙŠØ¨ Ø§Ù„Ø¹Ø§Ù…',
      'searchOpenStore': 'Ø§ÙØªØ­',
      'searchStoreMatchesOne': 'Ù…Ù†ØªØ¬ ÙˆØ§Ø­Ø¯ Ù…Ø·Ø§Ø¨Ù‚',
      'searchStoreMatchesOther': '{count} Ù…Ù†ØªØ¬ Ù…Ø·Ø§Ø¨Ù‚',
      'searchStoreMatchedByName': 'Ù…Ø·Ø§Ø¨Ù‚ Ø¨Ø§Ù„Ø§Ø³Ù…',
      'searchStoreUnranked': 'ØºÙŠØ± Ù…ØµÙ†Ù‘Ù Ø¨Ø¹Ø¯',
      'searchNoProductsTitle': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…Ù†ØªØ¬Ø§Øª Ù…Ø·Ø§Ø¨Ù‚Ø©',
      'searchNoProductsBody':
          'Ù…Ø§ Ø²Ø§Ù„Øª Ù‡Ù†Ø§Ùƒ Ù…ØªØ§Ø¬Ø± Ù…Ø·Ø§Ø¨Ù‚Ø© Ù„Ù‡Ø°Ø§ Ø§Ù„Ø¨Ø­Ø«. Ø§Ù†ØªÙ‚Ù„ Ø¥Ù„Ù‰ Ø§Ù„Ù…ØªØ§Ø¬Ø± Ù„Ù…Ø¹Ø±ÙØªÙ‡Ø§.',
      'searchNoStoresTitle': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù…ØªØ§Ø¬Ø± Ù…Ø·Ø§Ø¨Ù‚Ø©',
      'searchNoStoresBody':
          'Ù…Ø§ Ø²Ø§Ù„Øª Ù‡Ù†Ø§Ùƒ Ù…Ù†ØªØ¬Ø§Øª Ù…Ø·Ø§Ø¨Ù‚Ø© Ù„Ù‡Ø°Ø§ Ø§Ù„Ø¨Ø­Ø«. Ø§Ù†ØªÙ‚Ù„ Ø¥Ù„Ù‰ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª Ù„Ø¹Ø±Ø¶Ù‡Ø§.',
      'searchNothingTitle': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ù†ØªØ§Ø¦Ø¬',
      'searchNothingBody': 'Ø¬Ø±Ù‘Ø¨ ÙƒÙ„Ù…Ø§Øª Ø£Ù‚Ù„ØŒ Ø£Ùˆ Ø£Ø²Ù„ Ø£Ø­Ø¯ Ø§Ù„Ù…Ø±Ø´Ø­Ø§Øª.',
      'searchResultsUnavailable': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø§Ù„Ù†ØªØ§Ø¦Ø¬ Ø§Ù„Ø¢Ù†.',
      'searchAddToCartFailed': 'ØªØ¹Ø°Ø±Øª Ø¥Ø¶Ø§ÙØ© Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ Ø¥Ù„Ù‰ Ø§Ù„Ø³Ù„Ø© Ø§Ù„Ø¢Ù†.',
      'searchAddToCartPending': 'Ø¬Ø§Ø±Ù Ø§Ù„ØªØ­Ù‚Ù‚ Ù…Ù† Ø¬Ù„Ø³ØªÙƒâ€¦',
      'storeProfileMissingTitle': 'Ù‡Ø°Ø§ Ø§Ù„Ù…ØªØ¬Ø± ØºÙŠØ± Ù…ØªØ§Ø­',
      'storeProfileMissingBody':
          'Ù‚Ø¯ ÙŠÙƒÙˆÙ† Ø§Ù„Ø±Ø§Ø¨Ø· Ù‚Ø¯ÙŠÙ…Ø§Ù‹ØŒ Ø£Ùˆ ØªÙ…Øª Ø¥Ø²Ø§Ù„Ø© Ø§Ù„Ù…ØªØ¬Ø±.',
      // Ø´Ø§Ø´Ø© 1d â€” ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ù…Ù†ØªØ¬ (Ø§Ù„ØµÙˆØ±Ø©ØŒ Ø§Ù„Ø³Ø¹Ø±ØŒ ØªØ±ØªÙŠØ¨ Ø§Ù„Ù…ØªØ¬Ø±ØŒ Ø´Ø±ÙŠØ· Ø§Ù„Ø¥Ø¬Ø±Ø§Ø¡Ø§Øª).
      'productReviewsTile': 'Ø§Ù„Ù…Ø±Ø§Ø¬Ø¹Ø§Øª',
      'productFromYou': 'Ù…Ù† Ù…ÙˆÙ‚Ø¹Ùƒ',
      'productStoreCityTile': 'Ù…Ø¯ÙŠÙ†Ø© Ø§Ù„Ù…ØªØ¬Ø±',
      'productBuyNow': 'Ø§Ø´ØªØ±Ù Ø§Ù„Ø¢Ù†',
      'productInStock': 'Ù…ØªÙˆÙØ±',
      'productInStorePickup': 'Ø§Ø³ØªÙ„Ø§Ù… Ù…Ù† Ø§Ù„Ù…ØªØ¬Ø±',
      'productNoDescription': 'Ù„Ù… ÙŠÙƒØªØ¨ Ø§Ù„Ù…ØªØ¬Ø± ÙˆØµÙØ§Ù‹ Ù„Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ Ø¨Ø¹Ø¯.',
      'productLinkCopied': 'ØªÙ… Ù†Ø³Ø® Ø§Ù„Ø±Ø§Ø¨Ø·',
      'productSignInToSave': 'Ø³Ø¬Ù‘Ù„ Ø§Ù„Ø¯Ø®ÙˆÙ„ Ù„Ø­ÙØ¸ Ø§Ù„Ù…Ù†ØªØ¬Ø§Øª.',
      'productMissingTitle': 'Ù‡Ø°Ø§ Ø§Ù„Ù…Ù†ØªØ¬ ØºÙŠØ± Ù…ØªØ§Ø­',
      'productMissingBody': 'Ù‚Ø¯ ÙŠÙƒÙˆÙ† Ø§Ù„Ø±Ø§Ø¨Ø· Ù‚Ø¯ÙŠÙ…Ø§Ù‹ØŒ Ø£Ùˆ ØªÙ…Øª Ø¥Ø²Ø§Ù„Ø© Ø§Ù„Ù…Ù†ØªØ¬.',
      // Ø¥ØµÙ„Ø§Ø­Ø§Øª: Ù…ÙØªØ§Ø­Ø§ language Ùˆtheme Ù„Ù… ÙŠÙƒÙˆÙ†Ø§ ÙÙŠ Ø£ÙŠ Ù…Ù† Ø§Ù„Ø®Ø±ÙŠØ·ØªÙŠÙ†.
      // ÙˆÙ…ÙØªØ§Ø­Ø§ settings ÙˆmyOrders Ù…ÙˆØ¬ÙˆØ¯Ø§Ù† Ø¨Ø§Ù„Ø¹Ø±Ø¨ÙŠØ© Ø£Ø¹Ù„Ø§Ù‡.
      'language': 'Ø§Ù„Ù„ØºØ©',
      'theme': 'Ø§Ù„Ù…Ø¸Ù‡Ø±',
      // Ø´Ø§Ø´Ø© 2g â€” Ø­Ø³Ø§Ø¨ÙŠ (Ø¨Ø·Ø§Ù‚Ø© Ø§Ù„Ù…Ù„ÙØŒ Ø´Ø¨ÙƒØ© Ø§Ù„Ø¨Ø·Ø§Ù‚Ø§ØªØŒ Ø§Ù„Ù…Ø±Ø§Ø¬Ø¹Ø§ØªØŒ Ø§Ù„Ø¥Ø¹Ø¯Ø§Ø¯Ø§Øª).
      'youEditAction': 'ØªØ¹Ø¯ÙŠÙ„',
      'youAddYourName': 'Ø£Ø¶Ù Ø§Ø³Ù…Ùƒ',
      'youFavouritesLabel': 'Ø§Ù„Ù…ÙØ¶Ù„Ø©',
      'youSavedNone': 'Ù„Ø§ Ø´ÙŠØ¡ Ù…Ø­ÙÙˆØ¸ Ø¨Ø¹Ø¯',
      'youSavedOne': 'Ø¹Ù†ØµØ± Ù…Ø­ÙÙˆØ¸ ÙˆØ§Ø­Ø¯',
      'youSavedMany': '{count} Ø¹Ù†Ø§ØµØ± Ù…Ø­ÙÙˆØ¸Ø©',
      'youOrdersActiveNone': 'Ù„Ø§ Ø·Ù„Ø¨Ø§Øª Ù†Ø´Ø·Ø©',
      'youOrdersActiveOne': 'Ø·Ù„Ø¨ Ù†Ø´Ø· ÙˆØ§Ø­Ø¯',
      'youOrdersActiveMany': '{count} Ø·Ù„Ø¨Ø§Øª Ù†Ø´Ø·Ø©',
      'youCartNone': 'Ø§Ù„Ø³Ù„Ø© ÙØ§Ø±ØºØ©',
      'youCartOne': 'Ø¹Ù†ØµØ± ÙˆØ§Ø­Ø¯',
      'youCartMany': '{count} Ø¹Ù†Ø§ØµØ±',
      'youChatsNone': 'Ù„Ø§ Ø¬Ø¯ÙŠØ¯',
      'youChatsOne': 'Ø±Ø³Ø§Ù„Ø© ÙˆØ§Ø­Ø¯Ø© ØºÙŠØ± Ù…Ù‚Ø±ÙˆØ¡Ø©',
      'youChatsMany': '{count} Ø±Ø³Ø§Ø¦Ù„ ØºÙŠØ± Ù…Ù‚Ø±ÙˆØ¡Ø©',
      'youReviewsTitle': 'Ù…Ø±Ø§Ø¬Ø¹Ø§ØªÙƒ ØªØ­Ø±Ù‘Ùƒ Ø§Ù„ØªØ±ØªÙŠØ¨',
      'youReviewsBody':
          '{reviews} Â· ÙˆØ¬Ø¯Ù‡Ø§ {helpful} Ù…Ù† Ø§Ù„Ù…ØªØ³ÙˆÙ‚ÙŠÙ† Ù…ÙÙŠØ¯Ø©ØŒ ÙˆÙ‡Ø°Ø§ Ø§Ø­ØªÙØ³Ø¨ ÙÙŠ ØªØ±ØªÙŠØ¨ ØªÙ„Ùƒ Ø§Ù„Ù…ØªØ§Ø¬Ø±.',
      'youReviewsBodyNoHelpful': '{reviews}ØŒ ÙˆØªÙØ­ØªØ³Ø¨ ÙÙŠ ØªØ±ØªÙŠØ¨ ØªÙ„Ùƒ Ø§Ù„Ù…ØªØ§Ø¬Ø±.',
      'youReviewsOneWritten': 'Ù…Ø±Ø§Ø¬Ø¹Ø© ÙˆØ§Ø­Ø¯Ø© Ù…ÙƒØªÙˆØ¨Ø©',
      'youReviewsManyWritten': '{count} Ù…Ø±Ø§Ø¬Ø¹Ø§Øª Ù…ÙƒØªÙˆØ¨Ø©',
      'youReviewsEmptyTitle': 'Ø§Ù„Ù…Ø±Ø§Ø¬Ø¹Ø§Øª Ù‡ÙŠ Ù…Ø§ ÙŠØ­Ø±Ù‘Ùƒ Ø§Ù„ØªØ±ØªÙŠØ¨',
      'youReviewsEmptyBody':
          'Ù„Ù… ØªÙƒØªØ¨ ÙˆØ§Ø­Ø¯Ø© Ø¨Ø¹Ø¯. Ù…Ø±Ø§Ø¬Ø¹Ø© Ø¨Ø¹Ø¯ Ø§Ù„Ø·Ù„Ø¨ ØªÙØ­ØªØ³Ø¨ ÙÙŠ ØªØ±ØªÙŠØ¨ Ø°Ù„Ùƒ Ø§Ù„Ù…ØªØ¬Ø±.',
      'youSwitchToBusiness': 'Ø§Ù„ØªØ¨Ø¯ÙŠÙ„ Ø¥Ù„Ù‰ ÙˆØ¶Ø¹ Ø§Ù„Ø£Ø¹Ù…Ø§Ù„',
      'youSignOutConfirmTitle': 'ØªØ³Ø¬ÙŠÙ„ Ø§Ù„Ø®Ø±ÙˆØ¬ØŸ',
      'youSignOutConfirmBody': 'ØªØ¨Ù‚Ù‰ Ù…ÙØ¶Ù„Ø§ØªÙƒ ÙˆØ·Ù„Ø¨Ø§ØªÙƒ ÙˆØ³Ù„ØªÙƒ Ø¹Ù„Ù‰ Ø­Ø³Ø§Ø¨Ùƒ.',
      'youLoadFailedTitle': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ø­Ø³Ø§Ø¨Ùƒ',
      'youLoadFailedBody': 'Ø£Ø¹Ø¯ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© ÙˆØ³Ù†Ø¬Ù„Ø¨Ù‡ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰. Ù„Ù… ÙŠØªØºÙŠØ± Ø£ÙŠ Ø´ÙŠØ¡.',
      // â”€â”€ Screen 2f, Orders â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
      'ordersTabActive': 'Ù†Ø´Ø·Ø©',
      'ordersTabCompleted': 'Ù…ÙƒØªÙ…Ù„Ø©',
      'ordersStatusPreparing': 'Ù‚ÙŠØ¯ Ø§Ù„ØªØ­Ø¶ÙŠØ±',
      'ordersStatusOnTheWay': 'ÙÙŠ Ø§Ù„Ø·Ø±ÙŠÙ‚',
      'ordersStagePlaced': 'ØªÙ… Ø§Ù„Ø·Ù„Ø¨',
      'ordersStagePickedUp': 'ØªÙ… Ø§Ù„Ø§Ø³ØªÙ„Ø§Ù…',
      'ordersItemsOne': 'Ø¹Ù†ØµØ± ÙˆØ§Ø­Ø¯',
      'ordersItemsMany': '{count} Ø¹Ù†Ø§ØµØ±',
      'ordersActiveEmptyTitle': 'Ù„Ø§ ØªÙˆØ¬Ø¯ Ø·Ù„Ø¨Ø§Øª ÙÙŠ Ø§Ù„Ø·Ø±ÙŠÙ‚',
      'ordersActiveEmptyBody': 'ÙŠØ¸Ù‡Ø± Ù‡Ù†Ø§ ØªÙ‚Ø¯Ù‘Ù… Ø£ÙŠ Ø·Ù„Ø¨ ØªÙ‚ÙˆÙ… Ø¨Ù‡ Ø­ØªÙ‰ ÙŠØµÙ„ Ø¥Ù„ÙŠÙƒ.',
      'ordersCompletedEmptyTitle': 'Ù„Ù… ÙŠÙƒØªÙ…Ù„ Ø£ÙŠ Ø·Ù„Ø¨ Ø¨Ø¹Ø¯',
      'ordersCompletedEmptyBody':
          'ØªØ¨Ù‚Ù‰ Ø§Ù„Ø·Ù„Ø¨Ø§Øª Ø§Ù„ØªÙŠ ÙˆØµÙ„Øª ÙˆØ§Ù„ØªÙŠ Ø£ÙÙ„ØºÙŠØª Ù‡Ù†Ø§ØŒ Ù…Ø¹ Ù…Ø§ Ø¯ÙØ¹ØªÙ‡.',
      'ordersDetailsTitle': 'ØªÙØ§ØµÙŠÙ„ Ø§Ù„Ø·Ù„Ø¨',
      'ordersReferenceLabel': 'Ø±Ù‚Ù… Ø§Ù„Ø·Ù„Ø¨',
      'ordersPaymentLabel': 'Ø§Ù„Ø¯ÙØ¹',
      'ordersNoTimelineForCancelled': 'ØªÙ… Ø¥Ù„ØºØ§Ø¡ Ù‡Ø°Ø§ Ø§Ù„Ø·Ù„Ø¨.',
      // Ø§Ù„Ø´Ø§Ø´Ø© 2h â€” Ù„ÙˆØ­Ø© ØªØ­ÙƒÙ… Ø§Ù„Ù…ØªØ¬Ø±.
      'dashboardModeEyebrow': 'ÙˆØ¶Ø¹ Ø§Ù„Ø£Ø¹Ù…Ø§Ù„',
      'dashboardSwitchToShopping': 'Ø§Ù„Ø¹ÙˆØ¯Ø© Ø¥Ù„Ù‰ Ø§Ù„ØªØ³ÙˆÙ‚',
      'dashboardYourStore': 'Ù…ØªØ¬Ø±Ùƒ',
      'dashboardRankEyebrow': 'ØªØ±ØªÙŠØ¨Ùƒ',
      'dashboardRankedIn': 'ÙÙŠ {category}',
      'dashboardRankedOverall': 'Ø¥Ø¬Ù…Ø§Ù„Ø§Ù‹',
      'dashboardScoreEyebrow': 'Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'dashboardOutOfFive': 'Ù…Ù† 5.0',
      'dashboardOrdersEyebrow': 'Ø§Ù„Ø·Ù„Ø¨Ø§Øª',
      'dashboardToday': 'Ø§Ù„ÙŠÙˆÙ…',
      'dashboardClimbTitle': 'ÙƒÙŠÙ ØªØ±ØªÙ‚ÙŠ Ù…Ù† #{rank}',
      'dashboardClimbTitleUnranked': 'ÙƒÙŠÙ ÙŠØ¹Ù…Ù„ Ø§Ù„ØªØ±ØªÙŠØ¨',
      'dashboardRatingWeightTerm': 'ÙˆØ²Ù† Ø§Ù„ØªÙ‚ÙŠÙŠÙ…',
      'dashboardRatingWeightNote':
          'ØªÙ‚ÙŠÙŠÙ…Ùƒ {score} ÙŠÙØ­ØªØ³Ø¨ Ø¨Ø¬Ø²Ø¡ Ù…Ù† ÙˆØ²Ù†Ù‡ Ø­ØªÙ‰ ØªØ³Ø¹ Ù…Ø±Ø§Ø¬Ø¹Ø§Øª â€” Ø¨Ù‚ÙŠØª {count}.',
      'dashboardFreshnessTerm': 'Ù…ÙƒØ§ÙØ£Ø© Ø§Ù„Ù†Ø´Ø§Ø· Ø§Ù„Ø­Ø¯ÙŠØ«',
      'dashboardHelpfulnessTerm': 'Ù…ÙƒØ§ÙØ£Ø© Ø§Ù„Ù…Ø±Ø§Ø¬Ø¹Ø§Øª Ø§Ù„Ù…ÙÙŠØ¯Ø©',
      'dashboardOfWord': 'Ù…Ù†',
      'dashboardOfCap': '{value} Ù…Ù† {cap}',
      'dashboardGainRatingWeight':
          'Ø£ÙƒØ¨Ø± Ù…ÙƒØ³Ø¨ Ù…ØªØ¨Ù‚Ù Ù„Ùƒ Ù‡Ùˆ Ø§Ù„Ù…Ø±Ø§Ø¬Ø¹Ø§Øª. Ø¹Ù†Ø¯ ØªØ³Ø¹ Ù…Ø±Ø§Ø¬Ø¹Ø§Øª ÙŠØ­Ù…Ù„ Ø§Ù„ØªÙ‚ÙŠÙŠÙ… ÙˆØ²Ù†Ù‡ Ø§Ù„ÙƒØ§Ù…Ù„ ÙÙŠ Ø§Ù„ØªØ±ØªÙŠØ¨ØŒ ÙˆØªØ­ØªØ§Ø¬ {count} Ø£Ø®Ø±Ù‰.',
      'dashboardGainHelpfulness':
          'Ø£ÙƒØ¨Ø± Ù…ÙƒØ³Ø¨ Ù…ØªØ¨Ù‚Ù Ù„Ùƒ Ù‡Ùˆ Ù…Ø±Ø§Ø¬Ø¹Ø§Øª ÙŠØµÙÙ‡Ø§ Ø§Ù„Ù…ØªØ³ÙˆÙ‚ÙˆÙ† Ø¨Ø£Ù†Ù‡Ø§ Ù…ÙÙŠØ¯Ø©. Ø§Ù„Ø¹Ø¯Ø¯ ÙˆØ­Ø¯Ù‡ Ù„Ù† ÙŠÙÙŠØ¯ â€” ÙˆØ²Ù† Ø§Ù„ØªÙ‚ÙŠÙŠÙ… Ø¨Ù„Øº Ø­Ø¯Ù‡ Ø§Ù„Ø£Ù‚ØµÙ‰ Ø¹Ù†Ø¯ {count} Ù…Ø±Ø§Ø¬Ø¹Ø©.',
      'dashboardGainFreshness':
          'Ø£ÙƒØ¨Ø± Ù…ÙƒØ³Ø¨ Ù…ØªØ¨Ù‚Ù Ù„Ùƒ Ù‡Ùˆ Ù…Ø±Ø§Ø¬Ø¹Ø© Ù…ÙƒØªÙˆØ¨Ø© Ø­Ø¯ÙŠØ«Ø§Ù‹. Ø§Ù„Ø¹Ø¯Ø¯ ÙˆØ­Ø¯Ù‡ Ù„Ù† ÙŠÙÙŠØ¯ â€” ÙˆØ²Ù† Ø§Ù„ØªÙ‚ÙŠÙŠÙ… Ø¨Ù„Øº Ø­Ø¯Ù‡ Ø§Ù„Ø£Ù‚ØµÙ‰ Ø¹Ù†Ø¯ {count} Ù…Ø±Ø§Ø¬Ø¹Ø©.',
      'dashboardGainNone':
          'ÙƒÙ„ Ù…ÙƒØ§ÙØ¢Øª Ø§Ù„Ù…Ø¹Ø§Ø¯Ù„Ø© Ø¨Ù„ØºØª Ø³Ù‚ÙÙ‡Ø§. Ù…Ù† Ù‡Ù†Ø§ Ù„Ø§ ÙŠØªØ­Ø±Ùƒ Ø§Ù„ØªÙ‚ÙŠÙŠÙ… Ø¥Ù„Ø§ Ø¨Ù…ØªÙˆØ³Ø· ØªÙ‚ÙŠÙŠÙ… Ø£Ø¹Ù„Ù‰.',
      'dashboardNoReviewsBody':
          'Ù„Ù… ÙŠÙÙ‚ÙŽØ³ Ø´ÙŠØ¡ Ø¨Ø¹Ø¯. ÙŠØ¨Ø¯Ø£ Ø§Ù„ØªØ±ØªÙŠØ¨ Ø¨Ø§Ù„Ù…Ø±Ø§Ø¬Ø¹Ø§ØªØŒ ÙˆØ¹Ù†Ø¯ ØªØ³Ø¹ Ù…Ø±Ø§Ø¬Ø¹Ø§Øª ÙŠØ­Ù…Ù„ Ø§Ù„ØªÙ‚ÙŠÙŠÙ… ÙˆØ²Ù†Ù‡ Ø§Ù„ÙƒØ§Ù…Ù„ â€” ØªÙ„Ùƒ Ù‡ÙŠ Ø§Ù„Ù…Ø³Ø§ÙØ© ÙƒÙ„Ù‡Ø§ Ø¥Ù„Ù‰ Ø§Ù„Ù…Ù†Ø§ÙØ³Ø©.',
      'dashboardRunTheStore': 'Ø¥Ø¯Ø§Ø±Ø© Ø§Ù„Ù…ØªØ¬Ø±',
      'dashboardAddProduct': 'Ø¥Ø¶Ø§ÙØ© Ù…Ù†ØªØ¬',
      'dashboardNewPost': 'Ù…Ù†Ø´ÙˆØ± Ø¬Ø¯ÙŠØ¯',
      'dashboardAnalytics': 'Ø§Ù„ØªØ­Ù„ÙŠÙ„Ø§Øª',
      'dashboardEditProfile': 'ØªØ¹Ø¯ÙŠÙ„ Ø§Ù„Ù…Ù„Ù',
      'dashboardTables': 'Ø§Ù„Ø·Ø§ÙˆÙ„Ø§Øª',
      'dashboardOpenOrders': '{count} Ù‚ÙŠØ¯ Ø§Ù„ØªÙ†ÙÙŠØ°',
      'dashboardUnavailableTitle': 'ØªØ¹Ø°Ø± ØªØ­Ù…ÙŠÙ„ Ù…ØªØ¬Ø±Ùƒ',
      'dashboardUnavailableBody':
          'Ø£Ø¹Ø¯ Ø§Ù„Ù…Ø­Ø§ÙˆÙ„Ø© ÙˆØ³Ù†Ø¬Ù„Ø¨Ù‡ Ù…Ø±Ø© Ø£Ø®Ø±Ù‰. Ù„Ù… ÙŠØªØºÙŠØ± Ø£ÙŠ Ø´ÙŠØ¡.',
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

  // â”€â”€ Feed, spec screen 2a â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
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
      return '+$count Ø£Ø®Ø±Ù‰';
    }
    return '+$count more';
  }

  String qtyShort(int count) {
    if (deviceLanguage == 'ar') {
      return 'Ø§Ù„ÙƒÙ…ÙŠØ© $count';
    }
    return 'Qty $count';
  }

  String orderLabelWithNumber(String number) {
    if (deviceLanguage == 'ar') {
      return 'Ø·Ù„Ø¨ #$number';
    }
    return 'Order #$number';
  }

  String welcomeToTableLabel(String tableNumber) {
    return _translate('welcomeToTable')
        .replaceAll('{tableNumber}', tableNumber);
  }

  String tableWithNumber(String tableNumber) {
    if (deviceLanguage == 'ar') {
      return 'Ø·Ø§ÙˆÙ„Ø© $tableNumber';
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
      return '$value Ø¯Ù‚ÙŠÙ‚Ø©';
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

  // â”€â”€ Screen 1a â€” Ranked â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // Screen 2i â€” onboarding, role selection.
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

  // â”€â”€ Screen 1e â€” Near me, map-first â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // â”€â”€ Screen 2b â€” Store profile â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // Screen 1c â€” Search (products and stores, never mixed).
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
  /// The rank numeral is *not* part of this string. It is a plate â€” Western
  /// digits at weight 900 in both languages â€” and embedding "#1" inside an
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

  // â”€â”€ Screen 1d â€” Product detail â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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
  // â”€â”€ Screen 2g â€” You â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  // â”€â”€ Screen 2h â€” Business dashboard â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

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

  /// [rank] arrives already formatted in Western digits â€” the spec keeps every
  /// rank numeral Latin in both languages, so this must not re-format it.
  String dashboardClimbTitle(String rank) =>
      _translate('dashboardClimbTitle').replaceAll('{rank}', rank);

  /// [count] follows the locale's digits (it reads as prose); [score] does not
  /// (it is the same numeral the SCORE tile shows).
  String dashboardRatingWeightNote(String count, String score) =>
      _translate('dashboardRatingWeightNote')
          .replaceAll('{count}', count)
          .replaceAll('{score}', score);

  /// The bonus and its ceiling, spelled out for assistive technology â€” the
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
  /// locale's digits â€” these are prose, not rank numerals.
  ///
  /// The twelve keys are spelled out rather than assembled from a prefix. A
  /// key built by interpolation is invisible to the grep that checks a string
  /// appears three times â€” en map, ar map, getter â€” and that grep is the only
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

  // â”€â”€ Screen 2f, Orders â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Already in both maps â€” the getter was the missing third edit, which is
  /// the bug AGENT_BRIEF Â§6 exists to stop. `orders.status` defaults to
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
  /// the clause instead of saying "0 items" â€” see `orders_data.dart`. The two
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

  /// "6 reviews" / "One review" â€” the subject of [youReviewsImpact].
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
