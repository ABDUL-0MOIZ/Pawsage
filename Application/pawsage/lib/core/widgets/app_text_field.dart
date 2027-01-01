import 'package:flutter/material.dart';

class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.prefixIcon,
    this.suffix,
    this.labelTrailing,
    this.isPassword = false,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.autofillHints,
    this.enabled = true,
    this.maxLines = 1,
    this.helperText,
    this.iconAtEnd = false,
  });

  final String label;
  final String? hint;
  final String? helperText;
  final TextEditingController? controller;
  final IconData? prefixIcon;
  final Widget? suffix;
  final Widget? labelTrailing;
  final bool isPassword;
  final bool iconAtEnd;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final int maxLines;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  bool _obscure = true;

  static const green = Color(0xFF145643);
  static const textColor = Color(0xFF263B32);
  static const grey = Color(0xFF87928C);

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color),
  );

  @override
  Widget build(BuildContext context) {
    final fieldIcon = widget.prefixIcon == null
        ? null
        : Icon(widget.prefixIcon, size: 17, color: grey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            if (widget.labelTrailing != null) widget.labelTrailing!,
          ],
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: widget.isPassword && _obscure,
          enableSuggestions: !widget.isPassword,
          autocorrect: !widget.isPassword,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          autofillHints: widget.autofillHints,
          validator: widget.validator,
          onChanged: widget.onChanged,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          style: const TextStyle(fontSize: 12, color: textColor),
          decoration: InputDecoration(
            hintText: widget.hint ?? widget.helperText,
            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF9AA39D)),
            filled: true,
            fillColor: Colors.white,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 15,
            ),
            prefixIcon: widget.iconAtEnd ? null : fieldIcon,
            prefixIconConstraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 40,
            ),
            suffixIcon: widget.isPassword
                ? IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 17,
                color: grey,
              ),
            )
                : widget.suffix ?? (widget.iconAtEnd ? fieldIcon : null),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 40,
            ),
            border: _border(const Color(0xFFECEFEB)),
            enabledBorder: _border(const Color(0xFFECEFEB)),
            focusedBorder: _border(green),
            errorBorder: _border(const Color(0xFFD9958C)),
            focusedErrorBorder: _border(const Color(0xFFD9958C)),
            errorStyle: const TextStyle(fontSize: 10, color: Color(0xFF9B2C1F)),
            errorMaxLines: 2,
          ),
        ),
      ],
    );
  }
}
