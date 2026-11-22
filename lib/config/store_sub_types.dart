// Store sub-types: a store's kind within one of its categories (Pets → Food,
// Grooming, Vets, Accessories …). Stored as `stores.sub_type`, added by
// supabase/migrations/20261122_store_sub_type.sql.
//
// THE IDS ARE A STORED CONTRACT. Each id is '<category-slug>.<sub-slug>' and
// is written into `stores.sub_type`. The database checks only its shape (NULL
// or ^[a-z0-9_]+\.[a-z0-9_]+$, at most 64 characters; CHECK
// `stores_sub_type_format`). Renaming or removing an id later strands every
// store that saved it, so it needs a data migration. Add new ids freely; never
// reuse an old one for a different meaning. A labelling change only touches
// `en` / `ar`.
//
// Before the migration is applied the column does not exist: reads simply
// carry no `sub_type`, and writes must go through the storefront repository's
// missing-column fallback (see docs/engineering/reports/backend.md,
// 2026-11-22).

import '../ui/pages/explore/category_theme.dart' show normalizeDiscoverCategory;

/// One sub-type of one category.
class StoreSubType {
  /// '<category-slug>.<sub-slug>', the value stored in `stores.sub_type`.
  final String id;

  /// English label.
  final String en;

  /// Egyptian colloquial Arabic label.
  final String ar;

  const StoreSubType({required this.id, required this.en, required this.ar});

  /// The part before the dot, e.g. 'pets'.
  String get categorySlug => id.substring(0, id.indexOf('.'));

  @override
  bool operator ==(Object other) => other is StoreSubType && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'StoreSubType($id)';
}

/// Mirrors the database CHECK `stores_sub_type_format`.
final RegExp storeSubTypeIdPattern = RegExp(r'^[a-z0-9_]+\.[a-z0-9_]+$');

/// True when [id] would pass the database CHECK (shape only, not the list).
bool isWellFormedSubTypeId(String? id) =>
    id != null && id.length <= 64 && storeSubTypeIdPattern.hasMatch(id);

/// Category slug per category, keyed by the name `normalizeDiscoverCategory`
/// returns (so 'Hoteles & Travel', 'Hotel & Travel' and 'Hotels & Travel' all
/// land on 'travel', and 'Beauty & Spas' on 'beauty').
const Map<String, String> _categorySlugs = <String, String>{
  'shopping': 'shopping',
  'Fashion': 'fashion',
  'Tech Stores': 'tech',
  'Coffee Shops': 'coffee',
  'Local & Flavor': 'local_flavor',
  'Cinema': 'cinema',
  'Art & Entertainment': 'arts',
  'Event Planning & Services': 'events',
  'Beauty & Spa': 'beauty',
  'Health & Medical': 'health',
  'Active Life': 'active',
  'Home Services': 'home',
  'Hotels & Travel': 'travel',
  'Pets': 'pets',
};

/// Every sub-type, grouped by category slug, in display order.
const Map<String, List<StoreSubType>> _subTypesBySlug =
    <String, List<StoreSubType>>{
  'shopping': <StoreSubType>[
    StoreSubType(id: 'shopping.gifts', en: 'Gifts', ar: 'هدايا'),
    StoreSubType(id: 'shopping.handmade', en: 'Handmade', ar: 'هاند ميد'),
    StoreSubType(
        id: 'shopping.home_decor', en: 'Home & decor', ar: 'ديكور وبيت'),
    StoreSubType(
        id: 'shopping.books_stationery',
        en: 'Books & stationery',
        ar: 'كتب وأدوات مكتبية'),
    StoreSubType(id: 'shopping.kids_toys', en: 'Kids & toys', ar: 'أطفال ولعب'),
  ],
  'fashion': <StoreSubType>[
    StoreSubType(id: 'fashion.women', en: 'Women', ar: 'حريمي'),
    StoreSubType(id: 'fashion.men', en: 'Men', ar: 'رجالي'),
    StoreSubType(id: 'fashion.kids', en: 'Kids', ar: 'أطفال'),
    StoreSubType(
        id: 'fashion.shoes_bags', en: 'Shoes & bags', ar: 'جزم وشنط'),
    StoreSubType(
        id: 'fashion.accessories',
        en: 'Jewellery & accessories',
        ar: 'إكسسوارات ومجوهرات'),
  ],
  'tech': <StoreSubType>[
    StoreSubType(
        id: 'tech.phones', en: 'Phones & tablets', ar: 'موبايلات وتابلت'),
    StoreSubType(
        id: 'tech.computers', en: 'Computers & laptops', ar: 'كمبيوتر ولابتوب'),
    StoreSubType(id: 'tech.accessories', en: 'Accessories', ar: 'إكسسوارات'),
    StoreSubType(id: 'tech.gaming', en: 'Gaming', ar: 'جيمنج'),
    StoreSubType(id: 'tech.repairs', en: 'Repairs', ar: 'صيانة'),
  ],
  'coffee': <StoreSubType>[
    StoreSubType(id: 'coffee.cafes', en: 'Cafés', ar: 'كافيهات'),
    StoreSubType(
        id: 'coffee.roasters', en: 'Roasters & beans', ar: 'محامص وبن'),
    StoreSubType(
        id: 'coffee.desserts', en: 'Desserts & bakery', ar: 'حلويات ومخبوزات'),
    StoreSubType(
        id: 'coffee.juice', en: 'Juice & drinks', ar: 'عصاير ومشروبات'),
  ],
  'local_flavor': <StoreSubType>[
    StoreSubType(id: 'local_flavor.restaurants', en: 'Restaurants', ar: 'مطاعم'),
    StoreSubType(
        id: 'local_flavor.street_food', en: 'Street food', ar: 'أكل شارع'),
    StoreSubType(
        id: 'local_flavor.home_cooking', en: 'Home cooking', ar: 'أكل بيتي'),
    StoreSubType(id: 'local_flavor.bakery', en: 'Bakery', ar: 'مخبز'),
    StoreSubType(
        id: 'local_flavor.sweets', en: 'Oriental sweets', ar: 'حلويات شرقي'),
    StoreSubType(
        id: 'local_flavor.local_produce',
        en: 'Local produce',
        ar: 'منتجات محلية'),
  ],
  'cinema': <StoreSubType>[
    StoreSubType(id: 'cinema.cinemas', en: 'Cinemas', ar: 'سينمات'),
    StoreSubType(id: 'cinema.film_clubs', en: 'Film clubs', ar: 'نوادي سينما'),
    StoreSubType(
        id: 'cinema.outdoor',
        en: 'Outdoor screenings',
        ar: 'عروض في الهوا الطلق'),
  ],
  'arts': <StoreSubType>[
    StoreSubType(id: 'arts.galleries', en: 'Galleries', ar: 'جاليريهات'),
    StoreSubType(id: 'arts.live_music', en: 'Live music', ar: 'مزيكا لايف'),
    StoreSubType(id: 'arts.theatre', en: 'Theatre', ar: 'مسرح'),
    StoreSubType(
        id: 'arts.workshops', en: 'Workshops & classes', ar: 'ورش وكورسات'),
    StoreSubType(
        id: 'arts.games', en: 'Games & escape rooms', ar: 'ألعاب وإسكيب رومز'),
  ],
  'events': <StoreSubType>[
    StoreSubType(id: 'events.weddings', en: 'Weddings', ar: 'أفراح'),
    StoreSubType(id: 'events.venues', en: 'Venues', ar: 'قاعات وأماكن'),
    StoreSubType(id: 'events.catering', en: 'Catering', ar: 'كيترينج'),
    StoreSubType(id: 'events.photography', en: 'Photography', ar: 'تصوير'),
    StoreSubType(
        id: 'events.decor_flowers', en: 'Decor & flowers', ar: 'ديكور وورد'),
    StoreSubType(id: 'events.planners', en: 'Planners', ar: 'تنظيم حفلات'),
  ],
  'beauty': <StoreSubType>[
    StoreSubType(id: 'beauty.salons', en: 'Salons', ar: 'كوافير'),
    StoreSubType(id: 'beauty.barbers', en: 'Barbers', ar: 'حلاقين'),
    StoreSubType(id: 'beauty.spa', en: 'Spa & massage', ar: 'سبا ومساج'),
    StoreSubType(id: 'beauty.nails', en: 'Nails', ar: 'مانيكير وباديكير'),
    StoreSubType(
        id: 'beauty.skincare',
        en: 'Skincare & make-up',
        ar: 'عناية بالبشرة ومكياج'),
  ],
  'health': <StoreSubType>[
    StoreSubType(id: 'health.clinics', en: 'Clinics', ar: 'عيادات'),
    StoreSubType(id: 'health.dental', en: 'Dentists', ar: 'دكاترة أسنان'),
    StoreSubType(id: 'health.pharmacies', en: 'Pharmacies', ar: 'صيدليات'),
    StoreSubType(id: 'health.labs', en: 'Labs & scans', ar: 'معامل وأشعة'),
    StoreSubType(id: 'health.physio', en: 'Physiotherapy', ar: 'علاج طبيعي'),
    StoreSubType(id: 'health.optics', en: 'Optics', ar: 'نظارات'),
  ],
  'active': <StoreSubType>[
    StoreSubType(id: 'active.gyms', en: 'Gyms', ar: 'جيمات'),
    StoreSubType(
        id: 'active.yoga_pilates', en: 'Yoga & pilates', ar: 'يوجا وبيلاتس'),
    StoreSubType(
        id: 'active.courts_clubs', en: 'Courts & clubs', ar: 'ملاعب ونوادي'),
    StoreSubType(
        id: 'active.outdoor', en: 'Outdoor & trips', ar: 'رحلات ومغامرات'),
    StoreSubType(
        id: 'active.sports_gear', en: 'Sports gear', ar: 'أدوات رياضية'),
  ],
  'home': <StoreSubType>[
    StoreSubType(id: 'home.cleaning', en: 'Cleaning', ar: 'تنضيف'),
    StoreSubType(
        id: 'home.repairs', en: 'Repairs & maintenance', ar: 'صيانة وتصليحات'),
    StoreSubType(
        id: 'home.plumbing_electric',
        en: 'Plumbing & electrical',
        ar: 'سباكة وكهربا'),
    StoreSubType(
        id: 'home.ac_appliances', en: 'AC & appliances', ar: 'تكييفات وأجهزة'),
    StoreSubType(
        id: 'home.furniture', en: 'Furniture & carpentry', ar: 'موبيليا ونجارة'),
    StoreSubType(id: 'home.gardening', en: 'Gardening', ar: 'جناين وزرع'),
  ],
  'travel': <StoreSubType>[
    StoreSubType(id: 'travel.hotels', en: 'Hotels', ar: 'فنادق'),
    StoreSubType(
        id: 'travel.stays', en: 'Apartments & stays', ar: 'شقق وإقامة'),
    StoreSubType(id: 'travel.tours', en: 'Tours & trips', ar: 'رحلات'),
    StoreSubType(id: 'travel.agencies', en: 'Travel agencies', ar: 'شركات سياحة'),
    StoreSubType(
        id: 'travel.transport',
        en: 'Transport & car hire',
        ar: 'مواصلات وإيجار عربيات'),
  ],
  'pets': <StoreSubType>[
    StoreSubType(id: 'pets.food', en: 'Food', ar: 'أكل'),
    StoreSubType(id: 'pets.grooming', en: 'Grooming', ar: 'جرومينج'),
    StoreSubType(id: 'pets.vets', en: 'Vets', ar: 'بيطري'),
    StoreSubType(id: 'pets.accessories', en: 'Accessories', ar: 'إكسسوارات'),
    StoreSubType(
        id: 'pets.boarding', en: 'Boarding & training', ar: 'إقامة وتدريب'),
  ],
};

/// Every sub-type id → its sub-type, built once.
final Map<String, StoreSubType> _subTypesById = <String, StoreSubType>{
  for (final list in _subTypesBySlug.values)
    for (final t in list) t.id: t,
};

/// The slug for a stored category ('Pets' → 'pets', 'Hoteles & Travel' →
/// 'travel'), or null for 'All', a blank value and an unknown category.
/// Matched after `normalizeDiscoverCategory`, case-folded.
String? categorySlugFor(String? category) {
  final key = normalizeDiscoverCategory(category);
  final exact = _categorySlugs[key];
  if (exact != null) return exact;
  final lower = key.toLowerCase();
  for (final entry in _categorySlugs.entries) {
    if (entry.key.toLowerCase() == lower) return entry.value;
  }
  return null;
}

/// The sub-types of one category, in display order. [category] is a single
/// stored category name (any spelling the app accepts). 'All', blank and
/// unknown categories give an empty list.
List<StoreSubType> subTypesFor(String category) {
  final slug = categorySlugFor(category);
  if (slug == null) return const <StoreSubType>[];
  return _subTypesBySlug[slug] ?? const <StoreSubType>[];
}

/// The sub-types a store can pick, for its comma-separated `stores.category`
/// value (e.g. 'Fashion,shopping'): each category's list in the order the
/// categories are written, without duplicates.
List<StoreSubType> subTypesForStoreCategories(String? categories) {
  final seen = <String>{};
  final out = <StoreSubType>[];
  for (final part in (categories ?? '').split(',')) {
    final slug = categorySlugFor(part);
    if (slug == null || !seen.add(slug)) continue;
    out.addAll(_subTypesBySlug[slug] ?? const <StoreSubType>[]);
  }
  return List<StoreSubType>.unmodifiable(out);
}

/// The sub-type for a stored `stores.sub_type`, or null when [id] is null,
/// blank or not in the list (an id this build does not know is not shown).
StoreSubType? subTypeById(String? id) {
  final trimmed = id?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return _subTypesById[trimmed];
}

/// True when [id] is a known sub-type of one of [categories] (a
/// comma-separated `stores.category`). Use it to drop a saved sub-type that no
/// longer matches after the owner changes category.
bool subTypeBelongsTo(String? id, String? categories) {
  final t = subTypeById(id);
  if (t == null) return false;
  for (final part in (categories ?? '').split(',')) {
    if (categorySlugFor(part) == t.categorySlug) return true;
  }
  return false;
}

/// [t]'s label in [languageCode] ('ar' gives Arabic, anything else English).
/// Pass `AppLocalizations.deviceLanguage` (the app locale).
String subTypeLabel(StoreSubType t, String languageCode) =>
    languageCode.toLowerCase().startsWith('ar') ? t.ar : t.en;
