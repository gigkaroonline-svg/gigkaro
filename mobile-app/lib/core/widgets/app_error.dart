import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Default lifetime for bottom toasts — short enough to get out of the way.
const Duration kAppSnackBarDuration = Duration(seconds: 2);

/// Floating toast that auto-dismisses; no OK tap required.
void showAppSnackBar(
  BuildContext context,
  String message, {
  Duration duration = kAppSnackBarDuration,
  SnackBarAction? action,
}) {
  if (!context.mounted) return;

  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        backgroundColor: AppColors.foreground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: duration,
        content: Text(
          message,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
        ),
        action: action,
      ),
    );
}

/// Shows a floating error without replacing the current page.
void showAppError(BuildContext context, Object error, {String? message}) {
  showAppSnackBar(context, message ?? _messageFor(error));
}

String _messageFor(Object error) {
  final raw = error.toString().toLowerCase();
  if (raw.contains('socket') ||
      raw.contains('network') ||
      raw.contains('failed host lookup') ||
      raw.contains('connection')) {
    return 'No internet connection. Check your network and try again.';
  }
  if (raw.contains('timeout')) {
    return 'Request timed out. Please try again.';
  }
  if (raw.contains('format') || raw.contains('type')) {
    return 'Something looked off in the data. Please try again.';
  }
  return 'Something went wrong. Please try again.';
}

/// Compact inline banner — keeps the page layout intact.
class InlineErrorBanner extends StatefulWidget {
  const InlineErrorBanner({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  State<InlineErrorBanner> createState() => _InlineErrorBannerState();
}

class _InlineErrorBannerState extends State<InlineErrorBanner> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: const Color(0xFFFFF4F4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFF0D0D0)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: Color(0xFFBC5B60),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.message,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  height: 1.4,
                  color: const Color(0xFF8A4548),
                ),
              ),
            ),
            if (widget.onRetry != null)
              TextButton(
                onPressed: widget.onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'Retry',
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
