import 'package:flutter/foundation.dart';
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
    final effectiveBackground = backgroundColor ??
        (kIsWeb ? const Color.fromARGB(255, 228, 243, 252) : appBarColor);
    final isDark = effectiveBackground == appBarColor;

    final appBarTheme = AppBarTheme(
      backgroundColor: effectiveBackground,
      elevation: elevation ?? 2,
      iconTheme: IconThemeData(
        color: isDark ? Colors.white : appBarColor,
      ),
      actionsIconTheme: IconThemeData(
        color: isDark ? Colors.white : appBarColor,
      ),
    );

    final effectiveTitle = title is Text
        ? Text(
            (title as Text).data ?? '',
            style: appBarTitle.copyWith(
                color: isDark ? Colors.white : appBarColor, fontSize: 20),
          )
        : title;
    const leading = SizedBox.shrink();

    if (isSliver) {
      return SliverAppBar(
        centerTitle: centerTitle,
        title: effectiveTitle,
        actions: actions,
        leading: leading,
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
      leading: leading,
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







