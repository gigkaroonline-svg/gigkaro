import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_card.dart';
import 'status_chip.dart';

class CandidateCard extends StatelessWidget {
  const CandidateCard({
    required this.name,
    required this.phone,
    required this.meta,
    required this.chipLabel,
    this.chipTone = StatusTone.info,
    this.onTap,
    this.onCall,
    this.callLabel = 'Call',
    super.key,
  });

  final String name;
  final String phone;
  final String meta;
  final String chipLabel;
  final StatusTone chipTone;
  final VoidCallback? onTap;
  final VoidCallback? onCall;
  final String callLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            phone,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(meta, style: text.bodySmall),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(label: chipLabel, tone: chipTone),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onCall,
              icon: const Icon(Icons.phone_outlined, size: 18),
              label: Text(callLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class AvatarInitials extends StatelessWidget {
  const AvatarInitials({required this.initials, this.size = 40, super.key});

  final String initials;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: AppColors.primaryDark,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
