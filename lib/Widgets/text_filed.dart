import 'package:flutter/material.dart';

import 'text_styles.dart';

class MyTextfiled extends StatefulWidget {
  final String labelText;
  final dynamic color;
  final String hintText;
  final FormFieldSetter? saved;
  final ValueChanged<String>? onChanged;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final int? maxLength;
  final int? maxLines;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  final bool autofocus;
  final double? width;
  final String Function(String?)? validator;
  const MyTextfiled({
    super.key,
    required this.labelText,
    required this.hintText,
    this.saved,
    this.onChanged,
    required this.controller,
    this.keyboardType,
    this.maxLength,
    this.maxLines,
    this.focusNode,
    this.textInputAction,
    this.onFieldSubmitted,
    this.autofocus = false,
    this.width,
    this.validator,
    this.color,
  });

  @override
  State<MyTextfiled> createState() => _MyTextfiledState();
}

class _MyTextfiledState extends State<MyTextfiled> {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: widget.width ?? 550,
          child: Padding(
            padding:
                const EdgeInsets.only(top: 10, bottom: 10, left: 10, right: 10),
            child: TextFormField(
              validator: widget.validator,
              onSaved: widget.saved,
              autovalidateMode: AutovalidateMode.always,
              maxLength: widget.maxLength,
              keyboardType: widget.keyboardType,
              controller: widget.controller,
              focusNode: widget.focusNode,
              autofocus: widget.autofocus,
              textInputAction: widget.textInputAction ??
                  (widget.maxLines != null && widget.maxLines! > 1
                      ? TextInputAction.done
                      : TextInputAction.next),
              onFieldSubmitted: widget.onFieldSubmitted,
              onChanged: widget.onChanged,
              maxLines: widget.maxLines ?? 1,
              decoration: InputDecoration(
                labelText: widget.labelText,
                hintText: widget.hintText,
                errorStyle: bodySmall.copyWith(
                    color: widget.color ?? Theme.of(context).colorScheme.error),
                labelStyle: labelStyle.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7)),
                errorBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                      color:
                          widget.color ?? Theme.of(context).colorScheme.error,
                      width: 1.0),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                      color:
                          widget.color ?? Theme.of(context).colorScheme.error,
                      width: 1.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary, width: 1.0),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                      color: Theme.of(context).dividerColor, width: 1.0),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
