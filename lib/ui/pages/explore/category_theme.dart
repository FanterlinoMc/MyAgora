import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';

class CategoryTheme {
  final String id;
  final String key;
  final String title;
  final String headline;
  final String description;
  final String topMessage;
  final IconData icon;
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final TextStyle titleStyle;
  final Color iconColor;

  const CategoryTheme({
    required this.id,
    required this.key,
    required this.title,
    required this.headline,
    required this.description,
    required this.topMessage,
    required this.icon,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.titleStyle,
    required this.iconColor,
  });
}

const List<String> discoverCategoryOrder = <String>[
  'All',
  'shopping',
  'Fashion',
  'Tech Stores',
  'Coffee Shops',
  'Local & Flavor',
  'Cinema',
  'Art & Entertainment',
  'Event Planning & Services',
  'Beauty & Spa',
  'Health & Medical',
  'Active Life',
  'Home Services',
  'Hotels & Travel',
  'Pets',
];

final categoryThemeProvider =
    Provider.family<CategoryTheme, String?>((ref, category) {
  final selectedCategory = _normalizeCategoryKey(category);
  final themes = _categoryThemes;
  return themes[selectedCategory] ?? themes['All']!;
});

String normalizeDiscoverCategory(String? category) {
  return _normalizeCategoryKey(category);
}

/// A category's name in the reader's language.
///
/// [CategoryTheme.title] is an English constant — it has to be, because the
/// theme table is `const` and cannot reach a [AppLocalizations]. Printing it
/// straight to the screen is why a Near me chip reads "Coffee Shops" in an
/// otherwise Arabic interface. Use this instead anywhere a category is shown
/// to a reader; keep using `.key` (or the raw stored string) for anything that
/// selects, filters, or is written back.
///
/// The argument is the *stored* category, aliases and all: this runs it
/// through the same [_normalizeCategoryKey] the colour and icon lookup uses,
/// so 'Beauty & Spas' and 'Beauty & Spa' land on one label. A category with no
/// entry comes back verbatim rather than blank.
///
/// In English the result is byte-identical to [CategoryTheme.title] for every
/// category in `discoverCategoryOrder`, so switching a call site over changes
/// nothing for English readers.
String localizedCategoryTitle(AppLocalizations l10n, String? category) {
  return l10n.categoryLabel(_normalizeCategoryKey(category));
}

/// The category's flat tint (redesign `--cat-*`, BRIEF Part 1 and
/// `docs/design/redesign/shared/tokens.css`): a surface for chips, tiles and
/// the category page header. Text and icons on it are
/// `colorScheme.onSurface` (the prototype's `--on-cat`) in both themes.
///
/// 'All' and a category with no entry have no tint of their own and get
/// `colorScheme.surfaceContainer` (the prototype's `--surface-2`), so a caller
/// that has a [BuildContext] should prefer [categoryTintOf].
Color? categoryTintFor(String? category, Brightness brightness) {
  final key = _normalizeCategoryKey(category);
  final table =
      brightness == Brightness.dark ? _categoryTintsDark : _categoryTintsLight;
  final exact = table[key];
  if (exact != null) return exact;
  // 'Shopping' and 'shopping' are one category; the theme table only knows
  // the lowercase spelling, so case is folded here as a second try.
  final lower = key.toLowerCase();
  for (final entry in table.entries) {
    if (entry.key.toLowerCase() == lower) return entry.value;
  }
  return null;
}

/// [categoryTintFor] on the current theme, falling back to the theme's
/// `surfaceContainer` for 'All' and unknown categories.
Color categoryTintOf(BuildContext context, String? category) {
  final theme = Theme.of(context);
  return categoryTintFor(category, theme.brightness) ??
      theme.colorScheme.surfaceContainer;
}

extension CategoryTint on CategoryTheme {
  /// This category's tint for [brightness], or null for 'All'.
  Color? tintFor(Brightness brightness) => categoryTintFor(key, brightness);
}

// Keyed exactly like `_categoryThemes` (note the lowercase 'shopping').
const Map<String, Color> _categoryTintsLight = <String, Color>{
  'Active Life': Color(0xFFD2F1F4),
  'Art & Entertainment': Color(0xFFE3DEFF),
  'Beauty & Spa': Color(0xFFFFD9E1),
  'Cinema': Color(0xFFD9E8FF),
  'Coffee Shops': Color(0xFFFFE1B0),
  'Event Planning & Services': Color(0xFFF9D7F2),
  'Fashion': Color(0xFFFFDCC9),
  'Health & Medical': Color(0xFFD6F5E6),
  'Home Services': Color(0xFFDDEBD0),
  'Hotels & Travel': Color(0xFFFFE9B8),
  'Local & Flavor': Color(0xFFFFD9C2),
  'Pets': Color(0xFFE6F0C8),
  'shopping': Color(0xFFCFE9FF),
  'Tech Stores': Color(0xFFE0E4EA),
};

const Map<String, Color> _categoryTintsDark = <String, Color>{
  'Active Life': Color(0xFF253E41),
  'Art & Entertainment': Color(0xFF282343),
  'Beauty & Spa': Color(0xFF43232A),
  'Cinema': Color(0xFF233043),
  'Coffee Shops': Color(0xFF433723),
  'Event Planning & Services': Color(0xFF43233D),
  'Fashion': Color(0xFF432E23),
  'Health & Medical': Color(0xFF254133),
  'Home Services': Color(0xFF333C2A),
  'Hotels & Travel': Color(0xFF433923),
  'Local & Flavor': Color(0xFF432F23),
  'Pets': Color(0xFF3A4026),
  'shopping': Color(0xFF233443),
  'Tech Stores': Color(0xFF2F3237),
};

List<CategoryTheme> get discoverCategoryThemes {
  return discoverCategoryOrder
      .map((key) => _categoryThemes[key] ?? _categoryThemes['All']!)
      .toList(growable: false);
}

String _normalizeCategoryKey(String? category) {
  final trimmed = category?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return 'All';
  }

  const aliases = <String, String>{
    'all': 'All',
    'beauty & spas': 'Beauty & Spa',
    'beauty & spa': 'Beauty & Spa',
    'hotel & travel': 'Hotels & Travel',
    // Stored spelling before 20260918_hotels_travel_and_descriptions.sql.
    'hoteles & travel': 'Hotels & Travel',
    'home repair & services': 'Home Services',
    'restaurant': 'Local & Flavor',
    'restaurants': 'Local & Flavor',
    'local and flavor': 'Local & Flavor',
  };

  final lower = trimmed.toLowerCase();
  return aliases[lower] ?? trimmed;
}

const Map<String, CategoryTheme> _categoryThemes = <String, CategoryTheme>{
  'All': CategoryTheme(
    id: 'all',
    key: 'All',
    title: 'All Categories',
    headline: 'The strongest local stores, ranked live',
    description:
        'Jump into the best-performing businesses across fashion, food, services, and culture without losing time.',
    topMessage: 'Top 10 updates live as ratings, reviews, and activity change.',
    icon: Icons.auto_awesome_mosaic_rounded,
    primaryColor: Color(0xFF5AD1FF),
    secondaryColor: Color(0xFF7B8CFF),
    accentColor: Color(0xFF9FF2FF),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFF5AD1FF),
  ),
  'shopping': CategoryTheme(
    id: 'shopping',
    key: 'shopping',
    title: 'Shopping',
    headline: 'Compare standout retailers at a glance',
    description:
        'See who is winning on reviews, momentum, and convenience before you commit to a visit.',
    topMessage: 'Strong picks for quick browsing, gifting, and everyday finds.',
    icon: Icons.shopping_bag_rounded,
    primaryColor: Color(0xFF6FD3FF),
    secondaryColor: Color(0xFF497BFF),
    accentColor: Color(0xFFAEDBFF),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFF6FD3FF),
  ),
  'Fashion': CategoryTheme(
    id: 'fashion',
    key: 'Fashion',
    title: 'Fashion',
    headline: 'Most-loved local brands in style right now',
    description:
        'Use live rankings, review strength, and store details to decide where your next wardrobe stop should be.',
    topMessage: 'Best for comparing trusted boutiques and fast-rising brands.',
    icon: Icons.checkroom_rounded,
    primaryColor: Color(0xFFFF7FB7),
    secondaryColor: Color(0xFFFFC857),
    accentColor: Color(0xFFFFD9E9),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFFF7FB7),
  ),
  'Tech Stores': CategoryTheme(
    id: 'tech-stores',
    key: 'Tech Stores',
    title: 'Tech Stores',
    headline: 'High-trust electronics and gadget shops',
    description:
        'Spot stores that combine strong ratings, active engagement, and dependable discovery signals.',
    topMessage: 'Helpful when you need trusted sellers fast.',
    icon: Icons.memory_rounded,
    primaryColor: Color(0xFF6DF0D2),
    secondaryColor: Color(0xFF26A0DA),
    accentColor: Color(0xFFC4FFF2),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFF6DF0D2),
  ),
  'Coffee Shops': CategoryTheme(
    id: 'coffee-shops',
    key: 'Coffee Shops',
    title: 'Coffee Shops',
    headline: 'Top-rated coffee spots worth opening first',
    description:
        'Check the highest-ranked cafes, compare review depth, and find the best places to order from or visit.',
    topMessage:
        'Great for fast decisions when you want the strongest coffee options now.',
    icon: Icons.local_cafe_rounded,
    primaryColor: Color(0xFFF7B267),
    secondaryColor: Color(0xFFD98C3D),
    accentColor: Color(0xFFFFE2BF),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFF7B267),
  ),
  'Local & Flavor': CategoryTheme(
    id: 'local-flavor',
    key: 'Local & Flavor',
    title: 'Local & Flavor',
    headline: 'Loved food and flavor destinations nearby',
    description:
        'See which kitchens and local favorites are earning attention, strong scores, and repeat love.',
    topMessage: 'A quick way to compare taste, trust, and convenience.',
    icon: Icons.restaurant_menu_rounded,
    primaryColor: Color(0xFFFF8E72),
    secondaryColor: Color(0xFFFFC145),
    accentColor: Color(0xFFFFD9CB),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFFF8E72),
  ),
  'Cinema': CategoryTheme(
    id: 'cinema',
    key: 'Cinema',
    title: 'Cinema',
    headline: 'Entertainment spots with the strongest buzz',
    description:
        'Use rankings and quick signals to choose where the best local movie-going energy is right now.',
    topMessage: 'Useful for finding high-interest venues without guesswork.',
    icon: Icons.local_movies_rounded,
    primaryColor: Color(0xFFA78BFA),
    secondaryColor: Color(0xFF60A5FA),
    accentColor: Color(0xFFD9CCFF),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFA78BFA),
  ),
  'Art & Entertainment': CategoryTheme(
    id: 'art-entertainment',
    key: 'Art & Entertainment',
    title: 'Art & Entertainment',
    headline: 'Creative places people keep coming back to',
    description:
        'Compare cultural venues and experience-focused businesses through a stronger ranking and discovery lens.',
    topMessage: 'Great for exploring the most magnetic local experiences.',
    icon: Icons.palette_rounded,
    primaryColor: Color(0xFFB88CFF),
    secondaryColor: Color(0xFFFF8DD1),
    accentColor: Color(0xFFE6D6FF),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFB88CFF),
  ),
  'Event Planning & Services': CategoryTheme(
    id: 'event-planning',
    key: 'Event Planning & Services',
    title: 'Event Planning & Services',
    headline: 'Reliable planners and event service standouts',
    description:
        'See who is earning trust through strong reviews, active momentum, and business quality signals.',
    topMessage: 'Built for faster vendor shortlisting and comparison.',
    icon: Icons.event_available_rounded,
    primaryColor: Color(0xFFFFB86B),
    secondaryColor: Color(0xFFFF6E7F),
    accentColor: Color(0xFFFFE0B9),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFFFB86B),
  ),
  'Beauty & Spa': CategoryTheme(
    id: 'beauty-spa',
    key: 'Beauty & Spa',
    title: 'Beauty & Spa',
    headline: 'Beauty businesses with the strongest trust signals',
    description:
        'Compare salons and wellness spots through reviews, ranking performance, and useful business details.',
    topMessage: 'Perfect for narrowing the best self-care options quickly.',
    icon: Icons.spa_rounded,
    primaryColor: Color(0xFFFF88B8),
    secondaryColor: Color(0xFFFFC36D),
    accentColor: Color(0xFFFFDDEE),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFFF88B8),
  ),
  'Health & Medical': CategoryTheme(
    id: 'health-medical',
    key: 'Health & Medical',
    title: 'Health & Medical',
    headline: 'Trusted health businesses with clear signals',
    description:
        'Make safer choices faster by looking at reputation strength, ranking stability, and local relevance.',
    topMessage: 'Designed for confidence and clarity in sensitive decisions.',
    icon: Icons.favorite_rounded,
    primaryColor: Color(0xFF61E5A4),
    secondaryColor: Color(0xFF39B9C8),
    accentColor: Color(0xFFCFFFF0),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFF61E5A4),
  ),
  'Active Life': CategoryTheme(
    id: 'active-life',
    key: 'Active Life',
    title: 'Active Life',
    headline: 'High-energy businesses people are engaging with',
    description:
        'Scan the strongest gyms, sports, and movement-focused stores without wasting time on low-signal options.',
    topMessage: 'Useful for finding active experiences with traction.',
    icon: Icons.fitness_center_rounded,
    primaryColor: Color(0xFF7BFFB0),
    secondaryColor: Color(0xFF4CC9F0),
    accentColor: Color(0xFFD7FFE5),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFF7BFFB0),
  ),
  'Home Services': CategoryTheme(
    id: 'home-services',
    key: 'Home Services',
    title: 'Home Services',
    headline: 'Reliable local service providers, ranked clearly',
    description:
        'See which service businesses have the best combination of trust, traction, and discovery value.',
    topMessage: 'Helpful for fast comparison when you need confidence quickly.',
    icon: Icons.home_repair_service_rounded,
    primaryColor: Color(0xFFFFC857),
    secondaryColor: Color(0xFFFF8A5B),
    accentColor: Color(0xFFFFE8B5),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFFFC857),
  ),
  'Hotels & Travel': CategoryTheme(
    id: 'travel',
    key: 'Hotels & Travel',
    title: 'Hotels & Travel',
    headline: 'Travel businesses with stronger local pull',
    description:
        'Use rankings and business context to compare hospitality and travel options much faster.',
    topMessage: 'Best when you want high-signal planning shortcuts.',
    icon: Icons.luggage_rounded,
    primaryColor: Color(0xFF72B7FF),
    secondaryColor: Color(0xFF5CE1E6),
    accentColor: Color(0xFFD7ECFF),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFF72B7FF),
  ),
  'Pets': CategoryTheme(
    id: 'pets',
    key: 'Pets',
    title: 'Pets',
    headline: 'Pet businesses people trust and revisit',
    description:
        'Find stronger stores for pets through clearer ranking signals, business details, and quick comparison.',
    topMessage: 'Ideal for spotting reliable pet care and supply options.',
    icon: Icons.pets_rounded,
    primaryColor: Color(0xFFFFA35A),
    secondaryColor: Color(0xFFFFD166),
    accentColor: Color(0xFFFFE2C7),
    titleStyle: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
    iconColor: Color(0xFFFFA35A),
  ),
};
