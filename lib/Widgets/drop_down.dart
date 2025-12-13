import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../helpers/change_notifiiers.dart';
import '../helpers/streams_providers.dart';

class DropDown extends StatefulWidget {
  const DropDown({super.key});

  @override
  _DropDownState createState() => _DropDownState();
}

class _DropDownState extends State<DropDown> {
  dynamic selectedCateroy;
  final List<dynamic> _categoirseListEn = [
    'Active Life ',
    'Art & Entertainment',
    'Beauty & Spa',
    'Cinema',
    'Event Planning & Services',
    'Coffee Shops',
    'Fashion',
    'Health & Medical',
    'Home Services',
    'Hoteles & Travel',
    'Local & Flavor',
    'Pets',
    'shopping',
    'Tech Stores',
  ];
  final List<dynamic> _categoirseListAr = [
    'حياة نشطة',
    'الفن والترفيه',
    'الجمال والمنتجعات الصحية',
    'السينما',
    'تنظيم الفعاليات والخدمات',
    'مقهى ',
    'الموضة',
    'الصحة والطب',
    'الخدمات المنزلية',
    'الفنادق والسفر',
    'المأكولات المحلية والنكهات',
    'الحيوانات الأليفة',
    'التسوق',
    'متاجر التكنولوجيا',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      //  final deviceLanguage = ui.PlatformDispatcher.instance.locale.languageCode;
      // final listLan =
      // deviceLanguage == 'en' ? _categoirseListEn : _categoirseListAr;
      return Consumer(
        builder: (context, ref, child) {
          final store = ref.watch(storeNotifer);
          final router = ref.read(cacheState);
          final selectedCategory = ref.watch(selectedCategoryProvider);
          final theme = Theme.of(context);
          final cs = theme.colorScheme;
          // Build a list that includes an "All" option at the top
          final List<dynamic> allCategories = ['All', ..._categoirseListEn];
          return Container(
            width: constraints.maxWidth,
            height: 50,
            decoration: BoxDecoration(
              border: Border.all(color: theme.dividerColor),
            ),
            child: Align(
              child: DropdownButtonHideUnderline(
                  child: DropdownButton(
                //    dropdownColor: appBarColor,
                isExpanded: true,
                style: TextStyle(
                  color: theme.textTheme.bodyLarge?.color,
                  fontSize: 20,
                ),
                items: allCategories
                    .map(
                      (value) => DropdownMenuItem(
                        //   alignment: AlignmentDirectional.,
                        value: value,
                        //   alignment: AlignmentDirectional.,
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(value),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (selectedCate) {
                  setState(() {
                    if (selectedCate == 'All') {
                      selectedCateroy = null;
                      ref.read(selectedCategoryProvider.notifier).state = null;
                    } else {
                      selectedCateroy = selectedCate;
                      ref.read(selectedCategoryProvider.notifier).state =
                          selectedCateroy as String?;
                      store.changeCategorise(selectedCateroy);
                    }
                    // No manual refresh; let list consumer react
                  });
                },
                value: selectedCateroy ?? 'All',
                hint: Center(
                    child: Text(
                  'Selcet a Category',
                  style: TextStyle(color: theme.hintColor),
                )),
              )),
            ),
          );
        },
      );
    });
  }
}

class MapListOption extends StatefulWidget {
  // final Function onPrees;
  const MapListOption({
    super.key,
    //  this.onPrees,
  });

  @override
  _MapListOption createState() => _MapListOption();
}

class _MapListOption extends State<MapListOption> {
  dynamic selectedCateroy;
  final List<dynamic> _categoirseListEn = [
    'Active Life ',
    'Art & Entertainment',
    'Beauty & Spa',
    'Cinema',
    'Event Planning & Services',
    'Coffee Shops',
    'Fashion',
    'Health & Medical',
    'Home Services',
    'Hoteles & Travel',
    'Local & Flavor',
    'Pets',
    'shopping',
    'Tech Stores',
  ];
  final List<dynamic> _categoirseListAr = [
    'حياة نشطة',
    'الفن والترفيه',
    'الجمال والمنتجعات الصحية',
    'السينما',
    'تنظيم الفعاليات والخدمات',
    'مقهى ',
    'الموضة',
    'الصحة والطب',
    'الخدمات المنزلية',
    'الفنادق والسفر',
    'المأكولات المحلية والنكهات',
    'الحيوانات الأليفة',
    'التسوق',
    'متاجر التكنولوجيا',
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      return Consumer(
        builder: (context, ref, child) {
          // final deviceLanguage =
          // ui.PlatformDispatcher.instance.locale.languageCode;
          // final listLan =
          // deviceLanguage == 'en' ? _categoirseListEn : _categoirseListAr;
          //    final store = ref.watch(storeNotifer);
          final router = ref.read(cacheState);
          final selectedCategory = ref.watch(selectedCategoryProvider);
          return AnimationLimiter(
            child: ListView.builder(
                // physics: NeverScrollableScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: _categoirseListEn.length + 1,
                itemBuilder: (BuildContext context, int index) {
                  final String label =
                      index == 0 ? 'All' : _categoirseListEn[index - 1];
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
                        // No router calls or refreshes here; only list updates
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
                              .withValues(alpha: 0.2)),
                    ),
                  );
                }),
          );
        },
      );
    });
  }
}
