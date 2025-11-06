class BusinessModel {
  final String id;
  final String name;
  final String description;
  final double rating;
  final int reviewCount;
  final String logoUrl;
  final List<String> imageUrls;
  final BusinessCategory category;
  final String address;
  final String phone;
  final String website;
  final List<String> amenities;
  final double latitude;
  final double longitude;
  final bool isOpen;
  final String priceRange; // $, $$, $$$, $$$$

  BusinessModel({
    required this.id,
    required this.name,
    required this.description,
    required this.rating,
    required this.reviewCount,
    required this.logoUrl,
    required this.imageUrls,
    required this.category,
    required this.address,
    required this.phone,
    required this.website,
    required this.amenities,
    required this.latitude,
    required this.longitude,
    required this.isOpen,
    required this.priceRange,
  });

  factory BusinessModel.fromJson(Map<String, dynamic> json) {
    return BusinessModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      rating: (json['rating'] ?? 0.0).toDouble(),
      reviewCount: json['reviewCount'] ?? 0,
      logoUrl: json['logoUrl'] ?? '',
      imageUrls: List<String>.from(json['imageUrls'] ?? []),
      category: BusinessCategory.fromString(json['category'] ?? ''),
      address: json['address'] ?? '',
      phone: json['phone'] ?? '',
      website: json['website'] ?? '',
      amenities: List<String>.from(json['amenities'] ?? []),
      latitude: (json['latitude'] ?? 0.0).toDouble(),
      longitude: (json['longitude'] ?? 0.0).toDouble(),
      isOpen: json['isOpen'] ?? true,
      priceRange: json['priceRange'] ?? '\$',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'rating': rating,
      'reviewCount': reviewCount,
      'logoUrl': logoUrl,
      'imageUrls': imageUrls,
      'category': category.name,
      'address': address,
      'phone': phone,
      'website': website,
      'amenities': amenities,
      'latitude': latitude,
      'longitude': longitude,
      'isOpen': isOpen,
      'priceRange': priceRange,
    };
  }
}

enum BusinessCategory {
  all('All', '🏢'),
  parks('Parks', '🌳'),
  restaurants('Restaurants', '🍽️'),
  cafes('Cafes', '☕'),
  shopping('Shopping', '🛍️'),
  hotels('Hotels', '🏨'),
  entertainment('Entertainment', '🎭'),
  health('Health', '🏥'),
  education('Education', '🎓'),
  services('Services', '🔧');

  const BusinessCategory(this.displayName, this.emoji);

  final String displayName;
  final String emoji;

  static BusinessCategory fromString(String category) {
    return BusinessCategory.values.firstWhere(
      (cat) => cat.name.toLowerCase() == category.toLowerCase(),
      orElse: () => BusinessCategory.all,
    );
  }

  // Category color themes
  static const Map<BusinessCategory, CategoryTheme> categoryThemes = {
    BusinessCategory.all: CategoryTheme(
      primaryColor: 0xFF6366F1, // Indigo
      secondaryColor: 0xFFE0E7FF,
      accentColor: 0xFF4F46E5,
    ),
    BusinessCategory.parks: CategoryTheme(
      primaryColor: 0xFF10B981, // Green
      secondaryColor: 0xFFD1FAE5,
      accentColor: 0xFF059669,
    ),
    BusinessCategory.restaurants: CategoryTheme(
      primaryColor: 0xFFEF4444, // Red
      secondaryColor: 0xFFFEE2E2,
      accentColor: 0xFFDC2626,
    ),
    BusinessCategory.cafes: CategoryTheme(
      primaryColor: 0xFF92400E, // Brown
      secondaryColor: 0xFFFEF3C7,
      accentColor: 0xFFB45309,
    ),
    BusinessCategory.shopping: CategoryTheme(
      primaryColor: 0xFF3B82F6, // Blue
      secondaryColor: 0xFFDBEAFE,
      accentColor: 0xFF2563EB,
    ),
    BusinessCategory.hotels: CategoryTheme(
      primaryColor: 0xFFF59E0B, // Gold
      secondaryColor: 0xFFFEF3C7,
      accentColor: 0xFFD97706,
    ),
    BusinessCategory.entertainment: CategoryTheme(
      primaryColor: 0xFF8B5CF6, // Purple
      secondaryColor: 0xFFEDE9FE,
      accentColor: 0xFF7C3AED,
    ),
    BusinessCategory.health: CategoryTheme(
      primaryColor: 0xFF06B6D4, // Cyan
      secondaryColor: 0xFFCFFAFE,
      accentColor: 0xFF0891B2,
    ),
    BusinessCategory.education: CategoryTheme(
      primaryColor: 0xFF84CC16, // Lime
      secondaryColor: 0xFFECFCCB,
      accentColor: 0xFF65A30D,
    ),
    BusinessCategory.services: CategoryTheme(
      primaryColor: 0xFF6B7280, // Gray
      secondaryColor: 0xFFF3F4F6,
      accentColor: 0xFF4B5563,
    ),
  };
}

class CategoryTheme {
  final int primaryColor;
  final int secondaryColor;
  final int accentColor;

  const CategoryTheme({
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
  });
}
