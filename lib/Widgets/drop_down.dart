import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

import '../helpers/change_notifiiers.dart';
import '../helpers/streams_providers.dart';
import 'text_styles.dart';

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
    'Food',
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
    'الطعام',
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
          final theme = Theme.of(context);
          final cs = theme.colorScheme;
          return Container(
            width: constraints.maxWidth,
            height: 50,
            decoration: BoxDecoration(
              border: Border.all(color: theme.dividerColor),
            ),
            child: Align(
              child: DropdownButton(
                //    dropdownColor: appBarColor,
                underline: const SizedBox(),
                isExpanded: true,
                style: TextStyle(
                  color: theme.textTheme.bodyLarge?.color,
                  fontSize: 20,
                ),
                items: _categoirseListEn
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
                    selectedCateroy = selectedCate;
                    store.changeCategorise(selectedCateroy);
                    router.chanageRouterId(selectedCateroy);
                    router.chanagesubRouterId(selectedCateroy);
                    router.routeSates();
                  });
                },
                value: selectedCateroy,
                hint: Center(
                    child: Text(
                  'Selcet a Category',
                  style: TextStyle(color: theme.hintColor),
                )),
              ),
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
    'Food',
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
    'الطعام',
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
          return AnimationLimiter(
            child: ListView.builder(
                // physics: NeverScrollableScrollPhysics(),
                scrollDirection: Axis.horizontal,
                itemCount: _categoirseListEn.length,
                itemBuilder: (BuildContext context, int index) {
                  return Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: FilterChip(
                      label: Text(
                        _categoirseListEn[index],
                        //style: const TextStyle(fontSize: 17),
                      ),
                      onSelected: (bool value) {
                        router.chanageRandomMap(_categoirseListEn[index]);
                        router.routeSates();
                        ref.refresh(storeMap).isRefreshing;
                      },
                      side:
                          BorderSide(color: accentColor.withValues(alpha: 0.2)),
                    ),
                  );
                }),
          );
        },
      );
    });
  }
}
