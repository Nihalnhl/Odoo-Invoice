import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';

class CustomTextField extends StatefulWidget {
  final TextEditingController? controller;
  final String name;
  final String? labelText;
  final String? hintText;
  final String? initialValue;
  final dynamic prefixIcon; // Can be IconData or HugeIcons constant
  final dynamic suffixIcon; // Can be IconData or HugeIcons constant
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final void Function(String?)? onChanged;
  final void Function()? onSuffixIconPressed;
  final bool enabled;
  final int maxLines;
  final TextInputAction textInputAction;

  const CustomTextField({
    Key? key,
    this.controller,
    required this.name,
    this.labelText,
    this.hintText,
    this.initialValue,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.onChanged,
    this.onSuffixIconPressed,
    this.enabled = true,
    this.maxLines = 1,
    this.textInputAction = TextInputAction.next,
  }) : super(key: key);

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _isObscured = true;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {});
    });
    if (widget.controller != null) {
      widget.controller!.addListener(() {
        setState(() {});
      });
      // Set initial value if provided and controller is empty
      if (widget.initialValue != null && widget.controller!.text.isEmpty) {
        widget.controller!.text = widget.initialValue!;
      }
    }
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (FormFieldState<String> field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 10,right: 10),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: _focusNode.hasFocus
                      ? Border.all(color: Colors.white, width: 2)
                      : field.hasError
                          ? Border.all(color: Colors.red, width: 1)
                          : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      if (widget.prefixIcon != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, right: 8),
                          child: _buildIcon(widget.prefixIcon, Colors.grey[700]!, 17),
                        ),
                      Expanded(
                        child: TextFormField(
                          controller: widget.controller,
                          initialValue: widget.controller == null ? widget.initialValue : null,
                          focusNode: _focusNode,
                          decoration: InputDecoration(
                            hintText: widget.hintText,
                            hintStyle: GoogleFonts.manrope(
                              fontSize: 14,
                              color: Colors.grey[500],
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            contentPadding: EdgeInsets.only(
                              top: 16,
                              bottom: 16,
                              left: 0,
                              right: widget.suffixIcon != null ? 0 : 16,
                            ),
                          ),
                          obscureText: widget.obscureText ? _isObscured : false,
                          keyboardType: widget.keyboardType,
                          onChanged: (value) {
                            field.didChange(value);
                            // Trigger validation after user stops typing
                            Future.delayed(const Duration(milliseconds: 500), () {
                              if (mounted && field.value == value) {
                                field.validate();
                              }
                            });
                            if (widget.onChanged != null) {
                              widget.onChanged!(value);
                            }
                          },
                          enabled: widget.enabled,
                          maxLines: widget.maxLines,
                        ),
                      ),
                      if (widget.suffixIcon != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8, right: 12),
                          child: widget.obscureText
                              ? IconButton(
                                  icon: _buildIcon(
                                    _isObscured ? HugeIcons.strokeRoundedView : HugeIcons.strokeRoundedViewOff,
                                    Colors.grey[700]!,
                                    20,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _isObscured = !_isObscured;
                                    });
                                  },
                                )
                              : widget.onSuffixIconPressed != null
                                  ? IconButton(
                                      icon: _buildIcon(widget.suffixIcon, Colors.grey[700]!, 20),
                                      onPressed: widget.onSuffixIconPressed,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    )
                                  : _buildIcon(widget.suffixIcon, Colors.grey[700]!, 20),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            if (field.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: Text(
                  field.errorText!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildIcon(dynamic icon, Color color, double size) {
    if (icon is IconData) {
      return Icon(
        icon,
        color: color,
        size: size,

      );
    } else {
      // HugeIcons constant - force smaller size
      return Transform.scale(
        scale: size / 24.0, // HugeIcons default size is 24
        child: HugeIcon(
          icon: icon,
          color: color,
          size: 24,
        ),
      );
    }
  }
}