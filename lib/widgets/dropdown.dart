import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';

class CustomDropdownField extends StatefulWidget {
  final String name;
  final String? labelText;
  final String? hintText;
  final List<String>? options;
  final String? initialValue;
  final dynamic prefixIcon; // Can be IconData or HugeIcons constant
  final String? Function(String?)? validator;
  final void Function(String?)? onChanged;
  final bool enabled;

  const CustomDropdownField({
    Key? key,
    required this.name,
    this.labelText,
    this.hintText,
    this.options,
    this.initialValue,
    this.prefixIcon,
    this.validator,
    this.onChanged,
    this.enabled = true,
  }) : super(key: key);

  @override
  State<CustomDropdownField> createState() => _CustomDropdownFieldState();
}

class _CustomDropdownFieldState extends State<CustomDropdownField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {});
    });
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
      initialValue: widget.initialValue,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      builder: (FormFieldState<String> field) {
        // Update field value when initialValue changes
        if (widget.initialValue != null && field.value != widget.initialValue) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            field.didChange(widget.initialValue);
          });
        }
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
                child: Row(
                  children: [
                    if (widget.prefixIcon != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 12, right: 8),
                        child: _buildIcon(widget.prefixIcon, Colors.grey[700]!, 17),
                      ),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        focusNode: _focusNode,
                        value: widget.initialValue ?? field.value,
                        hint: Text(
                          widget.hintText ?? '',
                          style: GoogleFonts.manrope(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                        onChanged: widget.enabled ? (value) {
                          field.didChange(value);
                          // Trigger validation immediately for dropdown
                          Future.delayed(const Duration(milliseconds: 100), () {
                            if (mounted) {
                              field.validate();
                            }
                          });
                          if (widget.onChanged != null) {
                            widget.onChanged!(value);
                          }
                        } : null,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 0),
                        ),
                        items: widget.options?.map((String option) {
                          return DropdownMenuItem<String>(
                            value: option,
                            child: Text(
                              option,
                              style: GoogleFonts.manrope(
                                color: Colors.black87,
                                fontSize: 14,
                              ),
                            ),
                          );
                        }).toList() ?? [],
                        icon: const SizedBox.shrink(),
                        isExpanded: true,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8, right: 12),
                      child: Icon(
                        Icons.keyboard_arrow_down,
                        color: Colors.grey[700],
                        size: 20,
                      ),
                    ),
                  ],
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
