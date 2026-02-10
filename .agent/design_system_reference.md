# Onboarding Design System - Quick Reference

## 🎨 Color Palette

```dart
// Background
const backgroundColor = Color(0xFF020817); // Dark Navy

// Text Colors
const textPrimary = Colors.white;
final textSecondary = Colors.white.withOpacity(0.7);
final textTertiary = Colors.white.withOpacity(0.4);

// Form Elements
final formFieldBackground = Colors.white.withOpacity(0.08);
final formFieldBorder = Colors.white.withOpacity(0.1);
final formFieldIcon = Colors.white.withOpacity(0.7);

// Buttons
const buttonBackground = Colors.white;
const buttonText = Color(0xFF020817);

// Progress Indicators
final progressBackground = Colors.white10;
// progressColor = Theme.of(context).colorScheme.primary

// Error States
const errorColor = Colors.redAccent;
final errorBackground = Colors.red.withOpacity(0.15);
final errorBorder = Colors.redAccent.withOpacity(0.5);
```

## 📏 Typography

```dart
// Headers
headingLarge.copyWith(
  fontWeight: FontWeight.w900,
  color: Colors.white,
  fontSize: 32-34,
  letterSpacing: -0.5,
)

// Subtitles
bodyMedium.copyWith(
  color: Colors.white.withOpacity(0.7),
  fontSize: 14-16,
)

// Form Labels
labelLarge.copyWith(
  fontWeight: FontWeight.w700,
  color: Colors.white,
  fontSize: 14,
)

// Form Input
bodyMedium.copyWith(
  fontWeight: FontWeight.w600,
  color: Colors.white,
  fontSize: 14-16,
)

// Hints/Placeholders
TextStyle(
  color: Colors.white.withOpacity(0.4),
  fontSize: 14,
)

// Button Text
const TextStyle(
  fontWeight: FontWeight.bold,
  fontSize: 16,
)

// Step Indicator
const TextStyle(
  fontSize: 12,
  color: Colors.white70,
  fontWeight: FontWeight.w500,
)
```

## 🔲 Component Styles

### AppBar (Onboarding)
```dart
AppBar(
  automaticallyImplyLeading: false,
  backgroundColor: Colors.transparent,
  elevation: 0,
  title: Column(
    children: [
      Text('Step X of Y', style: stepIndicatorStyle),
      SizedBox(height: 4),
      LinearProgressIndicator(
        value: 0.5, // or 1.0
        backgroundColor: Colors.white10,
        valueColor: AlwaysStoppedAnimation(cs.primary),
        borderRadius: BorderRadius.circular(10),
      ),
    ],
  ),
  centerTitle: true,
)
```

### Form Field
```dart
TextFormField(
  style: bodyMedium.copyWith(
    fontWeight: FontWeight.w600,
    color: Colors.white,
  ),
  decoration: InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.white.withOpacity(0.4)),
    prefixIcon: Icon(icon, size: 20, color: Colors.white.withOpacity(0.7)),
    filled: true,
    fillColor: Colors.white.withOpacity(0.08),
    contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: cs.primary, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: Colors.redAccent),
    ),
    errorStyle: TextStyle(color: Colors.redAccent),
  ),
)
```

### Submit Button
```dart
ElevatedButton(
  onPressed: onPressed,
  style: ElevatedButton.styleFrom(
    backgroundColor: Colors.white,
    foregroundColor: Color(0xFF020817),
    disabledBackgroundColor: Colors.white.withOpacity(0.5),
    minimumSize: Size(double.infinity, 56),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    elevation: 0,
  ),
  child: Text(
    'Complete Setup',
    style: TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 16,
    ),
  ),
)
```

### Error Message
```dart
Container(
  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  decoration: BoxDecoration(
    color: Colors.red.withOpacity(0.15),
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
  ),
  child: Row(
    children: [
      Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 20),
      SizedBox(width: 12),
      Expanded(
        child: Text(
          errorMessage,
          style: bodySmall.copyWith(color: Colors.redAccent),
        ),
      ),
    ],
  ),
)
```

### Loading Progress
```dart
Column(
  children: [
    LinearProgressIndicator(
      borderRadius: BorderRadius.circular(10),
      value: uploadProgress / 100,
      backgroundColor: Colors.white10,
      valueColor: AlwaysStoppedAnimation(cs.primary),
      minHeight: 8,
    ),
    SizedBox(height: 12),
    Text(
      'Uploading photo: ${uploadProgress.toInt()}%',
      style: labelMedium.copyWith(
        color: Colors.white70,
        fontWeight: FontWeight.w600,
      ),
    ),
  ],
)
```

## 📐 Spacing

```dart
// Vertical Spacing
const smallGap = 8.0;
const mediumGap = 16.0;
const largeGap = 24.0;
const xlargeGap = 32.0;
const xxlargeGap = 48.0;

// Padding
const cardPadding = 28.0;
const screenPadding = 24.0;

// Border Radius
const smallRadius = 10.0;
const mediumRadius = 16.0;

// Constraints
const maxFormWidth = 500.0;
const maxBusinessFormWidth = 550.0;
```

## 🎯 Usage Examples

### Scaffold Template
```dart
Scaffold(
  backgroundColor: Color(0xFF020817),
  appBar: widget.isOnboarding ? /* AppBar with progress */ : null,
  body: SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 500),
          child: /* Your content */,
        ),
      ),
    ),
  ),
)
```

### Header Template
```dart
Column(
  children: [
    Text(
      'Complete Your Profile',
      style: headingLarge.copyWith(
        fontWeight: FontWeight.w900,
        color: Colors.white,
        fontSize: 32,
        letterSpacing: -0.5,
      ),
    ),
    SizedBox(height: 8),
    Text(
      'Tell us a bit about yourself to get started.',
      style: bodyMedium.copyWith(
        color: Colors.white.withOpacity(0.7),
      ),
      textAlign: TextAlign.center,
    ),
  ],
)
```

## ✅ Checklist for New Screens

When creating new onboarding screens:

- [ ] Use `Color(0xFF020817)` as background
- [ ] Use white text colors
- [ ] Add step progress indicator if part of flow
- [ ] Use consistent button styling (white bg, dark text)
- [ ] Add loading states with progress
- [ ] Handle errors with red accent colors
- [ ] Use glassmorphic form fields
- [ ] Add keyboard-aware layout
- [ ] Constrain max width (500-550px)
- [ ] Test on dark background
- [ ] Verify text readability
- [ ] Test error states
- [ ] Test loading states
- [ ] Verify responsive behavior

## 🚫 Don'ts

- ❌ Don't use theme surface colors (they may not work on dark bg)
- ❌ Don't use dark text on dark background
- ❌ Don't forget loading states
- ❌ Don't skip error handling
- ❌ Don't hardcode strings (use localization)
- ❌ Don't ignore keyboard navigation
- ❌ Don't use inconsistent button styles
- ❌ Don't forget to dispose controllers
- ❌ Don't skip form validation
- ❌ Don't use small touch targets on mobile

## 📱 Responsive Breakpoints

```dart
final isSmallScreen = size.width < 600;
final isTablet = size.width >= 600 && size.width <= 1200;
final isDesktop = size.width > 1200;

// Usage
final maxWidth = isDesktop ? 500.0 : double.infinity;
final padding = isSmallScreen ? 16.0 : 24.0;
final fontSize = isSmallScreen ? 28.0 : 32.0;
```

## 🎨 Animation Guidelines

```dart
// Fade animations
AnimationController(
  duration: Duration(milliseconds: 800),
  vsync: this,
)

// Slide animations
AnimationController(
  duration: Duration(milliseconds: 800),
  vsync: this,
)

// Keyboard animations
AnimatedPadding(
  duration: Duration(milliseconds: 200),
  curve: Curves.easeOut,
  padding: EdgeInsets.only(
    bottom: MediaQuery.of(context).viewInsets.bottom,
  ),
)
```

---

**Quick Tip:** Copy and paste these code snippets when creating new onboarding screens to maintain consistency!
