import 'package:flutter/material.dart';

import '../category_theme.dart';

/// Reusable category header widget with theme support
class CategoryHeader extends StatelessWidget {
  final CategoryTheme theme;
  final VoidCallback? onTap;
  final bool showElevation;

  const CategoryHeader({
    required this.theme,
    this.onTap,
    this.showElevation = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: showElevation
            ? [
                BoxShadow(
                  color: theme.primaryColor.withOpacity(0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Row(
              children: [
                // Category Icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: theme.primaryColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    theme.icon,
                    color: theme.iconColor,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                // Category Title and Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        theme.title,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Curated selections',
                        style: TextStyle(
                          fontSize: 13,
                          color: theme.primaryColor.withOpacity(0.7),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Arrow indicator
                Icon(
                  Icons.arrow_forward_ios,
                  color: theme.primaryColor.withOpacity(0.5),
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated category header that responds to category changes
class AnimatedCategoryHeader extends StatefulWidget {
  final CategoryTheme theme;
  final Duration animationDuration;

  const AnimatedCategoryHeader({
    required this.theme,
    this.animationDuration = const Duration(milliseconds: 400),
    super.key,
  });

  @override
  State<AnimatedCategoryHeader> createState() => _AnimatedCategoryHeaderState();
}

class _AnimatedCategoryHeaderState extends State<AnimatedCategoryHeader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(duration: widget.animationDuration, vsync: this);
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _slideAnimation = Tween<Offset>(
            begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedCategoryHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.theme.id != widget.theme.id) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: CategoryHeader(theme: widget.theme),
      ),
    );
  }
}

/// Compact category header for inline use
class CompactCategoryHeader extends StatelessWidget {
  final CategoryTheme theme;
  final bool showIcon;

  const CompactCategoryHeader({
    required this.theme,
    this.showIcon = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showIcon) ...[
          Icon(theme.icon, color: theme.primaryColor, size: 20),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            theme.title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.primaryColor,
            ),
          ),
        ),
      ],
    );
  }
}
