import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../offline/connectivity.dart';
import '../session/demo_role_controller.dart';
import '../splash/demo_session.dart';
import 'auth_layout.dart';
import 'demo_sign_in.dart';
import 'portal_auth.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  late final TextEditingController _password;
  late final TextEditingController _phone;
  late final TextEditingController _otp;
  late final FocusNode _passwordFocus;
  var _obscure = true;
  var _busy = false;
  var _otpMode = false;
  var _otpSent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final session = ref.read(demoSessionProvider);
    _email = TextEditingController(text: session.rememberedEmail ?? '');
    _password = TextEditingController();
    _phone = TextEditingController();
    _otp = TextEditingController();
    _passwordFocus = FocusNode();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _phone.dispose();
    _otp.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(demoSessionProvider);
    final connection = ref.watch(connectivityProvider);
    final text = Theme.of(context).textTheme;
    final offline = connection.isOffline;
    final blocked = connection.blocksNetwork;
    final canSubmit = !blocked && !_busy;

    return AuthLayout(
      showBrandPanel: true,
      child: AuthScroll(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _LoginMark(),
            const SizedBox(height: 20),
            Text(
              'Welcome back',
              textAlign: TextAlign.center,
              style: text.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Sign in to manage your calls and follow-ups.',
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 28),
            if (offline) _OfflineNote(session: session),
            if (_otpMode)
              _OtpForm(
                phone: _phone,
                otp: _otp,
                busy: _busy,
                blocked: blocked,
                sent: _otpSent,
                error: _error,
                onSend: _sendOtp,
                onSubmit: _submitOtp,
                onBack: () => setState(() {
                  _otpMode = false;
                  _otpSent = false;
                  _error = null;
                }),
              )
            else
              Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const ValueKey('login-email'),
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [],
                    decoration: const InputDecoration(labelText: 'Work email'),
                    validator: workEmailError,
                    onChanged: (_) => _clearError(),
                    onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('login-password'),
                    controller: _password,
                    focusNode: _passwordFocus,
                    enabled: !_busy,
                    obscureText: _obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [],
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      suffixIcon: IconButton(
                        key: const ValueKey('login-password-visibility'),
                        tooltip: _obscure ? 'Show password' : 'Hide password',
                        onPressed: _busy
                            ? null
                            : () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: passwordError,
                    onChanged: (_) => _clearError(),
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: CheckboxListTile(
                          key: const ValueKey('login-remember'),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          title: const Text('Remember Me'),
                          value: session.rememberMe,
                          onChanged: _busy
                              ? null
                              : (value) => ref
                                    .read(demoSessionProvider.notifier)
                                    .setRememberMe(value ?? false),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey('login-forgot'),
                        onPressed: blocked || _busy ? null : _openRecovery,
                        child: const Text('Forgot Password'),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    _LoginError(message: _error!),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const ValueKey('login-sign-in'),
                    onPressed: canSubmit ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.border,
                      disabledForegroundColor: AppColors.textMuted,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: _busy
                        ? const SizedBox(
                            key: ValueKey('login-busy'),
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Sign In'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    key: const ValueKey('login-use-otp'),
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _otpMode = true;
                            _error = null;
                          }),
                    child: const Text('Sign in with OTP'),
                  ),
                ],
              ),
            ),
            if (offline && session.hasRememberedSession) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                key: const ValueKey('login-continue-offline'),
                onPressed: _busy ? null : _continueOffline,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Continue Offline'),
              ),
            ],
            const SizedBox(height: 28),
            const Center(child: AppVersionLine()),
            const SizedBox(height: 8),
            Text(
              'Need access? Contact your administrator.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  void _clearError() {
    if (_error == null) return;
    setState(() => _error = null);
  }

  void _openRecovery() {
    ref.read(loginEmailDraftProvider.notifier).set(_email.text);
    context.push(AppRoutes.passwordReset);
  }

  Future<void> _sendOtp() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    setState(() => _error = null);
    try {
      loginPhoneDigits(_phone.text);
    } on PortalAuthException catch (error) {
      setState(() => _error = error.message);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(portalAuthProvider).sendLoginOtp(phone: _phone.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _otpSent = true;
      });
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _submitOtp() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    final otp = _otp.text.trim();
    if (otp.length < 4) {
      setState(() => _error = 'Enter the OTP sent to this number.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final account = await ref
          .read(portalAuthProvider)
          .loginWithOtp(phone: _phone.text, otp: otp);
      await _openHome(account, email: account.email);
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _submit() async {
    if (_busy || ref.read(connectivityProvider).blocksNetwork) return;
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      if (_error != null) setState(() => _error = null);
      return;
    }
    final email = _email.text.trim();
    final password = _password.text;
    setState(() {
      _busy = true;
      _error = null;
    });
    await Future<void>.delayed(ref.read(demoSignInDelayProvider));
    if (!mounted) return;
    try {
      final account = await ref
          .read(portalAuthProvider)
          .login(email: email, password: password);
      if (!mounted) return;
      _password.clear();
      await _openHome(account, email: email);
    } on PortalAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error.message;
      });
    }
  }

  Future<void> _openHome(PortalAccount account, {required String email}) async {
    final remember = ref.read(demoSessionProvider).rememberMe;
    final router = GoRouter.of(context);
    await ref
        .read(portalAccountProvider.notifier)
        .save(account.copyWith(rememberMe: remember));
    if (!mounted) return;
    ref.read(demoRoleProvider.notifier).setRole(account.hotlineRole);
    ref
        .read(demoSessionProvider.notifier)
        .completeSignIn(email: email, remember: remember);
    router.go(AppRoutes.home);
  }

  void _continueOffline() {
    if (_busy) return;
    final router = GoRouter.of(context);
    _password.clear();
    final email = ref.read(demoSessionProvider).rememberedEmail;
    if (email != null) {
      ref.read(demoRoleProvider.notifier).setRole(roleForWorkEmail(email));
    }
    ref.read(demoSessionProvider.notifier).continueDemo();
    router.go(AppRoutes.home);
  }
}

class _LoginMark extends StatelessWidget {
  const _LoginMark();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        'assets/images/gigkaro_logo.png',
        height: 56,
        fit: BoxFit.contain,
        semanticLabel: 'GigKaro',
      ),
    );
  }
}

class _OfflineNote extends StatelessWidget {
  const _OfflineNote({required this.session});

  final DemoSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final saved = session.hasRememberedSession;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        key: const ValueKey('login-offline-note'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Offline', style: text.titleSmall),
            const SizedBox(height: 8),
            Text(
              saved
                  ? 'You are offline. Sign-in and password reset need a connection. You can continue with the saved demo session on this device.'
                  : 'This device is offline and has no saved demo session. Sign-in and password reset stay unavailable until a connection returns. Nothing is sent or downloaded.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _OtpForm extends StatelessWidget {
  const _OtpForm({
    required this.phone,
    required this.otp,
    required this.busy,
    required this.blocked,
    required this.sent,
    required this.error,
    required this.onSend,
    required this.onSubmit,
    required this.onBack,
  });

  final TextEditingController phone;
  final TextEditingController otp;
  final bool busy;
  final bool blocked;
  final bool sent;
  final String? error;
  final VoidCallback onSend;
  final VoidCallback onSubmit;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const ValueKey('login-otp-phone'),
          controller: phone,
          enabled: !busy && !sent,
          keyboardType: TextInputType.phone,
          textInputAction: sent ? TextInputAction.next : TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Mobile number',
            hintText: '10-digit mobile number',
          ),
          onFieldSubmitted: (_) {
            if (!sent) onSend();
          },
        ),
        if (sent) ...[
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('login-otp-code'),
            controller: otp,
            enabled: !busy,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'OTP'),
            onFieldSubmitted: (_) => onSubmit(),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          _LoginError(message: error!),
        ],
        const SizedBox(height: 16),
        if (!sent)
          FilledButton(
            key: const ValueKey('login-send-otp'),
            onPressed: busy || blocked ? null : onSend,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.border,
              disabledForegroundColor: AppColors.textMuted,
              minimumSize: const Size.fromHeight(48),
            ),
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Send OTP'),
          )
        else
          FilledButton(
            key: const ValueKey('login-otp-sign-in'),
            onPressed: busy || blocked ? null : onSubmit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.border,
              disabledForegroundColor: AppColors.textMuted,
              minimumSize: const Size.fromHeight(48),
            ),
            child: busy
                ? const SizedBox(
                    key: ValueKey('login-busy'),
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Sign In'),
          ),
        if (sent) ...[
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey('login-resend-otp'),
            onPressed: busy || blocked ? null : onSend,
            child: const Text('Resend OTP'),
          ),
        ],
        TextButton(
          key: const ValueKey('login-use-password'),
          onPressed: busy ? null : onBack,
          child: const Text('Use password'),
        ),
      ],
    );
  }
}

class _LoginError extends StatelessWidget {
  const _LoginError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('login-error'),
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
