import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/call_disposition.dart';
import '../../data/models/follow_up_rule.dart';
import '../../data/models/job.dart';
import 'follow_up_preview.dart';

const _anyJob = '__any__';

class FollowUpEditorScreen extends ConsumerStatefulWidget {
  const FollowUpEditorScreen({this.ruleId, super.key});

  final String? ruleId;

  @override
  ConsumerState<FollowUpEditorScreen> createState() =>
      _FollowUpEditorScreenState();
}

class _FollowUpEditorScreenState extends ConsumerState<FollowUpEditorScreen> {
  FollowUpRule? _rule;
  var _missing = false;

  @override
  void initState() {
    super.initState();
    final snapshot = ref.read(mockRepositoryProvider);
    final id = widget.ruleId;
    if (id == null) {
      final stamp = DateTime.now().microsecondsSinceEpoch;
      _rule = FollowUpRule(
        id: 'rule_$stamp',
        name: '',
        trigger: CallDisposition.interested,
        maxAttempts: 3,
        steps: [
          FollowUpStep(
            id: 'step_$stamp',
            action: FollowUpAction.scheduleCall,
            delay: const Duration(hours: 2),
          ),
        ],
      );
      return;
    }
    for (final rule in snapshot.rules) {
      if (rule.id == id) {
        _rule = rule;
        return;
      }
    }
    _missing = true;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final jobs = ref.watch(mockRepositoryProvider).jobs;
    final rule = _rule;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          if (_missing || rule == null)
            const EmptyState(
              icon: Icons.rule_outlined,
              title: 'Rule not found',
              message: 'This follow-up rule is not in the demo workspace.',
            )
          else ...[
            Text(
              'Edit the sequence on this device. Preview shows expected times. Saving does not start a background job.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    initialValue: rule.name,
                    decoration: const InputDecoration(labelText: 'Rule name'),
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (value) => _update(rule.copyWith(name: value)),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<CallDisposition>(
                    initialValue: rule.trigger,
                    decoration: const InputDecoration(
                      labelText: 'Trigger disposition',
                    ),
                    items: [
                      for (final disposition in CallDisposition.values)
                        DropdownMenuItem(
                          value: disposition,
                          child: Text(disposition.label),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      _update(rule.copyWith(trigger: value));
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: rule.jobId ?? _anyJob,
                    decoration: const InputDecoration(labelText: 'Job filter'),
                    items: [
                      const DropdownMenuItem(
                        value: _anyJob,
                        child: Text('Any job'),
                      ),
                      for (final job in jobs)
                        DropdownMenuItem(
                          value: job.id,
                          child: Text(job.headline),
                        ),
                    ],
                    onChanged: (value) {
                      if (value == null || value == _anyJob) {
                        _update(rule.copyWith(clearJob: true));
                      } else {
                        _update(rule.copyWith(jobId: value));
                      }
                    },
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enabled'),
                    subtitle: const Text(
                      'Disabled rules do not schedule activity.',
                    ),
                    value: rule.enabled,
                    onChanged: (value) =>
                        _update(rule.copyWith(enabled: value)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Limits',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: rule.maxAttempts.clamp(1, 5),
                    decoration: const InputDecoration(
                      labelText: 'Maximum retry attempts',
                    ),
                    items: [
                      for (var count = 1; count <= 5; count++)
                        DropdownMenuItem(value: count, child: Text('$count')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      _update(rule.copyWith(maxAttempts: value));
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Calling window',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: rule.window.startHour,
                          decoration: const InputDecoration(labelText: 'From'),
                          items: _hourItems(8, 18),
                          onChanged: (value) {
                            if (value == null) return;
                            _update(
                              rule.copyWith(
                                window: CallingWindow(
                                  startHour: value,
                                  endHour: rule.window.endHour,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: rule.window.endHour,
                          decoration: const InputDecoration(labelText: 'Until'),
                          items: _hourItems(9, 21),
                          onChanged: (value) {
                            if (value == null) return;
                            _update(
                              rule.copyWith(
                                window: CallingWindow(
                                  startHour: rule.window.startHour,
                                  endHour: value,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Steps', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Each wait starts after the previous step. The first wait starts when the disposition is saved.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < rule.steps.length; index++) ...[
              _StepCard(
                key: ValueKey(rule.steps[index].id),
                index: index,
                step: rule.steps[index],
                canMoveUp: index > 0,
                canMoveDown: index < rule.steps.length - 1,
                canRemove: rule.steps.length > 1,
                onChanged: (step) => _replaceStep(rule, index, step),
                onMoveUp: () => _moveStep(rule, index, -1),
                onMoveDown: () => _moveStep(rule, index, 1),
                onRemove: () => _removeStep(rule, index),
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              onPressed: () => _addStep(rule),
              icon: const Icon(Icons.add),
              label: const Text('Add step'),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _preview(rule, jobs),
                  icon: const Icon(Icons.account_tree_outlined),
                  label: const Text('Preview workflow'),
                ),
                FilledButton(
                  onPressed: () => _save(rule),
                  child: const Text('Save rule'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _update(FollowUpRule rule) => setState(() => _rule = rule);

  void _replaceStep(FollowUpRule rule, int index, FollowUpStep step) {
    final steps = [...rule.steps];
    steps[index] = step;
    _update(rule.copyWith(steps: steps));
  }

  void _moveStep(FollowUpRule rule, int index, int delta) {
    final steps = [...rule.steps];
    final next = index + delta;
    if (next < 0 || next >= steps.length) return;
    final current = steps[index];
    steps[index] = steps[next];
    steps[next] = current;
    _update(rule.copyWith(steps: steps));
  }

  void _removeStep(FollowUpRule rule, int index) {
    final steps = [...rule.steps]..removeAt(index);
    _update(rule.copyWith(steps: steps));
  }

  void _addStep(FollowUpRule rule) {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    _update(
      rule.copyWith(
        steps: [
          ...rule.steps,
          FollowUpStep(
            id: 'step_$stamp',
            action: FollowUpAction.createCallback,
            delay: const Duration(hours: 2),
          ),
        ],
      ),
    );
  }

  void _save(FollowUpRule rule) {
    final error = followUpRuleError(rule);
    if (error != null) {
      _message(error);
      return;
    }
    ref.read(mockRepositoryProvider.notifier).saveRule(rule);
    _message('Rule saved. Nothing runs in the background.');
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) router.pop();
  }

  void _preview(FollowUpRule rule, List<Job> jobs) {
    final error = followUpRuleError(rule);
    if (error != null) {
      _message(error);
      return;
    }
    final planned = previewWorkflow(rule, DateTime.now());
    Job? job;
    for (final item in jobs) {
      if (item.id == rule.jobId) job = item;
    }
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Expected sequence'),
          content: SizedBox(
            width: 420,
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  'If this rule matched a disposition saved now. Times outside ${rule.window.label} move to the next opening. Nothing is scheduled by this preview.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (job != null) ...[
                  const SizedBox(height: 8),
                  Text('Job filter · ${job.headline}'),
                ],
                const SizedBox(height: 12),
                for (var index = 0; index < planned.length; index++)
                  _PreviewRow(index: index, step: planned[index]),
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

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    super.key,
    required this.index,
    required this.step,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.canRemove,
    required this.onChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final int index;
  final FollowUpStep step;
  final bool canMoveUp;
  final bool canMoveDown;
  final bool canRemove;
  final ValueChanged<FollowUpStep> onChanged;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Step ${index + 1}', style: text.titleMedium),
          const SizedBox(height: 12),
          DropdownButtonFormField<FollowUpAction>(
            initialValue: step.action,
            decoration: const InputDecoration(labelText: 'Action'),
            items: [
              for (final action in FollowUpAction.values)
                DropdownMenuItem(value: action, child: Text(action.label)),
            ],
            onChanged: (value) {
              if (value == null) return;
              onChanged(step.copyWith(action: value));
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<Duration>(
            initialValue: step.delay,
            decoration: const InputDecoration(labelText: 'Wait'),
            items: [
              for (final choice in followUpDelayChoices)
                DropdownMenuItem(
                  value: choice.delay,
                  child: Text(choice.label),
                ),
              if (!followUpDelayChoices.any(
                (choice) => choice.delay == step.delay,
              ))
                DropdownMenuItem(
                  value: step.delay,
                  child: Text(followUpDelayLabel(step.delay)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              onChanged(step.copyWith(delay: value));
            },
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              IconButton(
                tooltip: 'Move up',
                onPressed: canMoveUp ? onMoveUp : null,
                icon: const Icon(Icons.arrow_upward),
              ),
              IconButton(
                tooltip: 'Move down',
                onPressed: canMoveDown ? onMoveDown : null,
                icon: const Icon(Icons.arrow_downward),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Remove step',
                onPressed: canRemove ? onRemove : null,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.index, required this.step});

  final int index;
  final FollowUpPreviewStep step;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final preview = step.step.action == FollowUpAction.whatsAppJd;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${index + 1}. ${step.step.action.label}',
            style: text.titleSmall,
          ),
          const SizedBox(height: 2),
          Text(
            'After ${followUpDelayLabel(step.step.delay)} · ${formatSchedule(step.at)}',
            style: text.bodySmall,
          ),
          if (step.shifted)
            Text(
              'Moved into the calling window.',
              style: text.bodySmall?.copyWith(color: AppColors.warningText),
            ),
          if (preview)
            Text(
              'Preview only. This message was not sent.',
              style: text.bodySmall?.copyWith(color: AppColors.primaryDark),
            ),
        ],
      ),
    );
  }
}

List<DropdownMenuItem<int>> _hourItems(int from, int to) {
  return [
    for (var hour = from; hour <= to; hour++)
      DropdownMenuItem(value: hour, child: Text(_hourLabel(hour))),
  ];
}

String _hourLabel(int hour) {
  final suffix = hour >= 12 ? 'PM' : 'AM';
  final shown = hour % 12 == 0 ? 12 : hour % 12;
  return '$shown $suffix';
}
