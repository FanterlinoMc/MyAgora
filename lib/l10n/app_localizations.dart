import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class AppLocalizations {
  static const delegate = _AppLocalizationsDelegate();
  String deviceLanguage = ui.PlatformDispatcher.instance.locale.languageCode;

  AppLocalizations(this.deviceLanguage);

  String get loginRequired => _translate('loginRequired');
  String get loginMessage => _translate('loginMessage');
  String get cancel => _translate('cancel');
  String get loginSignUp => _translate('loginSignUp');
  String get addPost => _translate('addPost');
  String get preview => _translate('preview');
  String get signUpWithGoogle => _translate('signUpWithGoogle');
  String get pleaseEnterDescription => _translate('pleaseEnterDescription');
  String get pleaseSelectMedia => _translate('pleaseSelectMedia');
  String get postCreatedSuccessfully => _translate('postCreatedSuccessfully');
  String get errorCreatingPost => _translate('errorCreatingPost');
  String get discoverStores => _translate('discoverStores');
  String get storesAvailableCount => _translate('storesAvailableCount');
  String get loadingStores => _translate('loadingStores');
  String get errorLoadingStores => _translate('errorLoadingStores');
  String get open => _translate('open');
  String get closed => _translate('closed');

  static final _localizedValues = {
    'en': {
      'welcomeTitle': 'Welcome to CloudeStorez — Where Your Store Shines!',
      'welcomeSubtitle1': 'From Egypt to Egypt: We\'re Your Growth Partner!',
      'welcomeSubtitle2': 'A unified platform that\'s fast and easy to use',
      'customer': 'Customer',
      'customerDesc': 'Shop, explore offers, and checkout faster.',
      'storeOwner': 'Store Owner',
      'storeOwnerDesc':
          'List products, manage orders, and reach more customers.',
      'choose': 'Choose',
      'welcomeSignUp': 'Welcome to Cloude Storez',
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
      'error': 'Error',
      'errorLoading': 'Error loading data',
      'errorLoadingNotifications': 'Error loading notifications',
      'myCart': 'My Cart',
      'storeName': 'Store Name',
      'currency': 'Currency',
      'noImage': 'No Image',
      'appTitle': 'CloudeStorez',
      'searchHint': 'Search for products, brands, categories...',
      // near_me page specific
      'searchStoresHint': 'Search stores, categories, locations',
      'discoverStores': 'Discover Stores',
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
      'welcomeToClowdStores': 'Welcome to ClowdStores',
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
      //'remove': 'Remove',
    },
    'ar': {
      'welcomeTitle': 'أهلاً بكم في CloudeStorez — حيث يتألق متجركم!',
      'welcomeSubtitle1': 'من مصر إلى مصر: نحن شريككم في النمو!',
      'welcomeSubtitle2': 'منصة موحدة سريعة وسهلة الاستخدام',
      'customer': 'عميل',
      'customerDesc': 'تسوق، اكتشف العروض، وادفع بسهولة.',
      'storeOwner': 'صاحب متجر',
      'storeOwnerDesc':
          'أضف المنتجات، أدِر الطلبات، ووصل إلى المزيد من العملاء.',
      'choose': 'اختيار',
      'welcomeSignUp': 'مرحبًا بك في Cloude Storez',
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
      'appTitle': 'Clowdstores',
      'searchHint': 'ابحث عن المتاجر القريبة...',
      // near_me page specific
      'searchStoresHint': 'ابحث عن المتاجر والفئات والمواقع',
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
      'backToFeed': 'العودة إلى الموجز',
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
      'from': 'من: {storeName}',
      'shoppingFeed': 'تغذية التسوق',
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
          '{count} إشعار غير مقروء{count == 1 ? "" : "s"}',
      'date': 'التاريخ: {date}',
      'totalOrders': 'إجمالي الطلبات: {count}',
      'totalMessages': 'إجمالي الرسائل: {count}',
      'newOrders': 'طلبات جديدة',
      'newMessages': 'رسائل جديدة',
      'orderStatusUpdates': 'تحديثات حالة الطلب',
      'dailySummaries': 'الملخصات اليومية',
      'readNotifications': 'الإشعارات المقروءة',
      'addressNotFound': 'العنوان غير موجود',
      'noName': 'لا يوجد اسم',
      'noPrice': 'لا يوجد سعر',
      'noDescription': 'لا يوجد وصف',
      'noInfo': 'لا يوجد معلومات',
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
      'welcomeToClowdStores': 'مرحباً بكم في ClowdStores',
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
      'feed': 'التغذية',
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
    }
  };

  String _translate(String key) {
    final langMap = _localizedValues[deviceLanguage] ?? _localizedValues['en'];
    return langMap?[key] ?? '';
  }

  String get welcomeTitle => _translate('welcomeTitle');
  String get welcomeSubtitle1 => _translate('welcomeSubtitle1');
  String get welcomeSubtitle2 => _translate('welcomeSubtitle2');
  String get customer => _translate('customer');
  String get customerDesc => _translate('customerDesc');
  String get storeOwner => _translate('storeOwner');
  String get storeOwnerDesc => _translate('storeOwnerDesc');
  String get choose => _translate('choose');
  String get welcomeSignUp => _translate('welcomeSignUp');
  String get loginAsCustomer => _translate('loginAsCustomer');
  String get loginAsStore => _translate('loginAsStore');
  String get customerButton => _translate('customerButton');
  String get storeOwnerButton => _translate('storeOwnerButton');
  String get shopSmart => _translate('shopSmart');
  String get addProduct => _translate('addProduct');
  String get editProduct => _translate('editProduct');
  String get productName => _translate('productName');
  String get productDescription => _translate('productDescription');
  String get enterDescription => _translate('enterDescription');
  String get settings => _translate('settings');
  String get theme => _translate('theme');
  String get system => _translate('system');
  String get light => _translate('light');
  String get dark => _translate('dark');
  String get language => _translate('language');
  String get resetLanguageToDevice => _translate('resetLanguageToDevice');
  String get reset => _translate('reset');
  // near_me getters
  String get searchStoresHint => _translate('searchStoresHint');
  String get list => _translate('list');
  String get map => _translate('map');
  String get storesLabel => _translate('storesLabel');
  String get noStoresShort => _translate('noStoresShort');
  String get noStoresMatchYourSearch => _translate('noStoresMatchYourSearch');
  String get locateMe => _translate('locateMe');
  String get storeProfile => _translate('storeProfile');
  // enhanced_feed getters
  String get commentsComingSoon => _translate('commentsComingSoon');
  String get shareComingSoon => _translate('shareComingSoon');
  String get liked => _translate('liked');
  String get moreOptionsComingSoon => _translate('moreOptionsComingSoon');
  String get youAreOffline => _translate('youAreOffline');
  String get offlineConnectMessage => _translate('offlineConnectMessage');
  String get retryConnection => _translate('retryConnection');
  String get backToFeed => _translate('backToFeed');
  String get loadingOptimizedVideo => _translate('loadingOptimizedVideo');
  String get videoFailedToPlay => _translate('videoFailedToPlay');
  String get originalAudio => _translate('originalAudio');
  String get follow => _translate('follow');
  String get signOut => _translate('signOut');
  String get price => _translate('price');
  String get enterPrice => _translate('enterPrice');
  String get quantity => _translate('quantity');
  String get enterQuantity => _translate('enterQuantity');
  String get createOffer => _translate('createOffer');
  String get offerDetails => _translate('offerDetails');
  String get describeOfferHint => _translate('describeOfferHint');
  String get productSavedSuccessfully => _translate('productSavedSuccessfully');
  String get visitStore => _translate('visitStore');
  String get addToCart => _translate('addToCart');
  String get checkout => _translate('checkout');
  String get savingProduct => _translate('savingProduct');
  String get fillFields => _translate('fillFields');
  String get businessPhone => _translate('businessPhone');
  String get businessName => _translate('businessName');
  String get enterPhone => _translate('enterPhone');
  String get businessAddress => _translate('businessAddress');
  String get enterAddress => _translate('enterAddress');
  String get city => _translate('city');
  String get enterCity => _translate('enterCity');
  String get workingHours => _translate('workingHours');
  String get enterHours => _translate('enterHours');
  String get webAddress => _translate('webAddress');
  String get enterWeb => _translate('enterWeb');
  String get more => _translate('more');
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
  String get orders => _translate('orders');
  String get myOrder => _translate('myOrder');
  String get cart => _translate('cart');
  String get favorite => _translate('favorite');
  String get chats => _translate('chats');
  String get chatList => _translate('chatList');
  String get typeMessage => _translate('typeMessage');
  String get noMessages => _translate('noMessages');
  String get recentActivity => _translate('recentActivity');
  String get about => _translate('about');
  String get review => _translate('review');
  String get location => _translate('location');
  String get trackOrder => _translate('trackOrder');
  String get details => _translate('details');
  String get noStores => _translate('noStores');
  String get refresh => _translate('refresh');
  String get dismiss => _translate('dismiss');
  String get error => _translate('error');
  String get errorLoading => _translate('errorLoading');
  String get errorLoadingNotifications =>
      _translate('errorLoadingNotifications');
  String get myCart => _translate('myCart');
  String get storeName => _translate('storeName');
  String get currency => _translate('currency');
  String get noImage => _translate('noImage');
  String get appTitle => _translate('appTitle');
  String get searchHint => _translate('searchHint');
  String get nearbyStores => _translate('nearbyStores');
  String get storeDetails => _translate('storeDetails');
  String get noStoresFound => _translate('noStoresFound');
  String get errorOccurred => _translate('errorOccurred');
  String get tryAgain => _translate('tryAgain');
  String get loading => _translate('loading');
  String get distance => _translate('distance');
  String get activeLife => _translate('activeLife');
  String get artEntertainment => _translate('artEntertainment');
  String get beautySpas => _translate('beautySpas');
  String get searcProducthHint => _translate('searcProducthHint');
  String get noProductFound => _translate('noProductFound');
  String get favouredProducts => _translate('favouredProducts');
  String get favouredStores => _translate('favouredStores');
  // Notifications
  String get notifications => _translate('notifications');
  String get markAllAsRead => _translate('markAllAsRead');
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
  String get dailySummaries => _translate('dailySummaries');
  String get dailySummary => _translate('dailySummary');
  String get readNotifications => _translate('readNotifications');
  String get dailySummarySubtitle => _translate('dailySummarySubtitle');
  String get sound => _translate('sound');
  String get soundSubtitle => _translate('soundSubtitle');
  String get vibration => _translate('vibration');
  String get vibrationSubtitle => _translate('vibrationSubtitle');
  String get newOrderReceived => _translate('newOrderReceived');
  String get newMessageFrom => _translate('newMessageFrom');
  String get orderStatusUpdated => _translate('orderStatusUpdated');
  String get dailySummaryTitle => _translate('dailySummaryTitle');
  String get orderNumber => _translate('orderNumber');
  String get noOrdersYet => _translate('noOrdersYet');
  String get processing => _translate('processing');
  String get shipped => _translate('shipped');
  String get delivered => _translate('delivered');
  String get cancelled => _translate('cancelled');
  String get from => _translate('from');
  String get shoppingFeed => _translate('shoppingFeed');
  String get productDiscovery => _translate('productDiscovery');
  String get selectDeliveryLocation => _translate('selectDeliveryLocation');
  String get selectedLocation => _translate('selectedLocation');
  String get storeLocation => _translate('storeLocation');
  String get editProducts => _translate('editProducts');
  String get myOrders => _translate('myOrders');
  String get commentFeatureComingSoon => _translate('commentFeatureComingSoon');
  String get shareFeatureComingSoon => _translate('shareFeatureComingSoon');
  String get comingSoon => _translate('comingSoon');
  String get comingSoonMessage => _translate('comingSoonMessage');
  String get editPost => _translate('editPost');
  String get savePost => _translate('savePost');
  String get deletePost => _translate('deletePost');
  String get done => _translate('done');
  String get profileError => _translate('profileError');
  String get selectProductCategory => _translate('selectProductCategory');
  String get noDataAvailable => _translate('noDataAvailable');
  String get privacyPolicy => _translate('privacyPolicy');
  String get signInCancelled => _translate('signInCancelled');
  String get signInFailed => _translate('signInFailed');
  String get welcomeUser => _translate('welcomeUser');
  String get signInError => _translate('signInError');
  String get noProductsAvailable => _translate('noProductsAvailable');
  String get imageUploadFailed => _translate('imageUploadFailed');
  String get updateStore => _translate('updateStore');
  String get nameRequired => _translate('nameRequired');
  String get incompleteProductData => _translate('incompleteProductData');
  String get missingFieldsLabel => _translate('missingFieldsLabel');
  String get saveProduct => _translate('saveProduct');
  String get failedToUpdateProduct => _translate('failedToUpdateProduct');
  String get priceRequired => _translate('priceRequired');
  String get priceValidNumber => _translate('priceValidNumber');
  String get quantityValidInteger => _translate('quantityValidInteger');
  String get noProductDataFound => _translate('noProductDataFound');
  String get fillMissingInfo => _translate('fillMissingInfo');
  String get storeUpdatedSuccessfully => _translate('storeUpdatedSuccessfully');
  String get noChangesToUpdate => _translate('noChangesToUpdate');
  String get editBusinessDetails => _translate('editBusinessDetails');
  String get savingBusinessDetails => _translate('savingBusinessDetails');
  String get businessSavedSuccessfully =>
      _translate('businessSavedSuccessfully');
  String get signedOutSuccessfully => _translate('signedOutSuccessfully');
  String get errorSigningOut => _translate('errorSigningOut');
  String get noPostsFound => _translate('noPostsFound');
  String get unableToLoadProducts => _translate('unableToLoadProducts');
  String get notificationTest => _translate('notificationTest');
  String get manageYourBusiness => _translate('manageYourBusiness');
  String get discoverAndShop => _translate('discoverAndShop');
  String get orderFrom => _translate('orderFrom');
  String get orderStatusBody => _translate('orderStatusBody');
  String get dailySummaryBody => _translate('dailySummaryBody');
  String get navigateToOrder => _translate('navigateToOrder');
  String get navigateToChat => _translate('navigateToChat');
  String get allNotificationsMarkedAsRead =>
      _translate('allNotificationsMarkedAsRead');
  // Additional notification getters
  String get orderNotifications => _translate('orderNotifications');
  String get communication => _translate('communication');
  String get summaryNotifications => _translate('summaryNotifications');
  String get resetToDefaults => _translate('resetToDefaults');
  String get noNotificationsYet => _translate('noNotificationsYet');
  String get markAsRead => _translate('markAsRead');
  String get delete => _translate('delete');
  String get mark_read => _translate('mark_read');
  String get justNow => _translate('justNow');
  String get minutesAgo => _translate('minutesAgo');
  String get hoursAgo => _translate('hoursAgo');
  String get daysAgo => _translate('daysAgo');
  String get retry => _translate('retry');
  // Additional common UI strings
  String get testNotification => _translate('testNotification');
  String get pleaseLogInToTestNotifications =>
      _translate('pleaseLogInToTestNotifications');
  String get testNotificationSent => _translate('testNotificationSent');
  String get errorSendingTestNotification =>
      _translate('errorSendingTestNotification');
  String get testFCMNotification => _translate('testFCMNotification');
  String get somethingWentWrong => _translate('somethingWentWrong');
  String get noData => _translate('noData');
  String get updateAddress => _translate('updateAddress');
  String get noProductsFound => _translate('noProductsFound');
  String get deleteProduct => _translate('deleteProduct');
  String get areYouSureYouWantToDeleteThisProduct =>
      _translate('areYouSureYouWantToDeleteThisProduct');
  String get back => _translate('back');
  String get productAlreadyInCart => _translate('productAlreadyInCart');

  String get userNotAuthenticated => _translate('userNotAuthenticated');
  String get itemRemovedFromCart => _translate('itemRemovedFromCart');
  String get failedToRemoveItem => _translate('failedToRemoveItem');
  String get cartEmpty => _translate('cartEmpty');
  String get remove => _translate('remove');
  String get totalItems => _translate('totalItems');
  String get totalPrice => _translate('totalPrice');
  String get errorView => _translate('errorView');
  String get errorLoadingProfile => _translate('errorLoadingProfile');
  String get noAboutInfoAvailable => _translate('noAboutInfoAvailable');
  String get noStoreDataAvailable => _translate('noStoreDataAvailable');
  String get orderSummary => _translate('orderSummary');
  String get errorLoadingProductPrice => _translate('errorLoadingProductPrice');
  String get proceedToConfirm => _translate('proceedToConfirm');
  String get orderPlacedSuccessfully => _translate('orderPlacedSuccessfully');
  String get orderNumberPlacedSuccessfully =>
      _translate('orderNumberPlacedSuccessfully');
  String get noStoresAvailable => _translate('noStoresAvailable');
  String get filterNotifications => _translate('filterNotifications');
  String get markAllRead => _translate('markAllRead');
  String get noNotifications => _translate('noNotifications');
  String get noNotificationsMessage => _translate('noNotificationsMessage');
  String get unreadNotificationCount => _translate('unreadNotificationCount');
  String get date => _translate('date');
  String get totalOrders => _translate('totalOrders');
  String get totalMessages => _translate('totalMessages');
  String get addressNotFound => _translate('addressNotFound');
  String get noName => _translate('noName');
  String get noPrice => _translate('noPrice');
  String get noDescription => _translate('noDescription');
  String get noInfo => _translate('noInfo');
  String get egp => _translate('egp');
  String get missingRequiredChatData => _translate('missingRequiredChatData');
  String get user => _translate('user');
  String get localNotificationSystemTest =>
      _translate('localNotificationSystemTest');
  String get loggedInAs => _translate('loggedInAs');
  String get testNewOrderNotification => _translate('testNewOrderNotification');
  String get testNewMessageNotification =>
      _translate('testNewMessageNotification');
  String get testOrderStatusUpdate => _translate('testOrderStatusUpdate');
  String get testDailySummaryNotification =>
      _translate('testDailySummaryNotification');
  String get newOrder => _translate('newOrder');
  String get orderStatus => _translate('orderStatus');
  String get newMessage => _translate('newMessage');
  String get newOrderNotificationSent => _translate('newOrderNotificationSent');
  String get welcomeToClowdStores => _translate('welcomeToClowdStores');
  String get shopWorldsBestBrands => _translate('shopWorldsBestBrands');
  String get searchForProductsBrandsCategories =>
      _translate('searchForProductsBrandsCategories');
  String get featured => _translate('featured');
  String get featuredProduct => _translate('featuredProduct');
  String get amazingDealOnTopBrands => _translate('amazingDealOnTopBrands');
  String get pleaseCompleteFollowingSteps =>
      _translate('pleaseCompleteFollowingSteps');
  String get productPrice => _translate('productPrice');
  String get deliveryFee => _translate('deliveryFee');
  String get totalAmount => _translate('totalAmount');
  String get viewAllComments => _translate('viewAllComments');
  String get timeAgo => _translate('timeAgo');
  String get view => _translate('view');
  String get close => _translate('close');

  String get enterYourName => _translate('enterYourName');
  String get nameIsRequired => _translate('nameIsRequired');
  String get name => _translate('name');
  String get pleaseEnterYourName => _translate('pleaseEnterYourName');
  String get enterYourPhoneNumber => _translate('enterYourPhoneNumber');
  String get phoneNumber => _translate('phoneNumber');
  String get enterYourDeliveryAddress => _translate('enterYourDeliveryAddress');
  String get enterYourCompleteAddress => _translate('enterYourCompleteAddress');
  String get defaultCity => _translate('defaultCity');
  String get clearAddress => _translate('clearAddress');
  String get useCurrentLocation => _translate('useCurrentLocation');
  String get pleaseEnterYourAddress => _translate('pleaseEnterYourAddress');
  String get checkOut => _translate('checkOut');
  String get products => _translate('products');
  String get dashboard => _translate('dashboard');
  String get share => _translate('share');
  String get confirm => _translate('confirm');
  String get confirmOrder => _translate('confirmOrder');
  String get feed => _translate('feed');
  String get enterbusinessdetails => _translate('enterbusinessdetails');
  // String get productDiscovery => _translate('productDiscovery');
  // String get unableToLoadProducts => _translate('unableToLoadProducts');
  // String get searcProducthHint => _translate('searcProducthHint');
  // String get filters => _translate('filters');
  // String get noProductStreamAvailable => _translate('noProductStreamAvailable');
  // String get noProductFound => _translate('noProductFound');
  // String get tryAdjustingYourSearch => _translate('tryAdjustingYourSearch');
  // String get refresh => _translate('refresh');
  // String get signOut => _translate('signOut');
  // String get recentActivity => _translate('recentActivity');
  // String get noMessages => _translate('noMessages');
  // String get loading => _translate('loading');
  // String get back => _translate('back');
  // String get error => _translate('error');
  // String get productAlreadyInCart => _translate('productAlreadyInCart');
  // String get defaultCity => _translate('defaultCity');
  // String get somethingWentWrong => _translate('somethingWentWrong');
  // String get comingSoon => _translate('comingSoon');
  String get weAreWorkingHard => _translate('weAreWorkingHard');
  String get stayTuned => _translate('stayTuned');
  // String get editPost => _translate('editPost');
  // String get savePost => _translate('savePost');
  // String get deletePost => _translate('deletePost');
  // String get done => _translate('done');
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
  // String get businessPhone => _translate('businessPhone');
  // String get enterPhone => _translate('enterPhone');
  // String get businessAddress => _translate('businessAddress');
  // String get enterAddress => _translate('enterAddress');
  // String get enterCity => _translate('enterCity');
  // String get workingHours => _translate('workingHours');
  // String get enterHours => _translate('enterHours');
  String unreadNotificationsCount(int count) {
    if (count == 1) {
      return _translate('unreadNotification');
    } else {
      return _translate('unreadNotifications')
          .replaceAll('{count}', count.toString());
    }
  }

  String get addSomeProductsToGetStarted =>
      _translate('addSomeProductsToGetStarted');
  String get order => _translate('order');
  String get deliveryTo => _translate('deliveryTo');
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
  String get pleaseEnterYourPhoneNumber =>
      _translate('pleaseEnterYourPhoneNumber');
  String get pleaseEnterYourDeliveryAddress =>
      _translate('pleaseEnterYourDeliveryAddress');
  String get deliveryAddress => _translate('deliveryAddress');
  String get viewOnMap => _translate('viewOnMap');
  String get confirmedAddress => _translate('confirmedAddress');
  String get estimatedDistance => _translate('estimatedDistance');
  String get active => _translate('active');
  String get noProductStreamAvailable => _translate('noProductStreamAvailable');
  String get tryAdjustingYourSearch => _translate('tryAdjustingYourSearch');
  String get addProducts => _translate('addProducts');
  String get editProfile => _translate('editProfile');
  String get post => _translate('post');
  String get signIn => _translate('signIn');
  String get manageYourBusinessAndProducts =>
      _translate('manageYourBusinessAndProducts');
  String get discoverAndShopAmazingProducts =>
      _translate('discoverAndShopAmazingProducts');
  String get authenticationRequired => _translate('authenticationRequired');
  String get settingUpCustomerAccount => _translate('settingUpCustomerAccount');
  String get settingUpStoreAccount => _translate('settingUpStoreAccount');
  String get welcomeCustomer => _translate('welcomeCustomer');
  String get welcomeStoreOwner => _translate('welcomeStoreOwner');
  String get errorPrefix => _translate('errorPrefix');
  String get ok => _translate('ok');
  String get item => _translate('item');
  String get items => _translate('items');
  String get noCheckoutDataFound => _translate('noCheckoutDataFound');
  String get pending => _translate('pending');
  String get unknownStore => _translate('unknownStore');
  String get deliveryInformation => _translate('deliveryInformation');
  String get instructions => _translate('instructions');
  String get tapAnyTestButton => _translate('tapAnyTestButton');
  String get checkDeviceForNotification =>
      _translate('checkDeviceForNotification');
  String get tapNotificationToTestNavigation =>
      _translate('tapNotificationToTestNavigation');
  String get notificationsSavedToFirestore =>
      _translate('notificationsSavedToFirestore');
  String get newMessageNotificationSent =>
      _translate('newMessageNotificationSent');
  String get orderStatusUpdateNotificationSent =>
      _translate('orderStatusUpdateNotificationSent');

  // Checkout-related getters
  String get youHaveAlreadyPlacedOrderForProduct =>
      _translate('youHaveAlreadyPlacedOrderForProduct');
  String get failedToPlaceOrder => _translate('failedToPlaceOrder');
  String get errorPlacingOrder => _translate('errorPlacingOrder');
  String get gettingCurrentLocation => _translate('gettingCurrentLocation');
  String get locationFound => _translate('locationFound');
  String get failedToGetLocation => _translate('failedToGetLocation');
  String get itemsOrder => _translate('itemsOrder');
  String get singleItemOrder => _translate('singleItemOrder');
  String get checkOutTitle => _translate('checkOutTitle');
  String get distanceLabel => _translate('distanceLabel');
  String get deliveryFeeLabel => _translate('deliveryFeeLabel');
  String get orderPlacedSuccessfullyWithNumber =>
      _translate('orderPlacedSuccessfullyWithNumber');
  String get totalAmountEGP => _translate('totalAmountEGP');
  String get productPriceLabel => _translate('productPriceLabel');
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
