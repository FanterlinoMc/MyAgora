import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../core/constants/store_categories.dart';
import '../helpers/change_notifiiers.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';
import '../systems/providers.dart';
import '../ui/pages/explore/category_theme.dart';
import 'text_styles.dart';

/// The store-owner's category chooser, as the non-onboarding composition of
/// `add_business_from.dart` draws it. (The onboarding composition uses its own
/// grouped chooser; this is the dashboard's control and its layout is
/// deliberately unchanged.)
///
/// What changed here is only what the reader sees. The value written to
/// `selectedCategoryProvider` and `StoreManager.changeCategorise` is still the
/// English token from `store_categories.dart` — every store query and the
/// ranking board's category filter compare against those exact strings — while
/// the item's *label* now goes through [localizedCategoryTitle], so an
/// Arabic-speaking owner is not picking from a list of English names. In
/// English the labels are byte-identical to what shipped.
class DropDown extends ConsumerStatefulWidget {
  const DropDown({super.key});

  @override
  ConsumerState<DropDown> createState() => _DropDownState();
}

class _DropDownState extends ConsumerState<DropDown> {
  bool _isFocused = false;
  final FocusNode _focusNode = FocusNode();

  // Combine all categories for the dropdown
  late final List<String> _allCategories = [
    ...deliverableCategories,
    ...inStoreCategories,
  ]..sort(); // Sort alphabetically for better UX

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final store = ref.watch(storeNotifer);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ref.l((l) => l.storeSetupCategoryLabel),
            style: labelMedium.copyWith(
              fontWeight: FontWeight.w700,
              color:
                  _isFocused ? cs.primary : cs.onSurface.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            focusNode: _focusNode,
            value: (selectedCategory != null &&
                    _allCategories.contains(selectedCategory))
                ? selectedCategory
                : null,
            style: bodyLarge.copyWith(
                fontWeight: FontWeight.w600, color: cs.onSurface),
            dropdownColor: cs.surfaceContainer,
            icon: Icon(Icons.arrow_drop_down_rounded, color: cs.primary),
            decoration: InputDecoration(
              hintText: ref.l((l) => l.storeSetupCategoryPick),
              hintStyle: bodyMedium.copyWith(
                  color: cs.onSurface.withOpacity(0.3)),
              prefixIcon: Icon(
                Icons.category_rounded,
                size: 20,
                color: _isFocused
                    ? cs.primary
                    : cs.onSurface.withOpacity(0.4),
              ),
              filled: true,
              fillColor: _isFocused
                  ? cs.primary.withOpacity(0.03)
                  : cs.surfaceVariant.withOpacity(0.2),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: cs.outlineVariant.withOpacity(0.3),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.primary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: cs.error.withOpacity(0.5)),
              ),
            ),
            menuMaxHeight: 400,
            borderRadius: BorderRadius.circular(16),
            items: _allCategories.map((String value) {
              return DropdownMenuItem<String>(
                // The value stays the stored English token; only the label is
                // translated.
                value: value,
                child: Text(localizedCategoryTitle(l10n, value)),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                ref.read(selectedCategoryProvider.notifier).state = newValue;
                store.changeCategorise(newValue);
              }
            },
          ),
        ],
      ),
    );
  }
}

class MapListOption extends StatefulWidget {
  const MapListOption({super.key});

  @override
  _MapListOption createState() => _MapListOption();
}

class _MapListOption extends State<MapListOption> {
  dynamic selectedCateroy;

  // Use centralized category constants
  late final List<String> _allCategories = [
    ...deliverableCategories,
    ...inStoreCategories,
  ]..sort();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      return Consumer(
        builder: (context, ref, child) {
          final selectedCategory = ref.watch(selectedCategoryProvider);
          return AnimationLimiter(
            child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _allCategories.length + 1,
                itemBuilder: (BuildContext context, int index) {
                  final String label =
                      index == 0 ? 'All' : _allCategories[index - 1];
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: (selectedCateroy == null && label == 'All') ||
                          selectedCateroy == label,
                      onSelected: (bool value) {
                        setState(() {
                          selectedCateroy =
                              value ? (label == 'All' ? null : label) : null;
                        });
                        ref.read(selectedCategoryProvider.notifier).state =
                            selectedCateroy as String?;
                      },
                      selectedColor:
                          Theme.of(context).colorScheme.primaryContainer,
                      labelStyle: TextStyle(
                        color: (selectedCateroy == null && label == 'All') ||
                                selectedCateroy == label
                            ? Theme.of(context).colorScheme.onPrimaryContainer
                            : Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                      side: BorderSide(
                          color: Theme.of(context)
                              .dividerColor
                              .withOpacity(0.2)),
                    ),
                  );
                }),
          );
        },
      );
    });
  }
}
