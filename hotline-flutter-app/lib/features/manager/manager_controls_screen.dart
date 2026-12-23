import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../session/demo_role_controller.dart';
import 'manager_controls.dart';

enum ControlSection {
  assign('Assign'),
  targets('Targets'),
  callbacks('Callbacks'),
  performance('Performance'),
  history('History'),
  activity('Activity');

  const ControlSection(this.label);

  final String label;
}

class ManagerControlsScreen extends ConsumerStatefulWidget {
  const ManagerControlsScreen({super.key});

  @override
  ConsumerState<ManagerControlsScreen> createState() =>
      _ManagerControlsScreenState();
}

class _ManagerControlsScreenState extends ConsumerState<ManagerControlsScreen> {
  ControlSection _section = ControlSection.assign;
  AllocationMode _mode = AllocationMode.manual;
  final _search = TextEditingController();
  final _reason = TextEditingController();
  final _selected = <String>{};
  final _owners = <String>{};
  String? _historyRecruiter;
  bool _unassignedOnly = false;

  @override
  void dispose() {
    _search.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(demoRoleProvider);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    if (role == RecruiterRole.recruiter) {
      return const ContentFrame(
        child: EmptyState(
          icon: Icons.admin_panel_settings_outlined,
          title: 'Manager controls',
          message:
              'Switch to the Manager demo role to assign work, set targets, and review the team.',
        ),
      );
    }

    final snapshot = ref.watch(mockRepositoryProvider);
    final now = DateTime.now();

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  'Assignments, targets, and team review stay in this demo workspace.',
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => _previewExport(snapshot, now),
                child: const Text('Export preview'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilterBar<ControlSection>(
            selected: _section,
            onSelected: (value) => setState(() => _section = value),
            options: [
              for (final section in ControlSection.values)
                FilterOption(value: section, label: section.label),
            ],
          ),
          const SizedBox(height: 16),
          switch (_section) {
            ControlSection.assign => _assign(snapshot, text),
            ControlSection.targets => _TargetEditor(
              people: fieldRecruiters(snapshot),
              saved: snapshot.targets,
              onSave: _saveTargets,
            ),
            ControlSection.callbacks => _callbacks(snapshot, now, text),
            ControlSection.performance => _performance(snapshot, now, text),
            ControlSection.history => _history(snapshot, text),
            ControlSection.activity => _activity(snapshot, text),
          },
        ],
      ),
    );
  }

  Widget _assign(DemoSnapshot snapshot, TextTheme text) {
    final recruiters = fieldRecruiters(snapshot);
    final visible = [
      for (final row in assignmentRows(snapshot))
        if (assignmentMatches(row, _search.text))
          if (!_unassignedOnly || row.recruiterId == null) row,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How to assign', style: text.titleMedium),
        const SizedBox(height: 8),
        FilterBar<AllocationMode>(
          selected: _mode,
          onSelected: (value) => setState(() {
            _mode = value;
            while (value == AllocationMode.manual && _owners.length > 1) {
              _owners.remove(_owners.first);
            }
          }),
          options: const [
            FilterOption(value: AllocationMode.manual, label: 'Manual'),
            FilterOption(value: AllocationMode.equal, label: 'Equal split'),
          ],
        ),
        const SizedBox(height: 12),
        Text('Recruiters', style: text.titleSmall),
        const SizedBox(height: 4),
        Text(
          'The number is their current open workload.',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final person in recruiters)
              FilterChip(
                key: ValueKey('owner-${person.id}'),
                label: Text(
                  '${person.name} · ${openWorkload(snapshot, person.id)} open',
                ),
                selected: _owners.contains(person.id),
                onSelected: (selected) => setState(() {
                  if (_mode == AllocationMode.manual) {
                    _owners
                      ..clear()
                      ..add(person.id);
                    return;
                  }
                  if (selected) {
                    _owners.add(person.id);
                  } else {
                    _owners.remove(person.id);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _reason,
          decoration: const InputDecoration(
            labelText: 'Reason',
            hintText: 'Required when someone already has an owner',
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () => _preview(snapshot, recruiters),
          child: const Text('Preview allocation'),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search name or phone',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            FilterChip(
              label: const Text('Unassigned only'),
              selected: _unassignedOnly,
              onSelected: (value) => setState(() => _unassignedOnly = value),
            ),
            TextButton(
              onPressed: visible.isEmpty
                  ? null
                  : () => setState(() {
                      _selected.addAll(visible.map((row) => row.entryId));
                    }),
              child: const Text('Select visible'),
            ),
            TextButton(
              onPressed: _selected.isEmpty
                  ? null
                  : () => setState(_selected.clear),
              child: const Text('Clear'),
            ),
          ],
        ),
        Text(
          '${_selected.length} selected · ${visible.length} shown',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.person_search_outlined,
              title: 'No candidates in this view',
              message: 'Try another name, phone, or the unassigned filter.',
            ),
          )
        else
          for (final row in visible)
            CheckboxListTile(
              key: ValueKey('assign-${row.entryId}'),
              value: _selected.contains(row.entryId),
              onChanged: (checked) => setState(() {
                if (checked ?? false) {
                  _selected.add(row.entryId);
                } else {
                  _selected.remove(row.entryId);
                }
              }),
              contentPadding: EdgeInsets.zero,
              title: Text(row.candidateName),
              subtitle: Text('${row.jobTitle} · ${row.recruiterName}'),
              secondary: row.recruiterId == null
                  ? const StatusChip(
                      label: 'Unassigned',
                      tone: StatusTone.warning,
                    )
                  : null,
            ),
      ],
    );
  }

  Widget _callbacks(DemoSnapshot snapshot, DateTime now, TextTheme text) {
    final rows = overdueCallbacks(snapshot, now);
    if (rows.isEmpty) {
      return const AppCard(
        child: EmptyState(
          compact: true,
          icon: Icons.phone_callback_outlined,
          title: 'No overdue callbacks',
          message: 'Open callbacks that are past their time show up here.',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${rows.length} overdue', style: text.titleMedium),
        const SizedBox(height: 8),
        for (final row in rows) ...[
          AppCard(
            onTap: () =>
                context.push(AppRoutes.candidate(row.callback.candidateId)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.candidateName, style: text.titleSmall),
                Text(row.callback.reason, style: text.bodyMedium),
                Text(
                  '${row.recruiterName} · ${row.jobTitle} · ${formatDue(row.callback.dueAt, now)}',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _performance(DemoSnapshot snapshot, DateTime now, TextTheme text) {
    final rows = recruiterPace(snapshot, now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Today’s calls, talk time, and interviews against each daily target. Attempts count dials. Interviews count people.',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final row in rows) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: text.titleSmall),
                const SizedBox(height: 4),
                Text(
                  '${row.attempts} of ${row.callTarget} calls',
                  style: text.bodyMedium,
                ),
                Text(
                  '${formatDuration(row.talkTime)} of ${formatDuration(row.talkTarget)} talk',
                  style: text.bodyMedium,
                ),
                Text(
                  '${row.interviews} of ${row.interviewTarget} interviews',
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _history(DemoSnapshot snapshot, TextTheme text) {
    final recruiters = fieldRecruiters(snapshot);
    final rows = teamHistory(snapshot, recruiterId: _historyRecruiter);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Each call stays with the recruiter who handled it. Recording markers are not played.',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey('history-${_historyRecruiter ?? _any}'),
          initialValue: _historyRecruiter ?? _any,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Recruiter'),
          items: [
            const DropdownMenuItem(value: _any, child: Text('All recruiters')),
            for (final person in recruiters)
              DropdownMenuItem(value: person.id, child: Text(person.name)),
          ],
          onChanged: (value) => setState(() {
            _historyRecruiter = value == null || value == _any ? null : value;
          }),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.history,
              title: 'No calls in this view',
              message:
                  'Team call history uses the same call records as the dialer.',
            ),
          )
        else
          for (final row in rows.take(40)) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.candidateName, style: text.titleSmall),
                  Text(
                    '${row.recruiterName} · ${formatSchedule(row.call.endedAt)}',
                    style: text.bodySmall,
                  ),
                  Text(
                    '${row.call.outcome.label} · ${row.call.disposition?.label ?? 'No disposition'} · ${formatDuration(row.call.talkTime)}',
                    style: text.bodyMedium,
                  ),
                  Text(
                    row.recordingLabel,
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }

  Widget _activity(DemoSnapshot snapshot, TextTheme text) {
    if (snapshot.managerLog.isEmpty) {
      return const AppCard(
        child: EmptyState(
          compact: true,
          icon: Icons.receipt_long_outlined,
          title: 'No local changes yet',
          message:
              'Assignment and target changes are listed here after you confirm them.',
        ),
      );
    }
    return Column(
      children: [
        for (final entry in snapshot.managerLog) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.summary, style: text.bodyMedium),
                const SizedBox(height: 4),
                Text(
                  '${snapshot.recruiterById(entry.actorId)?.name ?? 'Manager'} · ${formatSchedule(entry.at)}',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  void _preview(DemoSnapshot snapshot, List<Recruiter> recruiters) {
    final selected = [
      for (final row in assignmentRows(snapshot))
        if (_selected.contains(row.entryId)) row,
    ];
    final chosen = [
      for (final person in recruiters)
        if (_owners.contains(person.id)) person,
    ];
    final preview = buildAllocation(
      selected: selected,
      recruiters: chosen,
      mode: _mode,
      reason: _reason.text,
    );
    if (!preview.canSave) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(preview.error ?? 'Nothing to assign')),
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final grouped = <String, List<String>>{};
        for (final move in preview.moves) {
          grouped
              .putIfAbsent(move.to.name, () => [])
              .add(move.row.candidateName);
        }
        final names = grouped.keys.toList()..sort();
        return AlertDialog(
          title: const Text('Confirm assignment'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420, maxHeight: 360),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final name in names) ...[
                    Text(
                      name,
                      style: Theme.of(dialogContext).textTheme.titleSmall,
                    ),
                    Text(grouped[name]!.join(', ')),
                    const SizedBox(height: 8),
                  ],
                  if (_reason.text.trim().isNotEmpty)
                    Text('Reason · ${_reason.text.trim()}'),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Back'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _confirm(preview);
              },
              child: const Text('Save assignment'),
            ),
          ],
        );
      },
    );
  }

  void _confirm(AllocationPreview preview) {
    final actor = ref.read(currentRecruiterProvider);
    final saved = ref
        .read(mockRepositoryProvider.notifier)
        .applyAllocation(
          actorId: actor.id,
          moves: [
            for (final move in preview.moves)
              (entryId: move.row.entryId, toRecruiterId: move.to.id),
          ],
          reason: _reason.text,
          summary: allocationSummary(preview.moves, _reason.text),
        );
    if (!saved || !mounted) return;
    setState(() {
      _selected.clear();
      _reason.clear();
    });
  }

  void _saveTargets(List<DailyTarget> targets) {
    final actor = ref.read(currentRecruiterProvider);
    final saved = ref
        .read(mockRepositoryProvider.notifier)
        .saveDailyTargets(actorId: actor.id, targets: targets);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved ? 'Daily targets saved' : 'Those targets are already saved',
        ),
      ),
    );
  }

  void _previewExport(DemoSnapshot snapshot, DateTime now) {
    final report = buildControlsExport(snapshot, now);
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(report.title),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in report.lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(line),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}

class _TargetEditor extends StatefulWidget {
  const _TargetEditor({
    required this.people,
    required this.saved,
    required this.onSave,
  });

  final List<Recruiter> people;
  final List<DailyTarget> saved;
  final ValueChanged<List<DailyTarget>> onSave;

  @override
  State<_TargetEditor> createState() => _TargetEditorState();
}

class _TargetEditorState extends State<_TargetEditor> {
  late final Map<String, TextEditingController> _calls;
  late final Map<String, TextEditingController> _talk;
  late final Map<String, TextEditingController> _interviews;

  @override
  void initState() {
    super.initState();
    _calls = {};
    _talk = {};
    _interviews = {};
    for (final person in widget.people) {
      final target = _saved(person.id);
      _calls[person.id] = TextEditingController(text: '${target.calls}');
      _talk[person.id] = TextEditingController(text: '${target.talkMinutes}');
      _interviews[person.id] = TextEditingController(
        text: '${target.interviews}',
      );
    }
  }

  @override
  void didUpdateWidget(_TargetEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final person in widget.people) {
      final next = _saved(person.id);
      DailyTarget? previous;
      for (final item in oldWidget.saved) {
        if (item.recruiterId == person.id) previous = item;
      }
      if (previous != null && previous.sameAs(next)) continue;
      _calls[person.id]?.text = '${next.calls}';
      _talk[person.id]?.text = '${next.talkMinutes}';
      _interviews[person.id]?.text = '${next.interviews}';
    }
  }

  DailyTarget _saved(String id) {
    for (final target in widget.saved) {
      if (target.recruiterId == id) return target;
    }
    return DailyTarget(
      recruiterId: id,
      calls: 0,
      talkMinutes: 0,
      interviews: 0,
    );
  }

  @override
  void dispose() {
    for (final controller in [
      ..._calls.values,
      ..._talk.values,
      ..._interviews.values,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Daily targets for calls, talk time in minutes, and interviews.',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final person in widget.people) ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.name, style: text.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _number('Calls', _calls[person.id]!),
                    _number('Talk minutes', _talk[person.id]!),
                    _number('Interviews', _interviews[person.id]!),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton(onPressed: _submit, child: const Text('Save targets')),
      ],
    );
  }

  Widget _number(String label, TextEditingController controller) {
    return SizedBox(
      width: 140,
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  void _submit() {
    final targets = <DailyTarget>[];
    for (final person in widget.people) {
      final calls = int.tryParse(_calls[person.id]!.text);
      final talk = int.tryParse(_talk[person.id]!.text);
      final interviews = int.tryParse(_interviews[person.id]!.text);
      if (calls == null || talk == null || interviews == null) return;
      targets.add(
        DailyTarget(
          recruiterId: person.id,
          calls: calls,
          talkMinutes: talk,
          interviews: interviews,
        ),
      );
    }
    widget.onSave(targets);
  }
}

const _any = '__any__';
