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
  final IconData? prefixIcon;
  final Iterable<String>? autofillHints;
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
    this.prefixIcon,
    this.autofillHints,
  });

  @override
  State<MyTextfiled> createState() => _MyTextfiledState();
}

class _MyTextfiledState extends State<MyTextfiled> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: widget.width ?? 550,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.labelText,
                  style: labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  validator: widget.validator,
                  onSaved: widget.saved,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  maxLength: widget.maxLength,
                  keyboardType: widget.keyboardType,
                  controller: widget.controller,
                  focusNode: widget.focusNode,
                  autofocus: widget.autofocus,
                  autofillHints: widget.autofillHints,
                  textInputAction: widget.textInputAction ??
                      (widget.maxLines != null && widget.maxLines! > 1
                          ? TextInputAction.done
                          : TextInputAction.next),
                  onFieldSubmitted: widget.onFieldSubmitted,
                  onChanged: widget.onChanged,
                  maxLines: widget.maxLines ?? 1,
                  style: bodyLarge.copyWith(
                      fontWeight: FontWeight.w600, color: cs.onSurface),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: bodyMedium.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.3)),
                    prefixIcon: widget.prefixIcon != null
                        ? Icon(widget.prefixIcon,
                            size: 20,
                            color: cs.onSurface.withValues(alpha: 0.5))
                        : null,
                    filled: true,
                    fillColor: cs.surfaceVariant.withValues(alpha: 0.2),
                    counterText: "", // Hide character counter for cleaner look
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    errorStyle: bodySmall.copyWith(color: cs.error),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: cs.outlineVariant.withValues(alpha: 0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: cs.primary, width: 2),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: cs.error),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
