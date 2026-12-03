import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'gigkaro_logo.dart';

/// Professional empty / network-failure surface with retry.
class NetworkErrorView extends StatefulWidget {
  const NetworkErrorView({
    super.key,
    required this.onRetry,
    this.title = 'You’re offline',
    this.message =
        'Check your internet connection, then tap Try again.',
    this.showLogo = true,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.embedded = false,
    this.showLocalRetryProgress = true,
  });

  final Future<void> Function() onRetry;
  final String title;
  final String message;
  final bool showLogo;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  /// When true, skips the outer [Scaffold] so it can sit inside a tab body.
  final bool embedded;

  /// When false, taps call [onRetry] immediately and leave loading UI to the parent
  /// (e.g. Jobs keeps filters/sort and shows list skeletons).
  final bool showLocalRetryProgress;

  @override
  State<NetworkErrorView> createState() => _NetworkErrorViewState();
}

class _NetworkErrorViewState extends State<NetworkErrorView> {
  @override
  Widget build(BuildContext context) {
    final content = _NetworkErrorBody(
      onRetry: widget.onRetry,
      title: widget.title,
      message: widget.message,
      showLogo: widget.showLogo && !widget.embedded,
      secondaryActionLabel: widget.secondaryActionLabel,
      onSecondaryAction: widget.onSecondaryAction,
      compact: widget.embedded,
      showLocalRetryProgress: widget.showLocalRetryProgress,
    );

    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: content),
    );
  }
}

class _NetworkErrorBody extends StatefulWidget {
  const _NetworkErrorBody({
    required this.onRetry,
    required this.title,
    required this.message,
    required this.showLogo,
    required this.compact,
    required this.showLocalRetryProgress,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final Future<void> Function() onRetry;
  final String title;
  final String message;
  final bool showLogo;
  final bool compact;
  final bool showLocalRetryProgress;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  State<_NetworkErrorBody> createState() => _NetworkErrorBodyState();
}

class _NetworkErrorBodyState extends State<_NetworkErrorBody> {
  static const _retryHold = Duration(seconds: 2);

  bool _retrying = false;

  Future<void> _handleRetry() async {
    if (_retrying) return;
    if (!widget.showLocalRetryProgress) {
      try {
        await widget.onRetry();
      } catch (_) {
        // Parent owns loading / offline UI.
      }
      return;
    }

    setState(() => _retrying = true);
    final started = DateTime.now();
    try {
      await widget.onRetry();
    } catch (_) {
      // Parent surfaces the offline state again after the hold.
    }
    final remaining = _retryHold - DateTime.now().difference(started);
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = _retrying ? 'Retrying…' : widget.title;
    final message = _retrying
        ? 'Checking your internet connection.'
        : widget.message;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 24 : 28),
      child: Column(
        children: [
          if (widget.showLogo) ...[
            const SizedBox(height: 28),
            const Align(
              alignment: Alignment.centerLeft,
              child: GigKaroLogo(fontSize: 28),
            ),
          ],
          if (widget.compact) const Spacer(flex: 1) else const Spacer(),
          Container(
            width: widget.compact ? 64 : 72,
            height: widget.compact ? 64 : 72,
            decoration: BoxDecoration(
              color: AppColors.primarySubtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFDCE7F7)),
            ),
            child: _retrying
                ? Padding(
                    padding: EdgeInsets.all(widget.compact ? 18 : 20),
                    child: const CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Icon(
                    Icons.wifi_off_rounded,
                    size: widget.compact ? 28 : 32,
                    color: AppColors.primary,
                  ),
          ),
          SizedBox(height: widget.compact ? 20 : 28),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: widget.compact ? 20 : 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.65,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: widget.compact ? 22 : 28),
          FilledButton(
            onPressed: _retrying ? null : _handleRetry,
            child: Text(_retrying ? 'Retrying…' : 'Try again'),
          ),
          if (widget.secondaryActionLabel != null &&
              widget.onSecondaryAction != null) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: _retrying ? null : widget.onSecondaryAction,
              child: Text(
                widget.secondaryActionLabel!,
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedForeground,
                ),
              ),
            ),
          ],
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
