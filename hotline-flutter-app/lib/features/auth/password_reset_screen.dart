import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../offline/connectivity.dart';
import 'auth_layout.dart';
import 'demo_sign_in.dart';
import 'portal_auth.dart';

class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  ConsumerState<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

class _PasswordResetScreenState extends ConsumerState<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identity;
  late final TextEditingController _otp;
  late final TextEditingController _password;
  late final TextEditingController _confirm;
  var _step = 0;
  var _busy = false;
  var _obscurePassword = true;
  var _obscureConfirm = true;
  String? _error;
  String _sentTo = '';

  @override
  void initState() {
    super.initState();
    _identity = TextEditingController(text: ref.read(loginEmailDraftProvider));
    _otp = TextEditingController();
    _password = TextEditingController();
    _confirm = TextEditingController();
  }

  @override
  void dispose() {
    _identity.dispose();
    _otp.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final connection = ref.watch(connectivityProvider);
    final offline = connection.isOffline;
    final blocked = connection.blocksNetwork || _busy;
    final text = Theme.of(context).textTheme;
    final done = _step == 3;

    return AuthLayout(
      showBrandPanel: true,
      child: AuthScroll(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('reset-back'),
                onPressed: _busy ? null : _back,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                ),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Back to Sign In'),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Image.asset(
                'assets/images/gigkaro_logo.png',
                height: 56,
                fit: BoxFit.contain,
                semanticLabel: 'GigKaro',
              ),
            ),
            const SizedBox(height: 20),
            Text(
              done ? 'Password updated' : _title,
              textAlign: TextAlign.center,
              style: text.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              done
                  ? 'Sign in with the new password on your portal account.'
                  : _subtitle,
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            if (!done) ...[
              const SizedBox(height: 20),
              _ResetProgress(step: _step),
            ],
            const SizedBox(height: 24),
            if (offline)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: AppCard(
                  key: const ValueKey('reset-offline-note'),
                  child: Text(
                    'You are offline. Password reset needs a connection, so the link stays unsent.',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            if (done)
              _DoneCard(onSignIn: _back)
            else
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._fields(blocked),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      _ResetError(message: _error!),
                    ],
                    const SizedBox(height: 16),
                    _primaryButton(
                      key: ValueKey(_actionKey),
                      label: _actionLabel,
                      onPressed: blocked ? null : _submit,
                    ),
                    if (_step == 1) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        key: const ValueKey('reset-resend'),
                        onPressed: blocked ? null : _resend,
                        child: const Text('Resend OTP'),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String get _title => switch (_step) {
    0 => 'Reset your password',
    1 => 'Enter the code',
    _ => 'Choose a new password',
  };

  String get _subtitle => switch (_step) {
    0 =>
      'Enter the email or mobile number on your portal account. We will send a one-time code.',
    1 => 'Enter the code sent to ${_mask(_sentTo)}.',
    _ =>
      'Use 8 or more characters with uppercase, lowercase, a number, and a symbol.',
  };

  String get _actionKey => switch (_step) {
    0 => 'reset-send',
    1 => 'reset-verify',
    _ => 'reset-save',
  };

  String get _actionLabel => switch (_step) {
    0 => 'Send OTP',
    1 => 'Verify OTP',
    _ => 'Reset Password',
  };

  List<Widget> _fields(bool blocked) {
    return switch (_step) {
      0 => [
        TextFormField(
          key: const ValueKey('reset-email'),
          controller: _identity,
          enabled: !_busy,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [],
          decoration: const InputDecoration(
            labelText: 'Email or mobile number',
          ),
          validator: _identityError,
          onChanged: (_) => _clearError(),
          onFieldSubmitted: (_) => _submit(),
        ),
      ],
      1 => [
        TextFormField(
          key: const ValueKey('reset-otp'),
          controller: _otp,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'OTP'),
          validator: (value) {
            final code = value?.trim() ?? '';
            if (code.length < 4) return 'Enter the OTP sent to this account.';
            return null;
          },
          onChanged: (_) => _clearError(),
          onFieldSubmitted: (_) => _submit(),
        ),
      ],
      _ => [
        TextFormField(
          key: const ValueKey('reset-password'),
          controller: _password,
          enabled: !_busy,
          obscureText: _obscurePassword,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [],
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: 'New password',
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: blocked
                  ? null
                  : () => setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Enter a new password.';
            if (!portalPasswordIsStrong(value)) {
              return 'Use 8 or more characters with uppercase, lowercase, a number, and a symbol (@\$!%*?&).';
            }
            return null;
          },
          onChanged: (_) => _clearError(),
        ),
        const SizedBox(height: 12),
        TextFormField(
          key: const ValueKey('reset-confirm'),
          controller: _confirm,
          enabled: !_busy,
          obscureText: _obscureConfirm,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const [],
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Confirm password',
            suffixIcon: IconButton(
              tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
              onPressed: blocked
                  ? null
                  : () => setState(() => _obscureConfirm = !_obscureConfirm),
              icon: Icon(
                _obscureConfirm
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
            ),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Confirm your password.';
            if (value != _password.text) return 'Passwords do not match.';
            return null;
          },
          onChanged: (_) => _clearError(),
          onFieldSubmitted: (_) => _submit(),
        ),
      ],
    };
  }

  Widget _primaryButton({
    required Key key,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return FilledButton(
      key: key,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.textMuted,
        minimumSize: const Size.fromHeight(48),
      ),
      child: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(label),
    );
  }

  void _clearError() {
    if (_error == null) return;
    setState(() => _error = null);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.login);
    }
  }

  Future<void> _submit() async {
    if (_step == 0) {
      await _send();
    } else if (_step == 1) {
      await _verify();
    } else {
      await _save();
    }
  }

  Future<void> _send() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      _clearError();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    await Future<void>.delayed(ref.read(demoSignInDelayProvider));
    if (!mounted) return;
    try {
      await ref
          .read(portalAuthProvider)
          .sendPasswordResetOtp(emailOrPhone: _identity.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _sentTo = _identity.text.trim();
        _otp.clear();
        _step = 1;
      });
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _resend() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(portalAuthProvider)
          .sendPasswordResetOtp(emailOrPhone: _sentTo);
      if (!mounted) return;
      setState(() => _busy = false);
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _verify() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      _clearError();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(portalAuthProvider)
          .verifyPasswordResetOtp(emailOrPhone: _sentTo, otp: _otp.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _password.clear();
        _confirm.clear();
        _step = 2;
      });
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _save() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      _clearError();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(portalAuthProvider)
          .resetPassword(
            emailOrPhone: _sentTo,
            password: _password.text,
            passwordConfirm: _confirm.text,
          );
      if (!mounted) return;
      _password.clear();
      _confirm.clear();
      setState(() {
        _busy = false;
        _step = 3;
      });
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }
}

String? _identityError(String? value) {
  final raw = value?.trim() ?? '';
  if (raw.isEmpty) return 'Enter your email or mobile number.';
  if (raw.contains('@')) return workEmailError(raw);
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  final phone = digits.length > 10
      ? digits.substring(digits.length - 10)
      : digits;
  if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
    return 'Enter a valid 10-digit mobile number.';
  }
  return null;
}

String _mask(String value) {
  if (value.contains('@')) {
    final parts = value.split('@');
    final local = parts.first;
    final tail = local.length <= 2 ? local : local.substring(local.length - 2);
    return '••$tail@${parts.last}';
  }
  final digits = value.replaceAll(RegExp(r'\D'), '');
  final tail = digits.length <= 4
      ? digits
      : digits.substring(digits.length - 4);
  return '••••••$tail';
}

class _ResetProgress extends StatelessWidget {
  const _ResetProgress({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    const labels = ['Account', 'Code', 'Password'];
    return Row(
      children: [
        for (var index = 0; index < labels.length; index++) ...[
          if (index > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 18),
                color: index <= step ? AppColors.primary : AppColors.border,
              ),
            ),
          _StepMark(index: index, label: labels[index], current: step),
        ],
      ],
    );
  }
}

class _StepMark extends StatelessWidget {
  const _StepMark({
    required this.index,
    required this.label,
    required this.current,
  });

  final int index;
  final String label;
  final int current;

  @override
  Widget build(BuildContext context) {
    final reached = index <= current;
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: reached ? AppColors.primary : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: reached ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Text(
            '${index + 1}',
            style: text.labelLarge?.copyWith(
              color: reached ? Colors.white : AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: text.labelMedium?.copyWith(
            color: reached ? AppColors.text : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _DoneCard extends StatelessWidget {
  const _DoneCard({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      key: const ValueKey('reset-confirmation'),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              color: AppColors.primary,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Text('Your password is saved.', style: text.titleSmall),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('reset-done'),
            onPressed: onSignIn,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            child: const Text('Back to Sign In'),
          ),
        ],
      ),
    );
  }
}

class _ResetError extends StatelessWidget {
  const _ResetError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('reset-error'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.28)),
        ),
        child: Text(
          message,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.dangerText),
        ),
      ),
    );
  }
}
