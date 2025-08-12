# Product Discovery Page

This directory contains the modern product discovery page implementation with organized components for better maintainability.

## Structure

```
discovery/
├── discovery_page.dart          # Main discovery page
├── components/
│   ├── discovery_filters.dart   # Filter sidebar/bar component
│   ├── discovery_header.dart    # Header with title and explore button
│   ├── product_grid.dart        # Responsive product grid
│   └── store_carousel.dart      # Featured stores carousel
└── README.md                   # This documentation
```

## Features

### ✅ Responsive Product Grid
- 3-4 products per row (responsive)
- Product cards show: image, name, price, store, "Add to Cart" button
- Clean, modern design with hover effects

### ✅ Interactive Filters
- **Product Type**: Electronics, Fashion, Home & Garden, Sports, Books, Beauty, Food & Beverages
- **Price Range**: Slider with min/max values (0-10,000 EGP)
- **Location**: Dropdown with major Egyptian cities

### ✅ Modern UI Elements
- Clean typography using existing text styles
- Spacious layout with proper spacing
- Subtle shadows and rounded corners
- Consistent color scheme using app theme colors

### ✅ Search Functionality
- Maintains existing search functionality
- Debounced search with 500ms delay
- Real-time search results
- Clear search option

### ✅ Featured Stores Section
- Horizontal carousel of featured stores
- Store logos, names, taglines
- "Visit Store" buttons
- Smooth scrolling experience

## Components

### DiscoveryPage
Main page that orchestrates all components and manages state.

**Key Features:**
- Search functionality with debouncing
- Filter state management
- Responsive layout switching
- Error and empty state handling

### DiscoveryFilters
Interactive filter component with:
- Category filter chips
- Price range slider
- Location dropdown
- Clean, modern styling

### DiscoveryHeader
Header section with:
- Page title and subtitle
- "Explore All" CTA button
- Responsive layout

### ProductGrid
Responsive grid for displaying products:
- Adaptive grid based on screen size
- Product cards with images and details
- "Add to Cart" functionality
- Navigation to product details

### StoreCarousel
Featured stores carousel:
- Horizontal scrolling
- Store cards with logos and info
- "Visit Store" buttons
- Loading and error states

## Usage

The discovery page is automatically used by the existing `SearchScreen`:

```dart
class SearchScreen extends ConsumerStatefulWidget {
  @override
  Widget build(BuildContext context) {
    return const DiscoveryPage();
  }
}
```

## Styling

All components use the existing design system:
- Colors: `appBarColor`, `darkText`, `lightText`, etc.
- Text styles: `headingLarge`, `bodyMedium`, `cardTitle`, etc.
- Consistent spacing and border radius

## Future Enhancements

- Add more filter options (brand, rating, availability)
- Implement filter persistence
- Add sorting options
- Enhanced product recommendations
- Wishlist functionality
- Advanced search with filters

## Backward Compatibility

The original search functionality is preserved, and legacy components are maintained for backward compatibility.