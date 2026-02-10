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
  final String? Function(String?)? validator;
  final IconData? prefixIcon;
  final Iterable<String>? autofillHints;
  final String? helperText; // Persistent guidance
  final bool isValid; // To show "Looks good" state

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
    this.helperText,
    this.isValid = false,
  });

  @override
  State<MyTextfiled> createState() => _MyTextfiledState();
}

class _MyTextfiledState extends State<MyTextfiled> {
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode?.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    setState(() {
      _isFocused = widget.focusNode?.hasFocus ?? false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: widget.width ?? 550,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.labelText,
                      style: labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: _isFocused
                            ? cs.primary
                            : cs.onSurface.withOpacity(0.8),
                      ),
                    ),
                    const Spacer(),
                    if (widget.isValid)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: cs.secondary),
                            const SizedBox(width: 4),
                            Text(
                              "Looking good",
                              style: bodySmall.copyWith(
                                  color: cs.secondary, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                  ],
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
                        color: cs.onSurface.withOpacity(0.3)),
                    prefixIcon: widget.prefixIcon != null
                        ? AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            child: Icon(widget.prefixIcon,
                                size: 20,
                                color: _isFocused
                                    ? cs.primary
                                    : cs.onSurface.withOpacity(0.4)),
                          )
                        : null,
                    filled: true,
                    fillColor: _isFocused
                        ? cs.primary.withOpacity(0.03)
                        : cs.surfaceVariant.withOpacity(0.2),
                    counterText: "",
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    helperText: widget.helperText,
                    helperStyle: bodySmall.copyWith(
                        color: cs.onSurface.withOpacity(0.5)),
                    errorStyle: bodySmall.copyWith(
                      color: cs.error.withOpacity(0.8),
                      fontWeight: FontWeight.w500,
                    ),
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
                      borderSide:
                          BorderSide(color: cs.error.withOpacity(0.5)),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: cs.error, width: 2),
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
