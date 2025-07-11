import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class AppLocalizations {
  static const delegate = _AppLocalizationsDelegate();
  String deviceLanguage = ui.PlatformDispatcher.instance.locale.languageCode;

  // final String? localeName;
  AppLocalizations(deviceLanguage);

  static final _localizedValues = {
    'en': {
      'welcomeTitle': ' Welcome to CloudeStorez — Where Your Store Shines!',
      'welcomeSubtitle1': 'From Egypt, to Egypt: We’re your growth partner! ',
      'welcomeSubtitle2': "Unified Platform That's Quick and Easy To Use",
      'welcomeSignUp': "Welcome to Cloude Storez",
      'loginAsCustomer': 'Logging in as Customer...',
      'loginAsStore': 'Logging in as Store Owner...',
      'customerButton': 'Customer',
      'storeOwnerButton': 'Store Owner',
      'shopSmart': 'Shop Smart, Shop Local',
      'addProduct': 'Add Product',
      'editProduct': 'Edit Product',
      'productName': 'Name',
      'productDescription': 'Description',
      'enterDescription': 'Enter product description',
      'price': 'Price',
      'enterPrice': 'Enter price',
      'quantity': 'Quantity',
      'enterQuantity': 'Enter quantity',
      'visitStore': 'Visit Store',
      'addToCart': 'Add to Cart',
      'checkout': 'Checkout',
      'savingProduct': 'Saving product...',
      'fillFields': 'Please fill all required fields correctly',
      'businessPhone': 'Business Phone',
      'enterPhone': 'Enter phone number',
      'businessAddress': 'Business Address',
      'enterAddress': 'Enter business address',
      'city': 'City',
      'enterCity': 'Enter city name',
      'workingHours': 'Working Hours',
      'enterHours': 'Ex: 9:00 AM - 5:00 PM',
      'webAddress': 'Web Address',
      'enterWeb': 'https://example.com (Optional)',
      'more': 'More',
      'categories': 'Categories',
      'fashion': 'Fashion',
      'techStores': 'Tech Stores',
      'pets': 'Pets',
      'cinema': 'Cinema',
      'hotAndNew': 'Hot & New',
      'healthMedical': 'Health & Medical',
      'homeRepair': 'Home Repair & Services',
      'hotelTravel': 'Hotel & Travel',
      'localFlavor': 'Local Flavor',
      'restaurant': 'Restaurant',
      'eventPlanning': 'Event Planning & Services',
      'orders': 'Orders',
      'myOrder': 'My Order',
      'cart': 'Cart',
      'favorite': 'Favorite',
      'chats': 'Chats',
      'chatList': 'Chat List',
      'typeMessage': 'Type a message...',
      'noMessages': 'No messages yet. Start the conversation!',
      'recentActivity': 'Recent Activity',
      'about': 'About',
      'review': 'Review',
      'location': 'Location',
      'trackOrder': 'Track Order',
      'details': 'Details',
      'noStores': 'No stores available in this category',
      'refresh': 'Refresh',
      'dismiss': 'Dismiss',
      'error': 'Error',
      'errorLoading': 'Error loading chats',
      'myCart': 'My Cart',
      'storeName': 'Store Name',
      'currency': 'EGP',
      'noImage': 'No Image',
      'appTitle': 'Clowdstores',
      'searchHint': 'Search nearby stores...',
      'searcProducthHint': 'Search for products...',
      'nearbyStores': 'Nearby Stores',
      'storeDetails': 'Store Details',
      'noStoresFound': 'No stores found nearby',
      'noProductFound': 'No products found nearby',
      'errorOccurred': 'An error occurred',
      'tryAgain': 'Try Again',
      'loading': 'Loading...',
      'distance': '{distance} km',
      "activeLife": "Active Life",
      "artEntertainment": "Art & Entertainment",
      "beautySpas": "Beauty & Spas",
      "favouredProducts": "favoured Products",
      "favouredStores": "favoured Stores",
    },
    'ar': {
      'welcomeTitle': 'أهلاً بكم في CloudeStorez — حيث يتألق متجركم!',
      'welcomeSubtitle1': 'من مصر إلى مصر: نحن شريككم في النمو!',
      'welcomeSubtitle2': 'منصة موحدة سريعة وسهلة الاستخدام',
      'welcomeSignUp': "مرحبًا بك في Cloude Storez",
      'loginAsCustomer': 'جاري تسجيل الدخول كعميل...',
      'loginAsStore': 'جاري تسجيل الدخول كصاحب متجر...',
      'customerButton': 'عميل',
      'storeOwnerButton': 'صاحب متجر',
      'shopSmart': 'تسوق بذكاء، تسوق محلياً',
      'addProduct': 'إضافة منتج',
      'editProduct': 'تعديل المنتج',
      'productName': 'الاسم',
      'productDescription': 'الوصف',
      'enterDescription': 'أدخل وصف المنتج',
      'price': 'السعر',
      'enterPrice': 'أدخل السعر',
      'quantity': 'الكمية',
      'enterQuantity': 'أدخل الكمية',
      'visitStore': 'زيارة المتجر',
      'addToCart': 'أضف إلى السلة',
      'checkout': 'الدفع',
      'savingProduct': 'جاري حفظ المنتج...',
      'fillFields': 'يرجى ملء جميع الحقول المطلوبة بشكل صحيح',
      'businessPhone': 'هاتف العمل',
      'enterPhone': 'أدخل رقم الهاتف',
      'businessAddress': 'عنوان العمل',
      'enterAddress': 'أدخل عنوان العمل',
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
      'myCart': 'سلة المشتريات',
      'storeName': 'اسم المتجر',
      'currency': 'ج.م',
      'noImage': 'لا توجد صورة',
      'appTitle': 'Clowdstores',
      'searchHint': 'ابحث عن المتاجر القريبة...',
      'searcProducthHint': 'ابحث عن المنتجات القريبة...',
      'nearbyStores': 'المتاجر القريبة',
      'storeDetails': 'تفاصيل المتجر',
      'noStoresFound': 'لم يتم العثور على متاجر قريبة',
      'noProductFound': 'لم يتم العثور على المنتجات قريبة',
      'errorOccurred': 'حدث خطأ',
      'tryAgain': 'حاول مرة أخرى',
      'loading': 'جارٍ التحميل...',
      'distance': '{distance} كم',
      "activeLife": "الحياة النشطة",
      "artEntertainment": "الفن والترفيه",
      "beautySpas": "الجمال والمنتجعات",
      "favouredProducts": "المنتجات المفضلة",
      "favouredStores": "المتجر المفضلة",
    }
  };

  String _translate(String key) => _localizedValues[deviceLanguage]?[key] ?? '';

  String get welcomeTitle => _translate('welcomeTitle');
  String get welcomeSubtitle1 => _translate('welcomeSubtitle1');
  String get welcomeSubtitle2 => _translate('welcomeSubtitle2');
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
  String get price => _translate('price');
  String get enterPrice => _translate('enterPrice');
  String get quantity => _translate('quantity');
  String get enterQuantity => _translate('enterQuantity');
  String get visitStore => _translate('visitStore');
  String get addToCart => _translate('addToCart');
  String get checkout => _translate('checkout');
  String get savingProduct => _translate('savingProduct');
  String get fillFields => _translate('fillFields');
  String get businessPhone => _translate('businessPhone');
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
