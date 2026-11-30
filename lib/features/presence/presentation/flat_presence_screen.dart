import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/presence_models.dart';
import 'presence_providers.dart';

class FlatPresenceScreen extends ConsumerStatefulWidget {
  const FlatPresenceScreen({required this.flatId, super.key});

  final String flatId;

  @override
  ConsumerState<FlatPresenceScreen> createState() => _FlatPresenceScreenState();
}

class _FlatPresenceScreenState extends ConsumerState<FlatPresenceScreen> {
  PresenceStatus _selectedStatus = PresenceStatus.away;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _submit(String flatMemberId) async {
    final rangeRes = PresenceRange.create(
      status: _selectedStatus,
      startDate: _startDate,
      endDate: _endDate,
      reason: _reasonController.text,
    );
    if (rangeRes.isFailure) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(rangeRes.failureOrNull!.userMessage)),
      );
      return;
    }

    final ok = await ref.read(presenceControllerProvider.notifier).setPresence(
          flatId: widget.flatId,
          flatMemberId: flatMemberId,
          range: rangeRes.valueOrNull!,
        );
    if (ok && mounted) {
      _reasonController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Presence updated')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final presenceAsync = ref.watch(flatPresenceProvider(widget.flatId));
    final membersAsync = ref.watch(flatMembersProvider(widget.flatId));
    final actionState = ref.watch(presenceControllerProvider);
    final currentUserId = ref.watch(authStateStreamProvider).value?.id;

    final myMember = membersAsync.value
        ?.where((m) => m.userId == currentUserId && m.status.isActive)
        .firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Member Presence')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (myMember != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Update My Presence',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<PresenceStatus>(
                      segments: const [
                        ButtonSegment(
                          value: PresenceStatus.active,
                          label: Text('ACTIVE'),
                        ),
                        ButtonSegment(
                          value: PresenceStatus.away,
                          label: Text('AWAY'),
                        ),
                      ],
                      selected: {_selectedStatus},
                      onSelectionChanged: (set) {
                        setState(() => _selectedStatus = set.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pickDate(isStart: true),
                            child: Text(
                              'From: ${_startDate.toLocal().toString().split(' ').first}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _pickDate(isStart: false),
                            child: Text(
                              _endDate == null
                                  ? 'Until: Open'
                                  : 'Until: ${_endDate!.toLocal().toString().split(' ').first}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _reasonController,
                      decoration: const InputDecoration(
                        labelText: 'Reason (optional)',
                      ),
                    ),
                    if (actionState.failure != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        actionState.failure!.userMessage,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: actionState.isLoading
                          ? null
                          : () => _submit(myMember.id),
                      child: const Text('Save Presence'),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            'Presence History',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          presenceAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Text(
              err is AppFailure ? err.userMessage : 'Unable to load presence.',
            ),
            data: (records) {
              if (records.isEmpty) {
                return const Text('No presence records yet.');
              }
              return Column(
                children: records.map((rec) {
                  final start = rec.startDate.toIso8601String().split('T').first;
                  final end = rec.endDate?.toIso8601String().split('T').first ?? 'Ongoing';
                  return Card(
                    child: ListTile(
                      title: Text('${rec.status.dbValue}: $start → $end'),
                      subtitle: rec.reason == null ? null : Text(rec.reason!),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
