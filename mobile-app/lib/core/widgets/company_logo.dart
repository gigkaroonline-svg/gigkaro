import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../models/job.dart';
import '../theme/app_colors.dart';

/// Job company mark — prefers the API logo, falls back to initials.
class CompanyLogo extends StatelessWidget {
  const CompanyLogo({
    super.key,
    required this.job,
    this.size = 56,
    this.radius = 14,
  });

  final Job job;
  final double size;
  final double radius;

  String? get _logoUrl {
    final raw = job.companyLogo?.trim();
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final base = AppConstants.defaultApiBaseUrl.replaceFirst(
      RegExp(r'/api/?$'),
      '',
    );
    return '$base${raw.startsWith('/') ? raw : '/$raw'}';
  }

  @override
  Widget build(BuildContext context) {
    final url = _logoUrl;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: url == null
            ? _InitialsMark(job: job, size: size)
            : Image.network(
                url,
                fit: BoxFit.cover,
                width: size,
                height: size,
                errorBuilder: (_, __, ___) =>
                    _InitialsMark(job: job, size: size),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return ColoredBox(
                    color: job.logoBg.withValues(alpha: 0.15),
                    child: Center(
                      child: SizedBox(
                        width: size * 0.28,
                        height: size * 0.28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: job.logoBg,
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _InitialsMark extends StatelessWidget {
  const _InitialsMark({required this.job, required this.size});

  final Job job;
  final double size;

  @override
  Widget build(BuildContext context) {
    final raw = job.initials.trim().toUpperCase();
    final letters = raw.isEmpty
        ? '?'
        : raw.substring(0, raw.length >= 2 ? 2 : 1);

    return ColoredBox(
      color: job.logoBg,
      child: Center(
        child: Text(
          letters,
          style: TextStyle(
            color: job.logoFg,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.32,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Soft light-blue plate behind logos (matches jobs list design).
abstract final class CompanyLogoPlate {
  static Widget wrap({
    required Widget child,
    double size = 64,
    double radius = 16,
  }) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: child,
    );
  }
}
