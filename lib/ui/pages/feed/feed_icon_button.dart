import 'package:flutter/material.dart';

import '../../../Widgets/design_tokens.dart';

/// 34 square, r10, hairline. Under Material's 48dp, which the spec accepts for
/// secondary header actions.
///
/// Shared by the mobile feed's header (2a) and the desktop feed's left rail
/// (4d): both carry the same two actions — search and notifications — and they
/// are the same control in two compositions, not two controls.
class FeedIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool showDot;

  const FeedIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              // `hairlineOn`, not the bare `hairline` this carried while it
              // lived in the mobile header: that constant is the navy-surface
              // rule, and over a light themed page it computes to roughly
              // 1.05:1 — the button loses its outline entirely and reads as a
              // floating glyph. Both of its homes are themed page surfaces.
              border: Border.all(
                color: AgoraTokens.hairlineOn(context),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Stack(
              children: <Widget>[
                Center(
                  child: Icon(
                    icon,
                    size: AgoraTokens.icon19,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (showDot)
                  const PositionedDirectional(
                    top: 7,
                    end: 7,
                    child: _UnreadDot(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) {
    // The theme's primary (plum in light, light plum in dark), not the dark
    // signage `accent`, which is a pale pink on the light page.
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        shape: BoxShape.circle,
      ),
    );
  }
}
