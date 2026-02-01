import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Category-specific theme configuration
class CategoryTheme {
  final String id;
  final String title;
  final IconData icon;
  final Color primaryColor;
  final Color secondaryColor;

  final TextStyle titleStyle;
  final Color iconColor;

  const CategoryTheme({
    required this.id,
    required this.title,
    required this.icon,
    required this.primaryColor,
    required this.secondaryColor,

    required this.titleStyle,
    required this.iconColor,
  });
}

/// Provider for category themes
final categoryThemeProvider =
    Provider.family<CategoryTheme, String?>((ref, category) {
  final themes = _getCategoryThemes();
  final selectedCategory = category ?? 'All';
  return themes[selectedCategory] ?? themes['All']!;
});

/// Get all category themes
Map<String, CategoryTheme> _getCategoryThemes() {
  return {
    'All': CategoryTheme(
      id: 'all',
      title: 'All Categories',
      icon: Icons.apps,
      primaryColor: const Color(0xFF6366F1),
      secondaryColor: const Color(0xFFA5B4FC),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF6366F1),
    ),
    'Coffee Shops': CategoryTheme(
      id: 'coffee-shops',
      title: 'Coffee Shops',
      icon: Icons.coffee,
      primaryColor: const Color(0xFF92400E),
      secondaryColor: const Color(0xFFD97706),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF92400E),
    ),
    'Art & Entertainment': CategoryTheme(
      id: 'art-entertainment',
      title: 'Art & Entertainment',
      icon: Icons.palette,
      primaryColor: const Color(0xFF7C3AED),
      secondaryColor: const Color(0xFFA78BFA),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF7C3AED),
    ),
    'Beauty & Spas': CategoryTheme(
      id: 'beauty-spas',
      title: 'Beauty & Spas',
      icon: Icons.spa,
      primaryColor: const Color(0xFFEC4899),
      secondaryColor: const Color(0xFFF472B6),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFFEC4899),
    ),
    'Cinema': CategoryTheme(
      id: 'cinema',
      title: 'Cinema',
      icon: Icons.movie,
      primaryColor: const Color(0xFF1F2937),
      secondaryColor: const Color(0xFF4B5563),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF1F2937),
    ),
    'Restaurant': CategoryTheme(
      id: 'restaurant',
      title: 'Restaurants',
      icon: Icons.restaurant,
      primaryColor: const Color(0xFFDC2626),
      secondaryColor: const Color(0xFFFCA5A5),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFFDC2626),
    ),
    'Fashion': CategoryTheme(
      id: 'fashion',
      title: 'Fashion',
      icon: Icons.shopping_bag,
      primaryColor: const Color(0xFF06B6D4),
      secondaryColor: const Color(0xFF67E8F9),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF06B6D4),
    ),
    'Health & Medical': CategoryTheme(
      id: 'health-medical',
      title: 'Health & Medical',
      icon: Icons.local_hospital,
      primaryColor: const Color(0xFF059669),
      secondaryColor: const Color(0xFF6EE7B7),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF059669),
    ),
    'Home Repair & Services': CategoryTheme(
      id: 'home-repair-services',
      title: 'Home Repair & Services',
      icon: Icons.home_repair_service,
      primaryColor: const Color(0xFFF59E0B),
      secondaryColor: const Color(0xFFFCD34D),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFFF59E0B),
    ),
    'Hotel & Travel': CategoryTheme(
      id: 'hotel-travel',
      title: 'Hotel & Travel',
      icon: Icons.hotel,
      primaryColor: const Color(0xFF3B82F6),
      secondaryColor: const Color(0xFF93C5FD),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF3B82F6),
    ),
    'Pets': CategoryTheme(
      id: 'pets',
      title: 'Pets',
      icon: Icons.pets,
      primaryColor: const Color(0xFFF97316),
      secondaryColor: const Color(0xFFFECDD3),








      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFFF97316),
    ),
    'Tech Stores': CategoryTheme(
      id: 'tech-stores',
      title: 'Tech Stores',
      icon: Icons.computer,
      primaryColor: const Color(0xFF0EA5E9),
      secondaryColor: const Color(0xFF7DD3FC),
    
    
    
    
    
    
    
    
      titleStyle: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      iconColor: const Color(0xFF0EA5E9),
    ),
  };
}
