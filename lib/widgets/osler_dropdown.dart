import 'package:flutter/material.dart';
import 'package:doctro/theme/ayureze_theme.dart';

class OslerDropdown extends StatelessWidget {
  final String label;
  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;
  final IconData? prefixIcon;

  /// What each item shows, when that differs from the value sent (e.g. a
  /// translated "Male" for the stored "male").
  final String Function(String item)? itemLabel;

  const OslerDropdown({
    super.key,
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.prefixIcon,
    this.itemLabel,
  });

  @override
  Widget build(BuildContext context) {
    final String? safeValue =
        (value != null && items.contains(value)) ? value : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            label,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AyurezeTheme.textPrimary),
          ),
          const SizedBox(height: 8),
        ],
        DropdownButtonFormField<String>(
          value: safeValue,
          hint: Text(hint, style: TextStyle(color: AyurezeTheme.textSecondary)),
          // Fill and borders come from inputDecorationTheme.
          decoration: InputDecoration(
            prefixIcon: prefixIcon != null
                ? Icon(prefixIcon, size: 20, color: AyurezeTheme.textSecondary)
                : null,
          ),
          icon: const Icon(Icons.expand_more_rounded, size: 22),
          borderRadius: BorderRadius.circular(18),
          dropdownColor: AyurezeTheme.lightSurface,
          items: items
              .map((String item) => DropdownMenuItem(
                  value: item, child: Text(itemLabel?.call(item) ?? item)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }
}
