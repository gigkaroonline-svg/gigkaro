import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class FilterOption<T> {
  const FilterOption({required this.value, required this.label});

  final T value;
  final String label;
}

class FilterBar<T> extends StatelessWidget {
  const FilterBar({
    required this.options,
    required this.selected,
    required this.onSelected,
    this.wrap = false,
    super.key,
  });

  final List<FilterOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final pills = [
      for (final option in options)
        _FilterPill(
          label: option.label,
          selected: option.value == selected,
          onTap: () => onSelected(option.value),
        ),
    ];
    if (wrap) {
      return Wrap(spacing: 8, runSpacing: 8, children: pills);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var index = 0; index < pills.length; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            pills[index],
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.labelLarge;
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: text?.copyWith(
                color: selected
                    ? AppColors.primaryDark
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
