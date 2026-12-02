import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/auth_user.dart';
import '../../core/models/job.dart';
import '../../core/providers/applications_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error.dart';

class ApplyScreen extends ConsumerStatefulWidget {
  const ApplyScreen({super.key, required this.job});

  final Job job;

  @override
  ConsumerState<ApplyScreen> createState() => _ApplyScreenState();
}

class _ApplyScreenState extends ConsumerState<ApplyScreen> {
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _pincodeController = TextEditingController();

  /// 0 = review saved profile, 1 = basic details, 2 = work prefs, 3 = success.
  int _step = 1;
  bool _submitting = false;

  String? _nameError;
  String? _mobileError;
  String? _pincodeError;
  String? _bike;
  String? _licence;
  String? _pan;
  String? _joining;
  String? _prefsError;

  @override
  void initState() {
    super.initState();
    _prefillFromAccount();
  }

  void _prefillFromAccount() {
    final auth = ref.read(authProvider);
    final applicant = auth.effectiveApplicant;
    final prefs = auth.preferences;
    final user = auth.user;

    _nameController.text =
        (applicant.name.isNotEmpty ? applicant.name : user?.name ?? '').trim();
    _mobileController.text = user?.mobile ?? auth.mobile ?? '';
    _pincodeController.text = (applicant.pincode.isNotEmpty
            ? applicant.pincode
            : prefs.pincode.isNotEmpty
                ? prefs.pincode
                : widget.job.pincode)
        .trim();

    _bike = _choiceOrNull(applicant.hasBike);
    _licence = _choiceOrNull(
      applicant.hasLicence.isNotEmpty ? applicant.hasLicence : prefs.licence,
    );
    _pan = _choiceOrNull(applicant.hasPan);
    _joining =
        applicant.joining.trim().isNotEmpty == true ? applicant.joining : null;

    final complete = auth.hasCompleteApplyProfile &&
        _nameController.text.trim().length >= 2 &&
        RegExp(r'^[6-9]\d{9}$').hasMatch(_mobileController.text.trim()) &&
        RegExp(r'^[1-9]\d{5}$').hasMatch(_pincodeController.text.trim()) &&
        _bike != null &&
        _licence != null &&
        _pan != null &&
        _joining != null;

    _step = complete ? 0 : 1;
  }

  String? _choiceOrNull(String? value) {
    if (value == 'Yes' || value == 'No') return value;
    return null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _persistApplicantDetails() async {
    if (!ref.read(authProvider).signedIn) return;
    await ref.read(authProvider.notifier).saveApplicantDetails(
          ApplicantDetails(
            name: _nameController.text.trim(),
            pincode: _pincodeController.text.trim(),
            hasBike: _bike ?? '',
            hasLicence: _licence ?? '',
            hasPan: _pan ?? '',
            joining: _joining ?? '',
          ),
        );
  }

  bool _validateStep1() {
    final name = _nameController.text.trim();
    final mobile = _mobileController.text.trim();
    final pincode = _pincodeController.text.trim();

    String? nameError;
    String? mobileError;
    String? pincodeError;

    if (name.length < 2) {
      nameError = 'Enter your full name.';
    }
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile)) {
      mobileError = 'Enter a valid 10-digit Indian mobile number.';
    }
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(pincode)) {
      pincodeError = 'Enter a valid 6-digit pincode.';
    }

    setState(() {
      _nameError = nameError;
      _mobileError = mobileError;
      _pincodeError = pincodeError;
    });

    return nameError == null && mobileError == null && pincodeError == null;
  }

  bool _validateStep2() {
    final missing = _bike == null ||
        _licence == null ||
        _pan == null ||
        _joining == null;
    setState(() {
      _prefsError =
          missing ? 'Answer every question before submitting.' : null;
    });
    return !missing;
  }

  void _goNext() {
    if (!_validateStep1()) return;
    setState(() => _step = 2);
  }

  Future<void> _submit({bool fromSavedProfile = false}) async {
    if (_submitting) return;
    if (!fromSavedProfile && !_validateStep2()) return;

    setState(() => _submitting = true);
    try {
      await _persistApplicantDetails();
      await ref.read(gigkaroApiProvider).submitApplication(
            jobId: widget.job.id,
            name: _nameController.text.trim(),
            mobile: _mobileController.text.trim(),
            pincode: _pincodeController.text.trim(),
            bike: _bike ?? '',
            licence: _licence ?? '',
            pan: _pan ?? '',
            joining: _joining ?? '',
          );
      ref.invalidate(applicationsProvider);
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _step = 3;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppError(
        context,
        e,
        message: 'Couldn’t submit application. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final job = widget.job;

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _step == 3 ? 'Submitted' : 'Apply',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppColors.foreground,
          ),
        ),
      ),
      body: SafeArea(
        child: _step == 3
            ? _SuccessView(
                job: job,
                onDone: () {
                  context.pop();
                  context.pop();
                },
              )
            : _step == 0
                ? _SavedProfileReview(
                    job: job,
                    name: _nameController.text.trim(),
                    mobile: _mobileController.text.trim(),
                    pincode: _pincodeController.text.trim(),
                    bike: _bike ?? '',
                    licence: _licence ?? '',
                    pan: _pan ?? '',
                    joining: _joining ?? '',
                    submitting: _submitting,
                    onEdit: () => setState(() => _step = 1),
                    onSubmit: () => _submit(fromSavedProfile: true),
                  )
                : ListView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                children: [
                  Text(
                    _step == 1
                        ? 'Your next opportunity starts here.'
                        : 'A little about your work preferences.',
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                      color: AppColors.foreground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${job.title} at ${job.company} · ${job.area}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      height: 1.45,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _StepProgress(step: _step),
                  const SizedBox(height: 10),
                  Text(
                    _step == 1
                        ? 'Step 1 of 2 · BASIC DETAILS'
                        : 'Step 2 of 2 · WORK PREFERENCES',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 22),
                  if (_step == 1) ...[
                    _LabeledField(
                      label: 'Your name',
                      error: _nameError,
                      child: TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          'Enter your full name',
                          textTheme,
                        ),
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    _LabeledField(
                      label: 'Mobile number',
                      error: _mobileError,
                      child: Row(
                        children: [
                          Text(
                            '+91',
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 22,
                            margin:
                                const EdgeInsets.symmetric(horizontal: 12),
                            color: const Color(0xFFE4E9F1),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _mobileController,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              decoration: _inputDecoration(
                                '10-digit mobile number',
                                textTheme,
                              ),
                              onChanged: (_) {
                                if (_mobileError != null) {
                                  setState(() => _mobileError = null);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _LabeledField(
                      label: 'Your pincode',
                      error: _pincodeError,
                      child: TextField(
                        controller: _pincodeController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        decoration: _inputDecoration(
                          '6-digit pincode',
                          textTheme,
                        ),
                        onChanged: (_) {
                          if (_pincodeError != null) {
                            setState(() => _pincodeError = null);
                          }
                        },
                        onSubmitted: (_) => _goNext(),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _goNext,
                      child: const Text('Continue'),
                    ),
                  ] else ...[
                    if (_prefsError != null) ...[
                      Text(
                        _prefsError!,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 14,
                          color: AppColors.roseFg,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    _ChoiceQuestion(
                      label: 'Do you have a bike?',
                      value: _bike,
                      choices: const ['Yes', 'No'],
                      onChanged: (v) => setState(() {
                        _bike = v;
                        _prefsError = null;
                      }),
                    ),
                    const SizedBox(height: 18),
                    _ChoiceQuestion(
                      label: 'Do you have a driving licence?',
                      value: _licence,
                      choices: const ['Yes', 'No'],
                      onChanged: (v) => setState(() {
                        _licence = v;
                        _prefsError = null;
                      }),
                    ),
                    const SizedBox(height: 18),
                    _ChoiceQuestion(
                      label: 'Do you have a PAN card?',
                      value: _pan,
                      choices: const ['Yes', 'No'],
                      onChanged: (v) => setState(() {
                        _pan = v;
                        _prefsError = null;
                      }),
                    ),
                    const SizedBox(height: 18),
                    _ChoiceQuestion(
                      label: 'When can you join?',
                      value: _joining,
                      choices: const [
                        'Immediately',
                        'Within 7 Days',
                        'Later',
                      ],
                      onChanged: (v) => setState(() {
                        _joining = v;
                        _prefsError = null;
                      }),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _submitting
                                ? null
                                : () => setState(() => _step = 1),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(46),
                              foregroundColor: AppColors.foreground,
                              side: const BorderSide(
                                color: Color(0xFFDCE3EE),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: const Text('Back'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: _submitting ? null : _submit,
                            child: _submitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Submit application'),
                          ),
                        ),
                      ],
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
        color: const Color(0xFF9AA6B5),
      ),
      border: InputBorder.none,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
    );
  }
}

class _StepProgress extends StatefulWidget {
  const _StepProgress({required this.step});

  final int step;

  
  @override
  State<_StepProgress> createState() => _StepProgressState();
}
class _StepProgressState extends State<_StepProgress> {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: widget.step >= 2 ? AppColors.primary : const Color(0xFFDCE3EE),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
      ],
    );
  
  }
}


class _LabeledField extends StatefulWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.error,
  });

  final String label;
  final Widget child;
  final String? error;

  
  @override
  State<_LabeledField> createState() => _LabeledFieldState();
}
class _LabeledFieldState extends State<_LabeledField> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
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
            border: Border.all(
              color: widget.error != null
                  ? const Color(0xFFE8A0A3)
                  : AppColors.fieldBorder,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08254C7B),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: widget.child,
        ),
        if (widget.error != null) ...[
          const SizedBox(height: 6),
          Text(
            widget.error!,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: AppColors.roseFg,
            ),
          ),
        ],
      ],
    );
  
  }
}


class _ChoiceQuestion extends StatefulWidget {
  const _ChoiceQuestion({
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
  State<_ChoiceQuestion> createState() => _ChoiceQuestionState();
}
class _ChoiceQuestionState extends State<_ChoiceQuestion> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: textTheme.titleSmall?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in widget.choices)
              Material(
                color: widget.value == choice
                    ? AppColors.primarySubtle
                    : Colors.white,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: () => widget.onChanged(choice),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: widget.value == choice
                            ? AppColors.primary
                            : AppColors.fieldBorder,
                      ),
                    ),
                    child: Text(
                      choice,
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: widget.value == choice
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  
  }
}


class _SavedProfileReview extends StatelessWidget {
  const _SavedProfileReview({
    required this.job,
    required this.name,
    required this.mobile,
    required this.pincode,
    required this.bike,
    required this.licence,
    required this.pan,
    required this.joining,
    required this.submitting,
    required this.onEdit,
    required this.onSubmit,
  });

  final Job job;
  final String name;
  final String mobile;
  final String pincode;
  final String bike;
  final String licence;
  final String pan;
  final String joining;
  final bool submitting;
  final VoidCallback onEdit;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      children: [
        Text(
          'Ready to apply with your saved details.',
          style: textTheme.headlineSmall?.copyWith(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${job.title} at ${job.company} · ${job.area}',
          style: textTheme.bodyMedium?.copyWith(
            fontSize: 14,
            height: 1.45,
            color: AppColors.mutedForeground,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'USING YOUR PROFILE',
          style: textTheme.labelSmall?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _ReviewRow(label: 'Name', value: name),
              _ReviewRow(label: 'Mobile', value: '+91 $mobile'),
              _ReviewRow(label: 'Pincode', value: pincode),
              _ReviewRow(label: 'Bike', value: bike),
              _ReviewRow(label: 'Licence', value: licence),
              _ReviewRow(label: 'PAN card', value: pan),
              _ReviewRow(label: 'Joining', value: joining, showDivider: false),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Collected at signup so you don’t fill this again for every job.',
          style: textTheme.bodySmall?.copyWith(
            fontSize: 12,
            height: 1.45,
            color: AppColors.bodyMuted,
          ),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: submitting ? null : onSubmit,
          child: submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : const Text('Submit application'),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: submitting ? null : onEdit,
          child: Text(
            'Edit details',
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 88,
                child: Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: AppColors.divider),
      ],
    );
  }
}

class _SuccessView extends StatefulWidget {
  const _SuccessView({
    required this.job,
    required this.onDone,
  });

  final Job job;
  final VoidCallback onDone;

  
  @override
  State<_SuccessView> createState() => _SuccessViewState();
}
class _SuccessViewState extends State<_SuccessView> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.greenBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              size: 40,
              color: AppColors.greenFg,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'You’re all set!',
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'We saved your details for ${widget.job.title}. The recruiter can contact you on the mobile number you shared.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(flex: 2),
          FilledButton(
            onPressed: widget.onDone,
            child: const Text('Done'),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              context.pop();
              context.pop();
            },
            child: Text(
              'Back to jobs',
              style: textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  
  }
}

