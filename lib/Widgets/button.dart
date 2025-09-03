import 'package:flutter/material.dart';

import 'card.dart';

class CloudButton extends StatelessWidget {
  final String name;
  final VoidCallback? onPressed;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool isPrimary;

  const CloudButton({
    super.key,
    required this.name,
    required this.onPressed,
    this.width,
    this.height,
    this.margin,
    this.padding,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(right: 5, left: 5),
      child: CloudCard(
        child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor:
                  isPrimary ? colorScheme.primary : colorScheme.surface,
              foregroundColor:
                  isPrimary ? colorScheme.onPrimary : colorScheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 32),
              shape: RoundedRectangleBorder(
                borderRadius: borderRadius ?? BorderRadius.circular(0),
                side: isPrimary
                    ? BorderSide.none
                    : BorderSide(
                        color: colorScheme.primary.withValues(alpha: 0.25),
                        width: 2),
              ),
              elevation: isPrimary ? 2 : 0,
            ),
            onPressed: onPressed,
            child: Text(name)),
        // child: ElevatedButton(
        // onPressed: onPressed,
        // style: ElevatedButton.styleFrom(
        // backgroundColor:
        // isPrimary ? colorScheme.primary : colorScheme.surface,
        // foregroundColor:
        // isPrimary ? colorScheme.onPrimary : colorScheme.primary,
        // padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 32),
        // shape: RoundedRectangleBorder(
        // borderRadius: BorderRadius.circular(30),
        // side: isPrimary
        // ? BorderSide.none
        // : BorderSide(
        // color: colorScheme.primary.withValues(alpha: 0.25),
        // width: 2,
        // ),
        // ),
        // elevation: isPrimary ? 2 : 0,
        // shadowColor: colorScheme.primary.withValues(alpha: 0.2),
        // ),
        // child: Text(name,
        // style: theme.textTheme.labelLarge?.copyWith(
        // fontWeight: FontWeight.bold,
        // )),
        // ),
      ),
    );
  }
}







































// class CloudButtonTow extends StatelessWidget {
  // final Widget? name;
  // final VoidCallback? onPressed;
  // final double? elevation;
//
  // const CloudButtonTow({
    // super.key,
    // required this.name,
    // required this.onPressed,
    // this.elevation,
  // });
  // @override
  // Widget build(BuildContext context) {
    // return Padding(
      // padding: const EdgeInsets.all(8.0),
      // child: Container(
        // height:
            // ResponsiveValue(context, defaultValue: 50.0, conditionalValues: [
          // const Condition.smallerThan(name: TABLET, value: bottonH),
          // const Condition.smallerThan(name: DESKTOP, value: bottonHT),
        // ]).value,
        // width:
            // ResponsiveValue(context, defaultValue: 200.0, conditionalValues: [
          // const Condition.smallerThan(
            // name: TABLET,
            // value: bottonW,
          // ),
        // ]).value,
        // decoration: BoxDecoration(
          // borderRadius: BorderRadius.circular(10.0),
        ///  color: appBarColor,
        // ),
        // child: ElevatedButton(
        //    splashColor: Colors.white,
          //  elevation: elevation,
            // onPressed: onPressed,
            // child: name),
      // ),
    // );
  // }
// }
//







