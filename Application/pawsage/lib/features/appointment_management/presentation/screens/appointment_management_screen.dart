import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/appointment_providers.dart';
import '../../domain/entities/appointment_request.dart';

class AppointmentManagementScreen extends ConsumerStatefulWidget {
  const AppointmentManagementScreen({super.key, required this.isVet, this.initialRequestId});

  final bool isVet;
  final String? initialRequestId;

  @override
  ConsumerState<AppointmentManagementScreen> createState() =>
      _AppointmentManagementScreenState();
}

class _AppointmentManagementScreenState
    extends ConsumerState<AppointmentManagementScreen> {
  bool _busy = false;

  String _format(DateTime value) =>
      value.toLocal().toString().substring(0, 16);

  void _refresh() {
    ref.invalidate(managedAppointmentsProvider(widget.isVet));
    if (widget.isVet) ref.invalidate(myAvailabilityProvider);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to update appointment. Check availability and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String action) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text('$action appointment?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Back'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _addSlot() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      initialDate: now,
    );
    if (day == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;

    final start = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!start.isAfter(DateTime.now()) ||
        start.minute % 30 != 0 ||
        start.second != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a future half-hour slot.')),
      );
      return;
    }

    await _run(
      () => ref
          .read(appointmentRepositoryProvider)
          .setAvailability(start, add: true),
    );
  }

  Future<void> _schedule(AppointmentRequest request) async {
    await _run(() async {
      final slots = await ref
          .read(appointmentRepositoryProvider)
          .getSlots(request.vetId);
      if (!mounted) return;

      final selected = await showDialog<DateTime>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: const Text('Choose available time'),
          children: [
            if (slots.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text('No available slots.'),
              ),
            for (final slot in slots)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, slot),
                child: Text(_format(slot)),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Back'),
            ),
          ],
        ),
      );

      if (selected != null && mounted) {
        await ref.read(appointmentRepositoryProvider).updateRequest(
              request.id,
              'accepted',
              appointmentAt: selected,
            );
      }
    });
  }

  Future<void> _change(AppointmentRequest request, String status) async {
    if (await _confirm(status) && mounted) {
      await _run(
        () => ref
            .read(appointmentRepositoryProvider)
            .updateRequest(request.id, status),
      );
    }
  }

  Widget _requestCard(AppointmentRequest request) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              request.reason,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('Status: ${request.status.toUpperCase()}'),
            if (request.appointmentAt != null)
              Text('Appointment: ${_format(request.appointmentAt!)}'),
            Text('Pet reference: ${request.petId.length > 8 ? request.petId.substring(0, 8) : request.petId}'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (widget.isVet && request.status == 'pending') ...[
                  FilledButton(
                    onPressed: _busy ? null : () => _schedule(request),
                    child: const Text('Accept & set time'),
                  ),
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _change(request, 'declined'),
                    child: const Text('Decline'),
                  ),
                ],
                if (request.status == 'accepted') ...[
                  OutlinedButton(
                    onPressed: _busy ? null : () => _schedule(request),
                    child: const Text('Reschedule'),
                  ),
                  if (widget.isVet)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _change(request, 'completed'),
                      child: const Text('Complete'),
                    ),
                ],
                if (request.status == 'accepted' ||
                    (!widget.isVet && request.status == 'pending'))
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _change(request, 'cancelled'),
                    child: const Text('Cancel'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(managedAppointmentsRealtimeProvider(widget.isVet));
    final requests = ref.watch(managedAppointmentsProvider(widget.isVet));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isVet ? 'Manage appointments' : 'My appointments',
        ),
        actions: [
          IconButton(
            onPressed: _busy ? null : _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (widget.isVet) ...[
            Text('Availability',
                style: Theme.of(context).textTheme.titleLarge),
            FilledButton.icon(
              onPressed: _busy ? null : _addSlot,
              icon: const Icon(Icons.add),
              label: const Text('Add 30-minute slot'),
            ),
            ref.watch(myAvailabilityProvider).when(
                  loading: () => const LinearProgressIndicator(),
                  error: (_, __) => const Text('Could not load availability.'),
                  data: (slots) => Column(
                    children: [
                      if (slots.isEmpty)
                        const Text('No availability added.'),
                      for (final slot in slots)
                        ListTile(
                          title: Text(_format(slot)),
                          trailing: IconButton(
                            tooltip: 'Remove slot',
                            onPressed: _busy
                                ? null
                                : () => _run(
                                      () => ref
                                          .read(appointmentRepositoryProvider)
                                          .setAvailability(slot, add: false),
                                    ),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ),
                    ],
                  ),
                ),
            const Divider(),
          ],
          Text('Appointments',
              style: Theme.of(context).textTheme.titleLarge),
          requests.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => TextButton(
              onPressed: _refresh,
              child: const Text('Could not load appointments. Retry'),
            ),
            data: (rows) => Column(
              children: [
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No appointment requests yet.'),
                  ),
                for (final request in [
                  ...rows.where((r) => r.id == widget.initialRequestId),
                  ...rows.where((r) => r.id != widget.initialRequestId),
                ]) _requestCard(request),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
