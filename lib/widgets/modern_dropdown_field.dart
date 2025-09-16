import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ModernDropdownField<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String? hint;
  final bool required;

  const ModernDropdownField({
    super.key,
    required this.label,
    required this.icon,
    this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.required = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top caption label
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.8),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: theme.brightness == Brightness.dark
                ? cs.surfaceVariant.withOpacity(0.3)
                : cs.surfaceVariant.withOpacity(0.6),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: theme.dividerColor,
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: cs.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: cs.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<T>(
                  value: value,
                  items: items,
                  onChanged: onChanged,

                  decoration: InputDecoration(
                    hintText: hint ?? 'Select $label',
                    hintStyle: GoogleFonts.manrope(fontSize: 14),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  validator: required
                      ? (value) {
                          if (value == null) {
                            return 'Please select $label';
                          }
                          return null;
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
