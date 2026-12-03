import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/constants.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/gigkaro_logo.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();
  final _phoneFocus = FocusNode();

  bool _otpSent = false;
  bool _loading = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;
  String? _rememberedMobile;

  static const _otpLength = AppConstants.otpLength;
  static const _resendDuration = 30;

  @override
  void initState() {
    super.initState();
    final last = ref.read(localCacheProvider).readLastMobile();
    _rememberedMobile = last;
    if (last != null && last.isNotEmpty) {
      _phoneController.text = last;
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneController.dispose();
    _otpController.dispose();
    _otpFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _goToSignup(String phone) {
    final query = phone.isEmpty ? '' : '?mobile=${Uri.encodeComponent(phone)}';
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(
          phone.isEmpty
              ? 'Create an account first to continue.'
              : 'New number — sign up first to continue.',
        ),
      ),
    );
    context.pushReplacement('/signup$query');
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = _resendDuration);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _onPrimary() async {
    if (_loading || !mounted) return;

    final phone = _phoneController.text.trim();
    if (!_otpSent) {
      if (!ref.read(authProvider.notifier).isValidMobile(phone)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('Enter a valid 10-digit Indian mobile number'),
          ),
        );
        return;
      }

      setState(() => _loading = true);
      try {
        final otpService = ref.read(otpServiceProvider);
        final check = await otpService.checkMobile(mobile: phone);
        if (!mounted) return;

        if (!check.exists) {
          setState(() => _loading = false);
          _goToSignup(phone);
          return;
        }
        if (!check.canOtpLogin) {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              duration: Duration(seconds: 3),
              content: Text(
                'This account signs in with email and password.',
              ),
            ),
          );
          return;
        }

        final result = await otpService.requestOtp(
          mobile: phone,
          intent: 'login',
        );
        if (!mounted) return;
        if (!result.delivered) {
          setState(() => _loading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 3),
              content: Text(result.message),
            ),
          );
          return;
        }
        setState(() {
          _loading = false;
          _otpSent = true;
        });
        _startResendTimer();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text('OTP sent to +91 $phone'),
          ),
        );
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _loading = false);
        if (e.statusCode == 404 &&
            e.message.toLowerCase().contains('sign up')) {
          _goToSignup(phone);
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(e.message),
          ),
        );
        return;
      } catch (e) {
        if (!mounted) return;
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 2),
            content: Text(e.toString()),
          ),
        );
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _otpFocus.requestFocus();
      });
      return;
    }

    final otp = _otpController.text.trim();
    if (otp.length < _otpLength) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Enter the 6-digit OTP'),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await ref
          .read(otpServiceProvider)
          .verifyOtp(mobile: phone, otp: otp);
      await ref
          .read(authProvider.notifier)
          .establish(token: result.token, user: result.user);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      final hint = e.isNetwork
          ? 'Can’t reach QA API. Check phone Wi‑Fi and that the backend is running.'
          : e.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(duration: const Duration(seconds: 2), content: Text(hint)),
      );
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(e.toString()),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _loading = false);

    // Always leave Login after OTP (SMS or DEFAULT_OTP). First-time users
    // finish basics; returning users go straight Home — never reopen Login.
    if (!ref.read(authProvider).hasBasicProfile) {
      context.go('/complete-profile?from=auth');
      return;
    }

    context.go('/home');
  }

  Future<void> _onResend() async {
    if (_resendSeconds > 0 || _loading || !mounted) return;
    final phone = _phoneController.text.trim();
    setState(() => _loading = true);
    try {
      final result = await ref
          .read(otpServiceProvider)
          .requestOtp(mobile: phone, intent: 'login');
      if (!mounted) return;
      setState(() => _loading = false);
      if (!result.delivered) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 3),
            content: Text(result.message),
          ),
        );
        return;
      }
      _otpController.clear();
      _startResendTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('OTP resent to +91 $phone'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (e.statusCode == 404 &&
          e.message.toLowerCase().contains('sign up')) {
        _goToSignup(phone);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(e.message),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(e.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFF5F8FD)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      color: AppColors.foreground,
                    ),
                    const Spacer(),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    const GigKaroLogo(fontSize: 30),
                    const SizedBox(height: 32),
                    Text(
                      _otpSent
                          ? 'Enter verification code'
                          : 'Sign in with mobile',
                      style: textTheme.headlineSmall?.copyWith(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _otpSent
                          ? 'Enter the 6-digit OTP sent to +91 ${_phoneController.text.trim()}.'
                          : 'We will send a one-time password to verify your mobile number.',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 15,
                        height: 1.55,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Mobile number',
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.fieldBorder),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x08254C7B),
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Text(
                            '+91',
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.foreground,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 22,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            color: AppColors.cardBorder,
                          ),
                          Expanded(
                            child: TextField(
                              controller: _phoneController,
                              focusNode: _phoneFocus,
                              enabled: !_otpSent,
                              keyboardType: TextInputType.number,
                              textInputAction: _otpSent
                                  ? TextInputAction.done
                                  : TextInputAction.send,
                              autofillHints: const [
                                AutofillHints.telephoneNumberNational,
                              ],
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              style: textTheme.titleSmall?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.4,
                                color: AppColors.foreground,
                              ),
                              decoration: InputDecoration(
                                counterText: '',
                                hintText: '9876543210',
                                hintStyle: textTheme.bodyMedium?.copyWith(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.fieldHint,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                disabledBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                              ),
                              onSubmitted: (_) {
                                if (!_otpSent) _onPrimary();
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_otpSent) ...[
                      const SizedBox(height: 28),
                      Text(
                        'OTP',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AuthOtpBoxes(
                        controller: _otpController,
                        focusNode: _otpFocus,
                        length: _otpLength,
                        onCompleted: (_) {
                          if (!_loading) _onPrimary();
                        },
                      ),
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: _resendSeconds > 0
                            ? Text(
                                'Resend code in ${_resendSeconds}s',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 14,
                                  color: AppColors.mutedForeground,
                                ),
                              )
                            : TextButton(
                                onPressed: _loading ? null : _onResend,
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  'Resend OTP',
                                  style: textTheme.labelLarge?.copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                      ),
                    ],
                    const SizedBox(height: 32),
                    FilledButton(
                      onPressed: _loading ? null : _onPrimary,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_otpSent ? 'Verify & continue' : 'Send OTP'),
                    ),
                    if (_otpSent) ...[
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () {
                                _resendTimer?.cancel();
                                _otpController.clear();
                                setState(() {
                                  _otpSent = false;
                                  _resendSeconds = 0;
                                });
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  if (mounted) _phoneFocus.requestFocus();
                                });
                              },
                        child: Text(
                          'Change number',
                          style: textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.mutedForeground,
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'New to GigKaro?',
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 14,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                          TextButton(
                            onPressed: _loading
                                ? null
                                : () {
                                    context.pushReplacement('/signup');
                                  },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Sign up',
                              style: textTheme.labelLarge?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared 6-box OTP input used by login and signup.
class AuthOtpBoxes extends StatefulWidget {
  const AuthOtpBoxes({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.length,
    this.onCompleted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final ValueChanged<String>? onCompleted;

  @override
  State<AuthOtpBoxes> createState() => _AuthOtpBoxesState();
}

class _AuthOtpBoxesState extends State<AuthOtpBoxes> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    widget.focusNode.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {});
    final value = widget.controller.text;
    if (value.length == widget.length) {
      // Defer so we never setState parent during this rebuild.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.controller.text.length == widget.length) {
          widget.onCompleted?.call(value);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.controller.text;
    final textTheme = Theme.of(context).textTheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.focusNode.requestFocus(),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: List.generate(widget.length, (index) {
              final filled = index < text.length;
              final char = filled ? text[index] : '';
              final focused =
                  widget.focusNode.hasFocus &&
                  (index == text.length ||
                      (text.length == widget.length &&
                          index == widget.length - 1));

              return Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  margin: EdgeInsets.only(
                    right: index == widget.length - 1 ? 0 : 8,
                  ),
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: focused
                          ? AppColors.primary
                          : filled
                          ? AppColors.calloutBorder
                          : AppColors.fieldBorder,
                      width: focused ? 1.6 : 1,
                    ),
                    boxShadow: focused
                        ? const [
                            BoxShadow(
                              color: Color(0x14254C7B),
                              blurRadius: 10,
                              offset: Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    char,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
              );
            }),
          ),
          Positioned.fill(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(widget.length),
              ],
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: EdgeInsets.zero,
              ),
              style: const TextStyle(
                color: Colors.transparent,
                height: 0.01,
                fontSize: 1,
              ),
              cursorColor: Colors.transparent,
              showCursor: false,
              enableInteractiveSelection: false,
            ),
          ),
        ],
      ),
    );
  }
}
