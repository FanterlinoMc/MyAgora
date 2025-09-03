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

  const AdaptiveAppBar({
    super.key,
    this.title,
    this.actions,
    this.leading,
    this.centerTitle = true,
    this.backgroundColor,
    this.elevation,
    this.isSliver = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final defaultBg =
        theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface;
    final effectiveBackground = backgroundColor ?? defaultBg;
    final onBackground =
        theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface;

    final appBarTheme = AppBarTheme(
      backgroundColor: effectiveBackground,
      elevation: elevation ?? 2,
      iconTheme: IconThemeData(
        color: onBackground,
      ),
      actionsIconTheme: IconThemeData(
        color: onBackground,
      ),
    );

    final effectiveTitle = title is Text
        ? Text(
            (title as Text).data ?? '',
            style: appBarTitle.copyWith(color: onBackground, fontSize: 20),
          )
        : title;
    // Respect the provided leading. If null, AppBar/SliverAppBar will use
    // their own defaults (like the automatic back button when possible).
    final leadingWidget = leading ?? SizedBox.shrink();

    if (isSliver) {
      return SliverAppBar(
        centerTitle: centerTitle,
        title: effectiveTitle,
        actions: actions,
        leading: leadingWidget,
        backgroundColor: effectiveBackground,
        elevation: elevation,
        iconTheme: appBarTheme.iconTheme,
        actionsIconTheme: appBarTheme.actionsIconTheme,
        pinned: true,
        floating: true,
        snap: false,
      );
    }

    return AppBar(
      centerTitle: centerTitle,
      title: effectiveTitle,
      actions: actions,
      leading: leadingWidget,
      backgroundColor: effectiveBackground,
      elevation: elevation,
      iconTheme: appBarTheme.iconTheme,
      actionsIconTheme: appBarTheme.actionsIconTheme,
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
  }) : super(isSliver: true);
}
