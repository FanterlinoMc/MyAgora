import 'package:flutter/material.dart';

import '../category_theme.dart';

class DiscoverCategoryHeader extends StatelessWidget {
  final CategoryTheme theme;
  final int storeCount;
  final String? topStoreName;
  final String sortLabel;
  final bool hasLocationSignal;
  final VoidCallback onOpenFilters;

  const DiscoverCategoryHeader({
    super.key,
    required this.theme,
    required this.storeCount,
    required this.sortLabel,
    required this.hasLocationSignal,
    required this.onOpenFilters,
    this.topStoreName,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final topPick = (topStoreName ?? '').trim();
    final screenWidth = MediaQuery.of(context).size.width;
    final compact = screenWidth < 700;
    final narrow = screenWidth < 420;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      padding: EdgeInsets.all(narrow ? 14 : compact ? 16 : 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            theme.primaryColor.withOpacity(isLight ? 0.18 : 0.22),
            theme.secondaryColor.withOpacity(isLight ? 0.12 : 0.14),
            colorScheme.surface.withOpacity(0.94),
          ],
          stops: const <double>[0.0, 0.4, 1.0],
        ),
        border: Border.all(
          color: colorScheme.outline.withOpacity(isLight ? 0.12 : 0.08),
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: theme.primaryColor.withOpacity(isLight ? 0.08 : 0.1),
            blurRadius: isLight ? 18 : 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (narrow) ...<Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _HeaderIcon(theme: theme, compact: compact),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeaderCopy(
                    theme: theme,
                    compact: compact,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _HeaderActionButton(
              colorScheme: colorScheme,
              onPressed: onOpenFilters,
            ),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _HeaderIcon(theme: theme, compact: compact),
                const SizedBox(width: 14),
                Expanded(
                  child: _HeaderCopy(
                    theme: theme,
                    compact: compact,
                  ),
                ),
                const SizedBox(width: 12),
                _HeaderActionButton(
                  colorScheme: colorScheme,
                  onPressed: onOpenFilters,
                ),
              ],
            ),
          SizedBox(height: narrow ? 10 : 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _MetaPill(
                icon: Icons.storefront_rounded,
                label:
                    '$storeCount ${storeCount == 1 ? 'store' : 'stores'} available',
              ),
              _MetaPill(
                icon: Icons.sort_rounded,
                label: narrow ? sortLabel : 'Sort: $sortLabel',
              ),
              if (!narrow && hasLocationSignal)
                _MetaPill(
                  icon: Icons.near_me_rounded,
                  label: 'Near you',
                  tinted: true,
                  color: theme.primaryColor,
                ),
            ],
          ),
          if (topPick.isNotEmpty) ...<Widget>[
            SizedBox(height: narrow ? 14 : 18),
            Container(
              padding: EdgeInsets.all(narrow ? 12 : 14),
              decoration: BoxDecoration(
                color: isLight
                    ? colorScheme.surface.withOpacity(0.92)
                    : colorScheme.surfaceContainerHighest.withOpacity(0.32),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colorScheme.outline.withOpacity(isLight ? 0.12 : 0.08),
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: narrow ? 32 : 36,
                    height: narrow ? 32 : 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          theme.primaryColor.withOpacity(0.92),
                          theme.secondaryColor.withOpacity(0.92),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '#1',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      narrow ? 'Best first pick: $topPick' : 'Best first pick: $topPick',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class DiscoverCategoryHeaderSkeleton extends StatelessWidget {
  const DiscoverCategoryHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.45);

    Widget block({
      required double height,
      required double width,
      BorderRadius? radius,
    }) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: color,
          borderRadius: radius ?? BorderRadius.circular(14),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.9),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              block(height: 52, width: 52, radius: BorderRadius.circular(18)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    block(height: 18, width: 170),
                    const SizedBox(height: 8),
                    block(height: 14, width: 240),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              block(height: 46, width: 88, radius: BorderRadius.circular(16)),
            ],
          ),
          const SizedBox(height: 16),
          block(height: 14, width: double.infinity),
          const SizedBox(height: 10),
          block(height: 14, width: 260),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List<Widget>.generate(
              3,
              (_) => block(
                height: 36,
                width: 140,
                radius: BorderRadius.circular(999),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderIcon extends StatelessWidget {
  final CategoryTheme theme;
  final bool compact;

  const _HeaderIcon({
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 46 : 52,
      height: compact ? 46 : 52,
      decoration: BoxDecoration(
        color: theme.primaryColor.withOpacity(0.16),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: theme.primaryColor.withOpacity(0.18),
        ),
      ),
      child: Icon(
        theme.icon,
        color: theme.iconColor,
        size: compact ? 22 : 24,
      ),
    );
  }
}

class _HeaderCopy extends StatelessWidget {
  final CategoryTheme theme;
  final bool compact;

  const _HeaderCopy({
    required this.theme,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          theme.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          theme.headline,
          maxLines: compact ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withOpacity(0.72),
                height: 1.3,
              ),
        ),
      ],
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  final ColorScheme colorScheme;
  final VoidCallback onPressed;

  const _HeaderActionButton({
    required this.colorScheme,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.tune_rounded, size: 18),
      label: const Text('Sort'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        foregroundColor: colorScheme.onSurface,
        side: BorderSide(
          color: colorScheme.outline.withOpacity(0.2),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool tinted;
  final Color? color;

  const _MetaPill({
    required this.icon,
    required this.label,
    this.tinted = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = color ?? colorScheme.primary;
    final compact = MediaQuery.of(context).size.width < 420;
    final isLight = Theme.of(context).brightness == Brightness.light;

    return Container(
      constraints: BoxConstraints(maxWidth: compact ? 220 : 280),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: tinted
            ? accent.withOpacity(isLight ? 0.18 : 0.14)
            : isLight
                ? colorScheme.surfaceContainerLow.withOpacity(0.95)
                : colorScheme.surface.withOpacity(0.68),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: tinted
              ? accent.withOpacity(isLight ? 0.24 : 0.2)
              : colorScheme.outline.withOpacity(isLight ? 0.18 : 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 16,
            color: tinted ? accent : colorScheme.onSurface.withOpacity(0.72),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tinted
                        ? accent
                        : colorScheme.onSurface.withOpacity(isLight ? 0.88 : 0.76),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
