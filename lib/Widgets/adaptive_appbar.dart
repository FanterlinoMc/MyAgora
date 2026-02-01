import 'package:flutter/material.dart';

import 'text_styles.dart';

class AdaptiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool centerTitle;
  final Color? backgroundColor;
  final double? elevation;
  final bool isSliver;
  final bool automaticallyImplyLeading;

  const AdaptiveAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.centerTitle = true,
    this.backgroundColor,
    this.elevation,
    this.isSliver = false,
    this.automaticallyImplyLeading = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final onBackground =
        theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;

    final effectiveBackground = backgroundColor ?? theme.colorScheme.surface;

    final effectiveTitle = title is Text
        ? Text(
            (title as Text).data ?? '',
            style: appBarTitle.copyWith(
              color: onBackground,
              fontWeight: FontWeight.w600,
            ),
          )
        : title;

    if (isSliver) {
      return SliverAppBar(
        automaticallyImplyLeading: automaticallyImplyLeading,
        centerTitle: centerTitle,
        title: effectiveTitle,
        actions: actions,
        leading: leading,
        backgroundColor: effectiveBackground,
        surfaceTintColor: effectiveBackground,
        elevation: elevation ?? 0,
        scrolledUnderElevation: 0,
        pinned: true,
        floating: true,
        snap: false,
      );
    }

    return AppBar(
      automaticallyImplyLeading: automaticallyImplyLeading,
      centerTitle: centerTitle,
      title: effectiveTitle,
      actions: actions,
      leading: leading,
      backgroundColor: effectiveBackground,
      surfaceTintColor: effectiveBackground,
      elevation: elevation ?? 0,
      scrolledUnderElevation: 0,
    );
  }
}

class AdaptiveSliverAppBar extends AdaptiveAppBar {
  const AdaptiveSliverAppBar({
    super.key,
    super.title,
    super.actions,
    super.leading,
    super.centerTitle,
    super.backgroundColor,
    super.elevation,
    super.automaticallyImplyLeading,
  }) : super(isSliver: true);
}
