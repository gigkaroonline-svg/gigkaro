import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class DialPad extends StatelessWidget {
  const DialPad({
    required this.onDigit,
    this.bottomLeft,
    this.bottomRight,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final Widget? bottomLeft;
  final Widget? bottomRight;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final row in _rows) ...[
          Row(
            children: [
              for (var index = 0; index < row.length; index++) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(
                  child: _DigitKey(
                    label: row[index],
                    onTap: () => onDigit(row[index]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: Center(child: bottomLeft ?? const SizedBox.shrink()),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DigitKey(label: '0', onTap: () => onDigit('0')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Center(child: bottomRight ?? const SizedBox.shrink()),
            ),
          ],
        ),
      ],
    );
  }
}

class TonePad extends StatelessWidget {
  const TonePad({required this.onKey, super.key});

  final ValueChanged<String> onKey;

  static const _keys = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '*',
    '0',
    '#',
  ];

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.7,
      children: [
        for (final key in _keys) _DigitKey(label: key, onTap: () => onKey(key)),
      ],
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Center(
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                fontSize: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
