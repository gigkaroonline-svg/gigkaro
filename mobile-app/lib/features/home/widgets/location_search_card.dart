import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/home_data.dart';
import '../../../core/models/location_hit.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/providers/job_search_provider.dart';
import '../../../core/providers/jobs_provider.dart';
import '../../../core/theme/app_colors.dart';

/// Mobile-styled location search matching the website ≤600px layout.
class LocationSearchCard extends ConsumerStatefulWidget {
  const LocationSearchCard({super.key, this.compact = false, this.onFindJobs});

  final bool compact;
  final VoidCallback? onFindJobs;

  @override
  ConsumerState<LocationSearchCard> createState() => _LocationSearchCardState();
}

class _LocationSearchCardState extends ConsumerState<LocationSearchCard> {
  final _locationController = TextEditingController();
  final _locationFocus = FocusNode();
  String? _category;
  Timer? _debounce;
  List<LocationHit> _suggestions = const [];
  bool _locating = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _locationFocus.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _onLocationChanged(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      setState(() => _suggestions = const []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final hits = await ref.read(gigkaroApiProvider).searchLocations(q: q);
        if (!mounted) return;
        setState(() => _suggestions = hits);
      } catch (_) {
        if (!mounted) return;
        setState(() => _suggestions = const []);
      }
    });
  }

  void _selectSuggestion(LocationHit hit) {
    _locationFocus.unfocus();
    final text = hit.pincode.isNotEmpty ? hit.pincode : hit.label;
    _locationController.text = text;
    setState(() => _suggestions = const []);
  }

  void _goJobs() {
    if (widget.onFindJobs != null) {
      widget.onFindJobs!();
    } else {
      context.go('/jobs');
    }
  }

  void _applySearch({required String location, required String categoryId}) {
    final category = preferredCategoryLabel(categoryId);
    ref.read(jobSearchProvider.notifier).set(
          location: location,
          category: category == 'All' ? '' : category,
          radius: '10',
        );
    ref.read(jobsFilterProvider.notifier).update(
          (f) => f.copyWith(
            locationText: location,
            categoryFilters: categoryFiltersFromRaw(category),
            clearEmployment: true,
            clearShift: true,
            todayOnly: false,
            immediateOnly: false,
          ),
        );
    ref.read(jobsListPageProvider.notifier).reset();
  }

  String _categoryLabel() {
    if (_category == null || _category!.isEmpty) return 'All job categories';
    for (final c in HomeData.categories) {
      if (c.id == _category) return c.title;
    }
    return 'All job categories';
  }

  Future<void> _pickCategory() async {
    final selectedId = _category ?? '';
    final selected = await context.push<String>(
      '/categories?pick=1&selected=${Uri.encodeComponent(selectedId)}',
    );
    if (!mounted || selected == null) return;
    setState(() => _category = selected.isEmpty ? null : selected);
  }

  void _submit() {
    _locationFocus.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    final raw = _locationController.text.trim();
    if (raw.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Enter a pincode or location to find jobs.'),
        ),
      );
      return;
    }
    final pin = RegExp(r'\b(\d{6})\b').firstMatch(raw)?.group(1);
    _applySearch(location: pin ?? raw, categoryId: _category ?? '');
    setState(() => _suggestions = const []);
    _goJobs();
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text('Location permission is needed to find nearby jobs.'),
          ),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      final nearest = await ref
          .read(gigkaroApiProvider)
          .fetchNearestLocation(
            lat: position.latitude,
            lng: position.longitude,
          );
      if (!mounted) return;

      if (nearest.distanceKm > 80) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            duration: Duration(seconds: 2),
            content: Text(
              'No GigKaro pincode within 80 km. Enter a location manually.',
            ),
          ),
        );
        return;
      }

      _locationController.text = nearest.location.pincode;
      _applySearch(
        location: nearest.location.pincode,
        categoryId: _category ?? '',
      );
      _goJobs();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Couldn’t detect location. Try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.borderSoft),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08254C7B),
                blurRadius: 15,
                offset: Offset(0, 4),
              ),
            ],
          ),
          padding: EdgeInsets.all(widget.compact ? 6 : 8),
          child: Column(
            children: [
              _FieldRow(
                icon: Icons.location_on_outlined,
                label: 'Your neighbourhood',
                child: TextField(
                  controller: _locationController,
                  focusNode: _locationFocus,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: widget.compact ? 12 : 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF344054),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Enter pincode or location',
                    hintStyle: textTheme.bodyMedium?.copyWith(
                      fontSize: widget.compact ? 12 : 14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF778293),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  textInputAction: TextInputAction.search,
                  onChanged: _onLocationChanged,
                  onTapOutside: (_) => _locationFocus.unfocus(),
                  onSubmitted: (_) => _submit(),
                ),
              ),
              if (_suggestions.isNotEmpty) ...[
                const Divider(height: 1, color: Color(0xFFEDF0F5)),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: _suggestions.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: Color(0xFFEDF0F5)),
                    itemBuilder: (context, index) {
                      final hit = _suggestions[index];
                      return ListTile(
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        title: Text(
                          hit.label,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => _selectSuggestion(hit),
                      );
                    },
                  ),
                ),
              ],
              if (!widget.compact) ...[
                const Divider(height: 1, color: Color(0xFFEDF0F5)),
                InkWell(
                  onTap: _pickCategory,
                  borderRadius: BorderRadius.circular(8),
                  child: _FieldRow(
                    icon: Icons.work_outline,
                    label: 'What kind of work?',
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.mutedForeground,
                    ),
                    child: Text(
                      _categoryLabel(),
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF344054),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                height: widget.compact ? 48 : 46,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.search, size: 18),
                  label: Text(
                    widget.compact ? 'Find Jobs Near Me' : 'Find Jobs',
                    style: textTheme.labelLarge?.copyWith(
                      fontSize: widget.compact ? 12 : 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.compact ? 15 : 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!widget.compact) ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _locating ? null : _useCurrentLocation,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_locating)
                    const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else
                    const Icon(Icons.near_me_outlined, size: 15),
                  const SizedBox(width: 6),
                  Text(
                    'Use my current location',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FieldRow extends StatefulWidget {
  const _FieldRow({
    required this.icon,
    required this.label,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Widget child;
  final Widget? trailing;

  @override
  State<_FieldRow> createState() => _FieldRowState();
}

class _FieldRowState extends State<_FieldRow> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Icon(widget.icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.label,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 3),
                widget.child,
              ],
            ),
          ),
          if (widget.trailing != null)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: widget.trailing!,
            ),
        ],
      ),
    );
  }
}
