import 'package:myagoraz/Widgets/text_filed.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';

import '../../helpers/text_normalizer.dart';

class CheckFrom extends StatefulWidget {
  const CheckFrom({super.key});

  @override
  State<CheckFrom> createState() => _CheckFromState();
}

final TextEditingController addrees = TextEditingController();
final TextEditingController phone = TextEditingController();
final TextEditingController name = TextEditingController();

class _CheckFromState extends State<CheckFrom> {
  @override
  Widget build(BuildContext context) {
    return KeyboardVisibilityBuilder(
      builder: (context, isKeyboardVisible) {
        return Column(
          children: <Widget>[
            MyTextfiled(
                labelText: 'addrees',
                hintText: 'Addrees',
                controller: addrees,
                onChanged: (value) {
                  final normalizedAddress =
                      TextNormalizer.normalizeForStorage(value);
                  addrees.text = normalizedAddress;
                }),
            MyTextfiled(
                labelText: 'name',
                hintText: 'name',
                controller: name,
                onChanged: (value) {
                  final normalizedName =
                      TextNormalizer.normalizeForStorage(value);
                  name.text = normalizedName;
                }),
            MyTextfiled(
                labelText: 'phone',
                hintText: 'phone',
                controller: phone,
                onChanged: (value) {
                  // Phone numbers don't need title case normalization
                  phone.text = value;
                }),
          ],
        );
      },
    );
  }
}
