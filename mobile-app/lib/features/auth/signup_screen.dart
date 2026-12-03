import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/constants.dart';
import '../../core/models/location_hit.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/gigkaro_logo.dart';
import 'login_screen.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _otpController = TextEditingController();
  final _otpFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _locationFocus = FocusNode();

  bool _otpSent = false;
  bool _loading = false;
  bool _agreedToTerms = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;
  Timer? _locationDebounce;
  List<LocationHit> _locationSuggestions = const [];
  bool _showLocationSuggestions = false;
  String? _selectedPincode;

  static const _otpLength = AppConstants.otpLength;
  static const _resendDuration = 30;
  static const _locationSuggestionLimit = 6;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mobile =
          GoRouterState.of(context).uri.queryParameters['mobile']?.trim() ?? '';
      if (mobile.isNotEmpty && _phoneController.text.isEmpty) {
        _phoneController.text = mobile;
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _locationDebounce?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _otpController.dispose();
    _otpFocus.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _locationFocus.dispose();
    super.dispose();
  }

  void _closeLocationSuggestions() {
    if (!_showLocationSuggestions && _locationSuggestions.isEmpty) return;
    setState(() {
      _locationSuggestions = const [];
      _showLocationSuggestions = false;
    });
  }

  void _onLocationChanged(String value) {
    _selectedPincode = null;
    _locationDebounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      _closeLocationSuggestions();
      return;
    }

    _locationDebounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final hits = await ref.read(gigkaroApiProvider).searchLocations(
              q: q,
              limit: _locationSuggestionLimit,
            );
        if (!mounted) return;
        setState(() {
          _locationSuggestions = hits;
          _showLocationSuggestions = hits.isNotEmpty;
        });
        if (hits.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final ctx = _locationFocus.context;
            if (ctx == null) return;
            Scrollable.ensureVisible(
              ctx,
              alignment: 0.65,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
            );
          });
        }
      } catch (_) {
        if (!mounted) return;
        _closeLocationSuggestions();
      }
    });
  }

  void _selectLocationSuggestion(LocationHit hit) {
    final city = hit.city.trim();
    final locality = hit.locality.trim();
    final display = city.isNotEmpty
        ? (locality.isNotEmpty && locality.toLowerCase() != city.toLowerCase()
            ? '$locality, $city'
            : city)
        : hit.label;
    _locationController.text = display;
    _locationController.selection = TextSelection.collapsed(
      offset: display.length,
    );
    _selectedPincode = hit.pincode.trim().isNotEmpty ? hit.pincode.trim() : null;
    _locationDebounce?.cancel();
    setState(() {
      _locationSuggestions = const [];
      _showLocationSuggestions = false;
    });
    _locationFocus.unfocus();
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

  bool _validateSignupFields() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final location = _locationController.text.trim();

    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Enter your full name'),
        ),
      );
      return false;
    }
    if (!ref.read(authProvider.notifier).isValidMobile(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Enter a valid 10-digit Indian mobile number'),
        ),
      );
      return false;
    }
    if (location.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Enter your city or location'),
        ),
      );
      return false;
    }
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Please agree to the Terms & Conditions to continue'),
        ),
      );
      return false;
    }
    return true;
  }

  void _showTermsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.sheetHandle,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Terms & Conditions',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'By creating a GigKaro account you agree to use the app to find and apply for gig jobs honestly, keep your profile details accurate, and never pay anyone for a job listing on GigKaro.\n\n'
                  'We use your mobile number and location preferences to show nearby openings and send job alerts you opt into. Full terms are available at www.gigkaro.in/terms.',
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _agreedToTerms = true);
                    },
                    child: const Text('I agree'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _onPrimary() async {
    if (_loading || !mounted) return;

    final phone = _phoneController.text.trim();
    if (!_otpSent) {
      if (!_validateSignupFields()) return;

      setState(() => _loading = true);
      try {
        final result = await ref
            .read(otpServiceProvider)
            .requestOtp(mobile: phone, intent: 'signup');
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
    final name = _nameController.text.trim();
    final location = _locationController.text.trim();
    final selectedPin = _selectedPincode?.trim() ?? '';
    final pinOk = RegExp(r'^[1-9]\d{5}$').hasMatch(selectedPin);
    try {
      final result = await ref.read(otpServiceProvider).verifyOtp(
            mobile: phone,
            otp: otp,
            name: name,
            city: location,
            pincode: pinOk ? selectedPin : null,
          );
      await ref
          .read(authProvider.notifier)
          .establish(token: result.token, user: result.user);

      try {
        final auth = ref.read(authProvider);
        final prefs = auth.preferences;
        await ref
            .read(authProvider.notifier)
            .savePreferences(
              prefs.copyWith(
                city: location,
                pincode: pinOk ? selectedPin : prefs.pincode,
              ),
            );
        if (name.length >= 2) {
          await ref
              .read(authProvider.notifier)
              .saveApplicantDetails(
                auth.applicant.copyWith(
                  name: name,
                  pincode: pinOk ? selectedPin : auth.applicant.pincode,
                ),
              );
        }
      } catch (_) {
        // Session is established; profile can be finished on next screen.
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            e.isNetwork
                ? 'Can’t reach QA API. Check phone Wi‑Fi and that the backend is running.'
                : e.message,
          ),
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

    if (!mounted) return;
    setState(() => _loading = false);

    // First-time users must complete basic profile. Returning users (same
    // phone, details already on server after OTP) go straight to Home.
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
          .requestOtp(mobile: phone, intent: 'signup');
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

  InputDecoration _fieldDecoration(String hint, TextTheme textTheme) {
    return InputDecoration(
      hintText: hint,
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
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
    );
  }

  Widget _fieldShell({required Widget child}) {
    return Container(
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
      child: child,
    );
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
                          : 'Create your account',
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
                            : 'Tell us your name, mobile number and location to get started.',
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          height: 1.55,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 28),
                    if (!_otpSent) ...[
                      Text(
                        'Full name',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _fieldShell(
                        child: TextField(
                          controller: _nameController,
                          focusNode: _nameFocus,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          style: textTheme.titleSmall?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.foreground,
                          ),
                          decoration: _fieldDecoration(
                            'Enter your full name',
                            textTheme,
                          ),
                          onSubmitted: (_) => _phoneFocus.requestFocus(),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Mobile number',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _fieldShell(
                        child: SizedBox(
                          height: 52,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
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
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                color: AppColors.cardBorder,
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _phoneController,
                                  focusNode: _phoneFocus,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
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
                                  decoration: _fieldDecoration(
                                    '9876543210',
                                    textTheme,
                                  ).copyWith(
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                  onSubmitted: (_) =>
                                      _locationFocus.requestFocus(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Location',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Suggestions above the field so they stay visible
                          // above the keyboard near the bottom of the form.
                          if (_showLocationSuggestions) ...[
                            TextFieldTapRegion(
                              child: Material(
                                color: Colors.white,
                                elevation: 2,
                                shadowColor: const Color(0x1A254C7B),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.fieldBorder,
                                    ),
                                  ),
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxHeight: 168,
                                    ),
                                    child: ListView.separated(
                                      shrinkWrap: true,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      itemCount: _locationSuggestions.length,
                                      separatorBuilder: (_, _) =>
                                          const Divider(
                                        height: 1,
                                        color: Color(0xFFEDF0F5),
                                      ),
                                      itemBuilder: (context, index) {
                                        final hit =
                                            _locationSuggestions[index];
                                        return InkWell(
                                          onTap: () =>
                                              _selectLocationSuggestion(hit),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.location_on_outlined,
                                                  size: 16,
                                                  color: AppColors.primary,
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: Text(
                                                    hit.label,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: textTheme.bodySmall
                                                        ?.copyWith(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color:
                                                          AppColors.foreground,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                          _fieldShell(
                            child: TextField(
                              controller: _locationController,
                              focusNode: _locationFocus,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.send,
                              style: textTheme.titleSmall?.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.foreground,
                              ),
                              decoration: _fieldDecoration(
                                'City or area name',
                                textTheme,
                              ),
                              onChanged: _onLocationChanged,
                              onTapOutside: (_) {
                                _locationFocus.unfocus();
                                _closeLocationSuggestions();
                              },
                              onSubmitted: (_) {
                                _closeLocationSuggestions();
                                _onPrimary();
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      InkWell(
                        onTap: _loading
                            ? null
                            : () => setState(
                                () => _agreedToTerms = !_agreedToTerms,
                              ),
                        borderRadius: BorderRadius.circular(10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _agreedToTerms,
                                activeColor: AppColors.primary,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                                onChanged: _loading
                                    ? null
                                    : (value) => setState(
                                        () => _agreedToTerms = value ?? false,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text.rich(
                                  TextSpan(
                                    style: textTheme.bodySmall?.copyWith(
                                      fontSize: 14,
                                      height: 1.45,
                                      color: AppColors.textSecondary,
                                    ),
                                    children: [
                                      const TextSpan(text: 'I agree to the '),
                                      WidgetSpan(
                                        alignment:
                                            PlaceholderAlignment.baseline,
                                        baseline: TextBaseline.alphabetic,
                                        child: GestureDetector(
                                          onTap: _showTermsSheet,
                                          child: Text(
                                            'Terms & Conditions',
                                            style: textTheme.bodySmall
                                                ?.copyWith(
                                                  fontSize: 14,
                                                  height: 1.45,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.primary,
                                                  decoration:
                                                      TextDecoration.underline,
                                                  decorationColor:
                                                      AppColors.primary,
                                                ),
                                          ),
                                        ),
                                      ),
                                      const TextSpan(text: ' of GigKaro.'),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else ...[
                      Text(
                        'Mobile number',
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _fieldShell(
                        child: SizedBox(
                          height: 52,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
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
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                color: AppColors.cardBorder,
                              ),
                              Expanded(
                                child: Text(
                                  _phoneController.text.trim(),
                                  style: textTheme.titleSmall?.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.4,
                                    color: AppColors.foreground,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
                                  if (mounted) _nameFocus.requestFocus();
                                });
                              },
                        child: Text(
                          'Edit details',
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
                            'Already have an account?',
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 14,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                          TextButton(
                            onPressed: _loading
                                ? null
                                : () {
                                    context.pushReplacement('/login');
                                  },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              'Login',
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
