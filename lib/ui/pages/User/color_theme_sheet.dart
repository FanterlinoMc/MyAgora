// Settings → Colour theme (CTO, 2026-11-22: "add more colour themes for the
// user to select from, or a customiser").
//
// A sheet with the ready-made palettes as swatches and a "Make your own" hue
// slider. A choice applies at once, so the page behind the sheet shows it
// live; the sheet stays open until the shopper closes it. The palettes and
// how a scheme is built from one colour are in `Widgets/app_palettes.dart`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/theme_provider.dart';

/// The shown name of a palette choice.
String colorThemeName(AppLocalizations l10n, PaletteChoice choice) =>
    _paletteName(l10n, choice.palette.id);

String _paletteName(AppLocalizations l10n, String id) {
  switch (id) {
    case 'nile':
      return l10n.colorThemeNile;
    case 'garden':
      return l10n.colorThemeGarden;
    case 'sunset':
      return l10n.colorThemeSunset;
    case 'rose':
      return l10n.colorThemeRose;
    case 'desert':
      return l10n.colorThemeDesert;
    case 'lavender':
      return l10n.colorThemeLavender;
    case 'graphite':
      return l10n.colorThemeGraphite;
    case customPaletteId:
      return l10n.colorThemeCustom;
    default:
      return l10n.colorThemeMyAgora;
  }
}

Future<void> showColorThemeSheet(BuildContext context) {
  final theme = Theme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AgoraTokens.sheetTopRadius),
      ),
    ),
    builder: (sheetContext) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.9,
      ),
      child: const SafeArea(top: false, child: _ColorThemeSheet()),
    ),
  );
}

class _ColorThemeSheet extends ConsumerStatefulWidget {
  const _ColorThemeSheet();

  @override
  ConsumerState<_ColorThemeSheet> createState() => _ColorThemeSheetState();
}

class _ColorThemeSheetState extends ConsumerState<_ColorThemeSheet> {
  /// The slider's hue while it is dragged; applied when the drag ends.
  double? _dragHue;

  static Color _seedForHue(double hue) =>
      HSLColor.fromAHSL(1, hue, 0.62, 0.45).toColor();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final choice = ref.watch(paletteProvider);
    final notifier = ref.read(paletteProvider.notifier);

    final storedHue = choice.customSeed == null
        ? 200.0
        : HSLColor.fromColor(choice.customSeed!).hue;
    final hue = _dragHue ?? storedHue;
    final customSeed = _seedForHue(hue);
    final customPreview = ColorScheme.fromSeed(
      seedColor: customSeed,
      brightness: brightness,
    );

    final titleStyle = ref
        .localizedStyle(AgoraTokens.title17)
        .copyWith(color: scheme.onSurface);
    final noteStyle = ref
        .localizedStyle(AgoraTokens.body13)
        .copyWith(color: scheme.onSurfaceVariant);
    final sectionStyle = ref
        .localizedStyle(AgoraTokens.title15)
        .copyWith(color: scheme.onSurface);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.mobilePageInset,
        vertical: AgoraTokens.s18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(l10n.settingsColorTheme, style: titleStyle)),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          Text(l10n.colorThemeNote, style: noteStyle),
          const SizedBox(height: AgoraTokens.s18),
          Wrap(
            spacing: 12,
            runSpacing: 14,
            children: <Widget>[
              for (final palette in appPalettes)
                _SwatchTile(
                  scheme: palette.scheme(brightness),
                  label: _paletteName(l10n, palette.id),
                  selected: choice.palette.id == palette.id,
                  onTap: () => notifier.choose(palette.id),
                ),
              if (choice.customSeed != null)
                _SwatchTile(
                  scheme: ColorScheme.fromSeed(
                    seedColor: choice.customSeed!,
                    brightness: brightness,
                  ),
                  label: l10n.colorThemeCustom,
                  selected: choice.palette.id == customPaletteId,
                  onTap: () => notifier.chooseCustom(choice.customSeed!),
                ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s22),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AgoraTokens.s18),
          Text(l10n.colorThemeCustomTitle, style: sectionStyle),
          const SizedBox(height: 4),
          Text(l10n.colorThemeCustomNote, style: noteStyle),
          const SizedBox(height: AgoraTokens.s14),
          Row(
            children: <Widget>[
              _PreviewDot(scheme: customPreview),
              const SizedBox(width: 12),
              Expanded(
                child: _HueSlider(
                  hue: hue,
                  label: l10n.colorThemeHue,
                  onChanged: (value) => setState(() => _dragHue = value),
                  onChangeEnd: (value) {
                    setState(() => _dragHue = null);
                    notifier.chooseCustom(_seedForHue(value));
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              onPressed: () => notifier.chooseCustom(customSeed),
              icon: const Icon(Icons.check_rounded),
              label: Text(l10n.colorThemeUseCustom),
            ),
          ),
          const SizedBox(height: AgoraTokens.s18),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: AgoraTokens.s10),
          Text(l10n.colorThemeSignInNote, style: noteStyle),
          if (choice.palette.id != defaultPaletteId) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: () => notifier.choose(defaultPaletteId),
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(l10n.colorThemeReset),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One palette: a two-tone disc (primary over its container, with the
/// secondary as a dot) and its name; a ring and a tick when chosen.
class _SwatchTile extends ConsumerWidget {
  final ColorScheme scheme;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SwatchTile({
    required this.scheme,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? l10n.colorThemeSelected(label) : label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        child: SizedBox(
          width: 76,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? page.onSurface : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: _PreviewDot(scheme: scheme, tick: selected),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                        color: page.onSurface,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewDot extends StatelessWidget {
  final ColorScheme scheme;
  final bool tick;

  const _PreviewDot({required this.scheme, this.tick = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 46,
      height: 46,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const <double>[0.5, 0.5],
            colors: <Color>[scheme.primary, scheme.primaryContainer],
          ),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Align(
          alignment: Alignment.bottomRight,
          child: tick
              ? Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.onPrimary, width: 1.5),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: scheme.onPrimary,
                  ),
                )
              : Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: scheme.secondary,
                    shape: BoxShape.circle,
                  ),
                ),
        ),
      ),
    );
  }
}

/// A hue slider over a rainbow track.
class _HueSlider extends StatelessWidget {
  final double hue;
  final String label;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  const _HueSlider({
    required this.hue,
    required this.label,
    required this.onChanged,
    required this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final colors = <Color>[
      for (var h = 0; h <= 360; h += 30)
        HSLColor.fromAHSL(1, h.toDouble(), 0.62, 0.45).toColor(),
    ];
    return SizedBox(
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Positioned.fill(
            left: 12,
            right: 12,
            child: Center(
              child: Container(
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  // The hue scale reads left to right in both directions.
                  gradient: LinearGradient(colors: colors),
                ),
              ),
            ),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 12,
                activeTrackColor: Colors.transparent,
                inactiveTrackColor: Colors.transparent,
                thumbColor: HSLColor.fromAHSL(1, hue, 0.62, 0.45).toColor(),
                overlayColor: Colors.black12,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 12,
                ),
              ),
              child: Slider(
                value: hue.clamp(0, 360).toDouble(),
                min: 0,
                max: 360,
                semanticFormatterCallback: (_) => label,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
