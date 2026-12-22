import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import 'candidate_directory.dart';

class CandidatesScreen extends ConsumerStatefulWidget {
  const CandidatesScreen({super.key});

  @override
  ConsumerState<CandidatesScreen> createState() => _CandidatesScreenState();
}

class _CandidatesScreenState extends ConsumerState<CandidatesScreen> {
  final _search = TextEditingController();
  String? _jobId;
  String? _recruiterId;
  String? _location;
  String? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final choices = candidateChoices(snapshot);
    final rows = candidateRows(
      snapshot,
      CandidateQuery(
        search: _search.text,
        jobId: _jobId,
        recruiterId: _recruiterId,
        location: _location,
        status: _status,
      ),
    );
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            'The same candidate records used by the queue, dialer, and callbacks.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search name or phone',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Choice(
                label: 'Job',
                value: _jobId ?? _any,
                options: {
                  _any: 'All jobs',
                  for (final job in choices.jobs) job.id: job.title,
                },
                onChanged: (value) => setState(() {
                  _jobId = value == _any ? null : value;
                }),
              ),
              _Choice(
                label: 'Recruiter',
                value: _recruiterId ?? _any,
                options: {
                  _any: 'All recruiters',
                  for (final person in choices.recruiters)
                    person.id: person.name,
                },
                onChanged: (value) => setState(() {
                  _recruiterId = value == _any ? null : value;
                }),
              ),
              _Choice(
                label: 'Location',
                value: _location ?? _any,
                options: {
                  _any: 'All locations',
                  for (final city in choices.locations) city: city,
                },
                onChanged: (value) => setState(() {
                  _location = value == _any ? null : value;
                }),
              ),
              _Choice(
                label: 'Status',
                value: _status ?? _any,
                options: {
                  _any: 'All statuses',
                  for (final status in choices.statuses) status: status,
                },
                onChanged: (value) => setState(() {
                  _status = value == _any ? null : value;
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            rows.isEmpty ? 'No candidates' : '${rows.length} candidates',
            style: text.titleMedium,
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.person_search_outlined,
                title: 'No matching candidates',
                message:
                    'Try another name, phone, job, recruiter, location, or status.',
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 840) {
                  return _Table(
                    rows: rows,
                    onOpen: (id) => context.push(AppRoutes.candidate(id)),
                  );
                }
                return Column(
                  children: [
                    for (final row in rows) ...[
                      _CompactCard(
                        row: row,
                        onOpen: () =>
                            context.push(AppRoutes.candidate(row.candidate.id)),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.row, required this.onOpen});

  final CandidateRow row;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final candidate = row.candidate;
    return AppCard(
      onTap: onOpen,
      child: Row(
        children: [
          AvatarInitials(initials: initialsFor(candidate.name), size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(candidate.name, style: text.titleSmall),
                Text(candidate.phone, style: text.bodySmall),
                Text(
                  '${candidate.city} · ${row.jobTitle}',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusChip(label: row.status, tone: _tone(row.status)),
              const SizedBox(height: 4),
              Text(
                row.latestDisposition ?? candidateBlank,
                style: text.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.rows, required this.onOpen});

  final List<CandidateRow> rows;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final header = text.labelLarge;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                children: [
                  SizedBox(width: 200, child: Text('Candidate', style: header)),
                  SizedBox(width: 150, child: Text('Phone', style: header)),
                  SizedBox(width: 120, child: Text('Location', style: header)),
                  SizedBox(width: 180, child: Text('Job', style: header)),
                  SizedBox(width: 140, child: Text('Recruiter', style: header)),
                  SizedBox(width: 110, child: Text('Status', style: header)),
                  SizedBox(
                    width: 150,
                    child: Text('Disposition', style: header),
                  ),
                ],
              ),
            ),
            for (final row in rows) ...[
              const Divider(height: 1),
              InkWell(
                onTap: () => onOpen(row.candidate.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 200,
                        child: Text(row.candidate.name, style: text.titleSmall),
                      ),
                      SizedBox(
                        width: 150,
                        child: Text(
                          row.candidate.phone,
                          style: text.bodyMedium,
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: Text(row.candidate.city, style: text.bodyMedium),
                      ),
                      SizedBox(
                        width: 180,
                        child: Text(row.jobTitle, style: text.bodyMedium),
                      ),
                      SizedBox(
                        width: 140,
                        child: Text(
                          row.recruiterName ?? candidateBlank,
                          style: text.bodyMedium,
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: Text(row.status, style: text.bodyMedium),
                      ),
                      SizedBox(
                        width: 150,
                        child: Text(
                          row.latestDisposition ?? candidateBlank,
                          style: text.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options.entries)
            DropdownMenuItem(
              value: option.key,
              child: Text(option.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      ),
    );
  }
}

const _any = '__any__';

StatusTone _tone(String status) {
  return switch (status) {
    'Waiting' => StatusTone.info,
    'In progress' => StatusTone.success,
    'Callback' => StatusTone.warning,
    'Done' || 'Skipped' => StatusTone.neutral,
    _ => StatusTone.neutral,
  };
}
