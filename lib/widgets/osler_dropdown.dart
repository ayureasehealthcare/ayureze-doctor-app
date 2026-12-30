import 'package:flutter/material.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/theme/ayureze_theme.dart';

/// The item a stored value stands for, or null when there is none.
///
/// Doctors who signed up in the app have gender "male", while the
/// registration form lists "Male"; a [DropdownButton] whose value matches
/// no item fails an assertion (a red / grey screen). So match ignoring
/// case, and show the hint for anything else.
String? matchingDropdownItem(List<String> items, String? value) {
  if (value == null) return null;
  if (items.contains(value)) return value;
  final wanted = value.trim().toLowerCase();
  for (final item in items) {
    if (item.toLowerCase() == wanted) return item;
  }
  return null;
}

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
    final String? safeValue = matchingDropdownItem(items, value);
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
          // The hint as the text fields' hints (it was drawn in the bold
          // value style, and wrapped and clipped at large text).
          hint: Text(hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (Theme.of(context).inputDecorationTheme.hintStyle ??
                      TextStyle(color: AyurezeTheme.textSecondary))
                  .copyWith(fontWeight: FontWeight.w400)),
          // Fill and borders come from inputDecorationTheme.
          decoration: InputDecoration(
            prefixIcon: prefixIcon != null
                ? AppIcon(prefixIcon,
                    size: 20, color: AyurezeTheme.textSecondary)
                : null,
          ),
          // Long values (or large text) shorten with an ellipsis instead
          // of running past the arrow.
          isExpanded: true,
          icon: const AppIcon(AppIcons.expandMore, size: 22),
          borderRadius: BorderRadius.circular(18),
          dropdownColor: AyurezeTheme.lightSurface,
          items: items
              .map((String item) => DropdownMenuItem(
                  value: item,
                  child: Text(itemLabel?.call(item) ?? item,
                      maxLines: 1, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: onChanged,
          validator: validator,
        ),
      ],
    );
  }
}
