import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/auth_user.dart';
import '../../core/profile/candidate_profile.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error.dart';

/// Collects apply-required personal details after signup/login,
/// and doubles as the Profile → Personal Information editor.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;

  String? _nameError;
  String? _emailError;
  String? _choicesError;
  String? _dobError;

  String? _bike;
  String? _pan;
  String? _joining;
  String? _gender;
  String? _dob;
  bool _saving = false;

  /// Frozen for this screen visit — do not flip to "Edit Profile" after Save.
  late final bool _openedAsEdit;
  late final bool _openedFromAuth;
  late final bool _openedFromApply;
  late final bool _firstTimeCompletion;
  /// Job slug/id when opened from Apply — used to open Apply after save.
  String? _applyJobKey;
  bool _routeFlagsReady = false;

  /// Local-part@domain.tld — rejects spaces and incomplete domains.
  static final _emailPattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?)+$",
  );

  static final _emailAllowedChars = FilteringTextInputFormatter.allow(
    RegExp(r"[A-Za-z0-9.!#$%&'*+/=?^_`{|}~@-]"),
  );

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authProvider);
    final applicant = auth.effectiveApplicant;
    final prefs = auth.preferences;
    final user = auth.user;
    _nameController = TextEditingController(
      text: (applicant.name.isNotEmpty ? applicant.name : user?.name ?? '')
          .trim(),
    );
    _emailController = TextEditingController(
      text: (user?.email ?? '').trim(),
    );
    _bike = _choiceOrNull(applicant.hasBike);
    _pan = _choiceOrNull(applicant.hasPan);
    _joining = applicant.joining.trim().isNotEmpty == true
        ? applicant.joining
        : null;
    _gender = ProfileOptions.genders.contains(prefs.gender.trim())
        ? prefs.gender.trim()
        : null;
    _dob = prefs.dob.trim().isNotEmpty ? prefs.dob.trim() : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeFlagsReady) return;
    _routeFlagsReady = true;
    final query = GoRouterState.of(context).uri.queryParameters;
    _openedAsEdit = query['edit'] == '1';
    _openedFromAuth = query['from'] == 'auth';
    _openedFromApply = query['from'] == 'apply';
    final jobKey = (query['job'] ?? '').trim();
    _applyJobKey = jobKey.isNotEmpty ? jobKey : null;
    // Capture once: after Save, auth.hasBasicProfile flips true and
    // must not turn this visit into the Edit Profile experience.
    _firstTimeCompletion =
        !_openedAsEdit && !ref.read(authProvider).hasBasicProfile;
  }

  String? _choiceOrNull(String? value) {
    if (value == 'Yes' || value == 'No') return value;
    return null;
  }

  String _formatDobDisplay(String iso) {
    final parts = iso.split('-');
    if (parts.length != 3) return iso;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  DateTime? _parseDob(String? iso) {
    if (iso == null || iso.trim().isEmpty) return null;
    return DateTime.tryParse(iso.trim());
  }

  String _toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final latest = DateTime(now.year - 18, now.month, now.day);
    final earliest = DateTime(now.year - 70, now.month, now.day);
    final initial = _parseDob(_dob) ?? DateTime(now.year - 25, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(earliest)
          ? earliest
          : (initial.isAfter(latest) ? latest : initial),
      firstDate: earliest,
      lastDate: latest,
      helpText: 'Date of birth',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dob = _toIsoDate(picked);
      _dobError = null;
      _choicesError = null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  bool _validate() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    String? nameError;
    String? emailError;
    String? choicesError;
    String? dobError;

    if (name.length < 2) {
      nameError = 'Enter your full name.';
    }
    if (email.isNotEmpty && !_emailPattern.hasMatch(email)) {
      emailError = 'Enter a valid email (name@example.com).';
    }
    if (_gender == null) {
      choicesError = 'Select Male or Female.';
    } else if (_dob == null || _dob!.trim().isEmpty) {
      dobError = 'Select your date of birth.';
    } else if (_bike == null || _pan == null || _joining == null) {
      choicesError = 'Answer every question to continue.';
    }

    setState(() {
      _nameError = nameError;
      _emailError = emailError;
      _choicesError = choicesError;
      _dobError = dobError;
    });

    return nameError == null &&
        emailError == null &&
        choicesError == null &&
        dobError == null;
  }

  /// First-time completion → Home. Edit Profile → Profile. Never reopen Login.
  /// Apply + saved → open Apply directly. Apply + cancel → pop false.
  void _leave({bool saved = false}) {
    if (_saving && !saved) return;
    if (!mounted) return;

    // Saved from Apply with a job key → go straight to Apply (no pop chain).
    if (_openedFromApply && saved) {
      final jobKey = _applyJobKey?.trim() ?? '';
      if (jobKey.isNotEmpty) {
        context.pushReplacement('/apply/$jobKey');
        return;
      }
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/home');
      }
      return;
    }

    // Back / skip while applying — tell job detail not to open Apply.
    if (_openedFromApply) {
      if (context.canPop()) {
        context.pop(false);
      } else {
        context.go('/home');
      }
      return;
    }

    // First-time complete-profile (after signup/login) always lands on Home.
    if (_firstTimeCompletion || _openedFromAuth) {
      context.go('/home');
      return;
    }

    // Profile → Edit Profile returns to Profile.
    if (_openedAsEdit) {
      context.go('/profile');
      return;
    }

    // Other callers still receive a pop result.
    if (context.canPop()) {
      context.pop(saved);
    } else {
      context.go('/home');
    }
  }

  void _skipForLater() => _leave();

  Future<void> _save() async {
    if (_saving || !_validate()) return;

    setState(() => _saving = true);
    try {
      final auth = ref.read(authProvider);
      final applicant = auth.effectiveApplicant;
      final prefs = auth.preferences;
      final existingPincode = applicant.pincode.trim().isNotEmpty
          ? applicant.pincode.trim()
          : prefs.pincode.trim();
      final existingLicence = applicant.hasLicence.trim().isNotEmpty
          ? applicant.hasLicence.trim()
          : prefs.licence.trim();

      await ref.read(authProvider.notifier).saveApplicantDetails(
            ApplicantDetails(
              name: _nameController.text.trim(),
              pincode: existingPincode,
              hasBike: _bike!,
              hasLicence: existingLicence.isNotEmpty ? existingLicence : '',
              hasPan: _pan!,
              joining: _joining!,
            ),
            email: _emailController.text.trim(),
            gender: _gender,
            dob: _dob,
          );
      if (!mounted) return;

      // Leave immediately — do not rebuild into "Edit Profile" on this visit.
      _leave(saved: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppError(
        context,
        e,
        message: 'Couldn’t save your profile. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = ref.watch(authProvider);
    final mobile = auth.mobile ?? '';
    // Use the visit mode frozen at open — never switch to Edit mid-flow.
    final showAsEdit = _routeFlagsReady && _openedAsEdit;
    final showAsApply = _routeFlagsReady && _openedFromApply;
    final showAsFirstTime = !_routeFlagsReady ||
        ((_firstTimeCompletion || _openedFromAuth) && !showAsApply);
    final titleLabel = (showAsEdit || showAsApply)
        ? 'Personal Information'
        : 'Complete your profile';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: _saving ? null : _skipForLater,
        ),
        title: Text(
          titleLabel,
          style: textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppColors.primary,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (showAsApply) ...[
              Text(
                'Fill in your personal details to continue applying. Location and other preferences are optional.',
                style: textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.mutedForeground,
                ),
              ),
              const SizedBox(height: 18),
            ] else if (showAsFirstTime) ...[
              Text(
                'Tell us once. Apply faster next time.',
                style: textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.mutedForeground,
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (_choicesError != null) ...[
              Text(
                _choicesError!,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 14,
                  color: AppColors.roseFg,
                ),
              ),
              const SizedBox(height: 14),
            ],
            const _SectionTitle('Basic Details'),
            const SizedBox(height: 12),
            _CapsuleField(
              error: _nameError,
              child: TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: _inputDecoration('Full name', textTheme),
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
              ),
            ),
            const SizedBox(height: 14),
            _LabeledChoiceGroup(
              label: 'Gender',
              value: _gender,
              choices: ProfileOptions.genders,
              onChanged: (v) => setState(() {
                _gender = v;
                _choicesError = null;
              }),
            ),
            const SizedBox(height: 14),
            Text(
              'Date of birth',
              style: textTheme.labelLarge?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedForeground,
              ),
            ),
            const SizedBox(height: 8),
            _CapsuleField(
              error: _dobError,
              child: InkWell(
                onTap: _saving ? null : _pickDob,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _dob == null || _dob!.isEmpty
                              ? 'Select date of birth'
                              : _formatDobDisplay(_dob!),
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: _dob == null || _dob!.isEmpty
                                ? AppColors.fieldHint
                                : AppColors.foreground,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: AppColors.chevron,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const _SectionTitle('Contact Details'),
            const SizedBox(height: 12),
            _CapsuleField(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  children: [
                    Text(
                      '+91',
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 18,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      color: AppColors.border,
                    ),
                    Expanded(
                      child: Text(
                        mobile.isEmpty ? 'Mobile No.' : mobile,
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: mobile.isEmpty
                              ? AppColors.fieldHint
                              : AppColors.foreground,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: AppColors.chevron,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _CapsuleField(
              error: _emailError,
              child: TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.none,
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  _emailAllowedChars,
                  FilteringTextInputFormatter.deny(RegExp(r'\s')),
                ],
                decoration: _inputDecoration('Email (optional)', textTheme),
                onChanged: (value) {
                  final trimmed = value.trim();
                  setState(() {
                    if (trimmed.isEmpty) {
                      _emailError = null;
                    } else if (!_emailPattern.hasMatch(trimmed)) {
                      _emailError = 'Enter a valid email (name@example.com).';
                    } else {
                      _emailError = null;
                    }
                  });
                },
              ),
            ),
            const SizedBox(height: 22),
            const _SectionTitle('About you'),
            const SizedBox(height: 12),
            _LabeledChoiceGroup(
              label: 'Do you have a bike?',
              value: _bike,
              choices: const ['Yes', 'No'],
              onChanged: (v) => setState(() {
                _bike = v;
                _choicesError = null;
              }),
            ),
            const SizedBox(height: 14),
            _LabeledChoiceGroup(
              label: 'PAN card',
              value: _pan,
              choices: const ['Yes', 'No'],
              onChanged: (v) => setState(() {
                _pan = v;
                _choicesError = null;
              }),
            ),
            const SizedBox(height: 14),
            _LabeledChoiceGroup(
              label: 'When can you join?',
              value: _joining,
              choices: const ['Immediately', 'Within 7 Days', 'Later'],
              onChanged: (v) => setState(() {
                _joining = v;
                _choicesError = null;
              }),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        showAsApply ? 'Save & continue' : 'Save',
                        style: textTheme.titleSmall?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            // Skip is only for optional first-time browse — not when applying.
            if (showAsFirstTime && !showAsApply) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: _saving ? null : _skipForLater,
                child: Text(
                  'I’ll do this later',
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, TextTheme textTheme) {
    return InputDecoration(
      hintText: hint,
      hintStyle: textTheme.bodyMedium?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.fieldHint,
      ),
      border: InputBorder.none,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text(
      title,
      style: textTheme.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: AppColors.foreground,
      ),
    );
  }
}

class _CapsuleField extends StatelessWidget {
  const _CapsuleField({required this.child, this.error});

  final Widget child;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(999),
            border: error != null
                ? Border.all(color: const Color(0xFFE8A0A3))
                : null,
          ),
          child: child,
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Text(
              error!,
              style: textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.roseFg,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SegmentedChoices extends StatelessWidget {
  const _SegmentedChoices({
    required this.choices,
    required this.onChanged,
    this.value,
  });

  final List<String> choices;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final choice in choices)
          Material(
            color: value == choice
                ? AppColors.primary
                : AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              onTap: () => onChanged(choice),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                child: Text(
                  choice,
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: value == choice
                        ? Colors.white
                        : AppColors.foreground,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _LabeledChoiceGroup extends StatelessWidget {
  const _LabeledChoiceGroup({
    required this.label,
    required this.choices,
    required this.onChanged,
    this.value,
  });

  final String label;
  final List<String> choices;
  final String? value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelLarge?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedForeground,
          ),
        ),
        const SizedBox(height: 8),
        _SegmentedChoices(
          value: value,
          choices: choices,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
