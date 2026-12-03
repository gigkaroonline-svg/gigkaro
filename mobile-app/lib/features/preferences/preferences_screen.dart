import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/home_data.dart';
import '../../core/profile/candidate_profile.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/core_providers.dart';
import '../../core/providers/job_search_provider.dart';
import '../../core/providers/jobs_provider.dart';
import '../../core/theme/app_colors.dart';

enum PreferencesSection { all, categories, location, work }

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key, this.section = PreferencesSection.all});

  final PreferencesSection section;

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  late CandidateProfileDraft _draft;
  late final TextEditingController _pincodeController;
  late final TextEditingController _cityController;
  bool _saving = false;
  bool _lookingUpCity = false;
  Timer? _pincodeLookup;
  int _pincodeLookupToken = 0;

  String? _pincodeError;
  String? _cityError;
  String? _categoryError;
  String? _radiusError;
  String? _employmentError;
  String? _shiftError;
  String? _vehicleError;
  String? _licenceError;

  bool get _showCategories =>
      widget.section == PreferencesSection.all ||
      widget.section == PreferencesSection.categories;

  bool get _showLocation =>
      widget.section == PreferencesSection.all ||
      widget.section == PreferencesSection.location;

  bool get _showWork =>
      widget.section == PreferencesSection.all ||
      widget.section == PreferencesSection.work;

  String get _title => switch (widget.section) {
        PreferencesSection.categories => 'Preferred Job Categories',
        PreferencesSection.location => 'Preferred Location',
        PreferencesSection.work => 'Work Preferences',
        PreferencesSection.all => 'Preferences',
      };

  String get _subtitle => switch (widget.section) {
        PreferencesSection.categories =>
          'Choose the job category you want to see nearby.',
        PreferencesSection.location =>
          'Set where you want to find gigs around you.',
        PreferencesSection.work =>
          'Tell us how you prefer to work — type, shift and vehicle.',
        PreferencesSection.all =>
          'Pincode, categories and how you want to work — required so we can match nearby gigs.',
      };

  @override
  void initState() {
    super.initState();
    _draft = ref.read(authProvider).preferences.copy();
    _pincodeController = TextEditingController(text: _draft.pincode);
    _cityController = TextEditingController(text: _draft.city);
  }

  @override
  void dispose() {
    _pincodeLookup?.cancel();
    _pincodeController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _onPincodeChanged(String value) {
    if (_pincodeError != null) {
      setState(() => _pincodeError = null);
    }
    _pincodeLookup?.cancel();
    final pin = value.trim();
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(pin)) return;
    _pincodeLookup = Timer(
      const Duration(milliseconds: 350),
      () => _resolveCityFromPincode(pin),
    );
  }

  Future<void> _resolveCityFromPincode(String pincode) async {
    final token = ++_pincodeLookupToken;
    setState(() => _lookingUpCity = true);
    try {
      final hit =
          await ref.read(gigkaroApiProvider).fetchLocationByPincode(pincode);
      if (!mounted || token != _pincodeLookupToken) return;
      final city = hit?.city.trim() ?? '';
      if (city.isEmpty) return;
      _cityController.text = city;
      _draft = _draft.copyWith(pincode: pincode, city: city);
      if (_cityError != null) {
        setState(() => _cityError = null);
      } else {
        setState(() {});
      }
    } catch (_) {
      // Keep the existing city when lookup fails offline.
    } finally {
      if (mounted && token == _pincodeLookupToken) {
        setState(() => _lookingUpCity = false);
      }
    }
  }

  void _syncJobsLocation(String pincode) {
    final pin = pincode.trim();
    if (pin.isEmpty) return;
    ref.read(jobSearchProvider.notifier).set(location: pin);
    ref.read(jobsFilterProvider.notifier).update(
          (f) => f.copyWith(locationText: pin),
        );
    ref.read(jobsListPageProvider.notifier).reset();
  }

  bool _validate() {
    _draft = _draft.copyWith(
      pincode: _pincodeController.text.trim(),
      city: _cityController.text.trim(),
    );

    String? pincodeError;
    String? cityError;
    String? categoryError;
    String? radiusError;
    String? employmentError;
    String? shiftError;
    String? vehicleError;
    String? licenceError;

    if (_showLocation) {
      if (!RegExp(r'^[1-9]\d{5}$').hasMatch(_draft.pincode)) {
        pincodeError = 'Enter a valid 6-digit pincode.';
      }
      if (_draft.city.length < 2) {
        cityError = 'Enter your city.';
      }
      if (_draft.radius.isEmpty) {
        radiusError = 'Choose a search radius.';
      }
    }
    if (_showCategories && _draft.category.isEmpty) {
      categoryError = 'Choose preferred work.';
    }
    if (_showWork) {
      if (_draft.employmentType.isEmpty) {
        employmentError = 'Choose a job type.';
      }
      if (_draft.shift.isEmpty) {
        shiftError = 'Choose a preferred shift.';
      }
      if (_draft.vehicle.isEmpty) {
        vehicleError = 'Choose a vehicle option.';
      }
      if (_draft.licence.isEmpty) {
        licenceError = 'Tell us if you have a driving licence.';
      }
    }

    setState(() {
      _pincodeError = pincodeError;
      _cityError = cityError;
      _categoryError = categoryError;
      _radiusError = radiusError;
      _employmentError = employmentError;
      _shiftError = shiftError;
      _vehicleError = vehicleError;
      _licenceError = licenceError;
    });

    return pincodeError == null &&
        cityError == null &&
        categoryError == null &&
        radiusError == null &&
        employmentError == null &&
        shiftError == null &&
        vehicleError == null &&
        licenceError == null;
  }

  void _showSavedMessage(String message) {
    if (!mounted || message.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(message),
        ),
      );
  }

  Future<void> _save() async {
    if (_saving || !_validate()) return;

    setState(() => _saving = true);
    final pin = _pincodeController.text.trim();
    _draft = _draft.copyWith(
      pincode: pin,
      city: _cityController.text.trim(),
    );

    late final String message;
    try {
      await ref.read(authProvider.notifier).savePreferences(_draft);
      message = ref.read(authProvider).signedIn
          ? 'Preferences saved to your account'
          : 'Preferences saved on this device. Sign in to keep them with your account.';
    } on ApiException catch (_) {
      message =
          'Couldn’t sync preferences. They’re saved locally — try again when online.';
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Couldn’t save preferences. Please try again.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    final savedPin = ref.read(authProvider).preferences.pincode.trim();
    _syncJobsLocation(savedPin.isNotEmpty ? savedPin : pin);
    setState(() => _saving = false);
    // Stay on this screen after save — back arrow returns to Profile.
    _showSavedMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categories = HomeData.categories;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          _title,
          style: textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppColors.primary,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            _subtitle,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.5,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 22),
          if (_showLocation) ...[
            if (widget.section == PreferencesSection.all)
              const _SectionTitle('Preferred Location'),
            if (widget.section == PreferencesSection.all)
              const SizedBox(height: 12),
            _CapsuleField(
              label: 'Pincode',
              required: true,
              error: _pincodeError,
              child: TextField(
                controller: _pincodeController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: _decoration('6-digit pincode', textTheme),
                onChanged: _onPincodeChanged,
              ),
            ),
            const SizedBox(height: 12),
            _CapsuleField(
              label: 'City',
              required: true,
              error: _cityError,
              child: TextField(
                controller: _cityController,
                textCapitalization: TextCapitalization.words,
                decoration: _decoration(
                  _lookingUpCity ? 'Updating city…' : 'City',
                  textTheme,
                ).copyWith(
                  suffixIcon: _lookingUpCity
                      ? const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : null,
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                ),
                onChanged: (_) {
                  if (_cityError != null) {
                    setState(() => _cityError = null);
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            _ChoiceBlock(
              label: 'Preferred radius',
              required: true,
              error: _radiusError,
              value: _draft.radius,
              choices: [
                for (final e in ProfileOptions.radiusOptions) (e.$1, e.$2),
              ],
              onChanged: (v) => setState(() {
                _draft = _draft.copyWith(radius: v);
                _radiusError = null;
              }),
            ),
            if (_showCategories || _showWork) const SizedBox(height: 24),
          ],
          if (_showCategories) ...[
            if (widget.section == PreferencesSection.all)
              const _SectionTitle('Preferred Job Categories'),
            if (widget.section == PreferencesSection.all)
              const SizedBox(height: 12),
            _ChoiceBlock(
              label: 'Preferred work',
              required: true,
              error: _categoryError,
              value: _draft.category,
              choices: [for (final c in categories) (c.id, c.title)],
              onChanged: (v) => setState(() {
                _draft = _draft.copyWith(category: v);
                _categoryError = null;
              }),
            ),
            if (_showWork) const SizedBox(height: 24),
          ],
          if (_showWork) ...[
            if (widget.section == PreferencesSection.all)
              const _SectionTitle('Work Preferences'),
            if (widget.section == PreferencesSection.all)
              const SizedBox(height: 12),
            _ChoiceBlock(
              label: 'Job type',
              required: true,
              error: _employmentError,
              value: _draft.employmentType,
              choices: [
                for (final s in ProfileOptions.employmentTypes) (s, s),
              ],
              onChanged: (v) => setState(() {
                _draft = _draft.copyWith(employmentType: v);
                _employmentError = null;
              }),
            ),
            const SizedBox(height: 16),
            _ChoiceBlock(
              label: 'Preferred shift',
              required: true,
              error: _shiftError,
              value: _draft.shift,
              choices: [for (final s in ProfileOptions.shifts) (s, s)],
              onChanged: (v) => setState(() {
                _draft = _draft.copyWith(shift: v);
                _shiftError = null;
              }),
            ),
            const SizedBox(height: 16),
            _ChoiceBlock(
              label: 'Vehicle',
              required: true,
              error: _vehicleError,
              value: _draft.vehicle,
              choices: [for (final s in ProfileOptions.vehicles) (s, s)],
              onChanged: (v) => setState(() {
                _draft = _draft.copyWith(vehicle: v);
                _vehicleError = null;
              }),
            ),
            const SizedBox(height: 16),
            _ChoiceBlock(
              label: 'Driving licence',
              required: true,
              error: _licenceError,
              value: _draft.licence,
              choices: [
                for (final s in ProfileOptions.licenceOptions) (s, s),
              ],
              onChanged: (v) => setState(() {
                _draft = _draft.copyWith(licence: v);
                _licenceError = null;
              }),
            ),
          ],
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _saving ? () {} : _save,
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
                      'Save',
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String hint, TextTheme textTheme) {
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
  const _CapsuleField({
    required this.label,
    required this.child,
    this.required = false,
    this.error,
  });

  final String label;
  final Widget child;
  final bool required;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: textTheme.titleSmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedForeground,
              ),
            ),
            if (required) ...[
              const SizedBox(width: 4),
              Text(
                '*',
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.roseFg,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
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

class _ChoiceBlock extends StatelessWidget {
  const _ChoiceBlock({
    required this.label,
    required this.choices,
    required this.onChanged,
    this.value,
    this.required = false,
    this.error,
  });

  final String label;
  final List<(String, String)> choices;
  final String? value;
  final ValueChanged<String> onChanged;
  final bool required;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: textTheme.titleSmall?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.mutedForeground,
              ),
            ),
            if (required) ...[
              const SizedBox(width: 4),
              Text(
                '*',
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.roseFg,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in choices)
              Material(
                color: value == choice.$1
                    ? AppColors.primary
                    : AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: () => onChanged(choice.$1),
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    child: Text(
                      choice.$2,
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: value == choice.$1
                            ? Colors.white
                            : AppColors.foreground,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            error!,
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
