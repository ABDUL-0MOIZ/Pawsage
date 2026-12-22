import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/appointment_providers.dart';

class AppointmentManagementScreen extends ConsumerStatefulWidget {
  const AppointmentManagementScreen({super.key, required this.isVet});
  final bool isVet;
  @override
  ConsumerState<AppointmentManagementScreen> createState() => _AppointmentManagementScreenState();
}
class _AppointmentManagementScreenState extends ConsumerState<AppointmentManagementScreen> {
  bool busy = false;
  String format(DateTime d) => d.toLocal().toString().substring(0, 16);
  void refresh() {
    ref.invalidate(managedAppointmentsProvider(widget.isVet));
    if (widget.isVet) ref.invalidate(myAvailabilityProvider);
  }
  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try { await action(); if (mounted) refresh(); }
    catch (_) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to save. Check availability and refresh.'))); }
    finally { if (mounted) setState(() => busy = false); }
  }
  Future<bool> confirm(String action) async => await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
    title: Text('$action appointment?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Back')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm'))])) ?? false;
  Future<void> addSlot() async {
    final now = DateTime.now();
    final day = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: now);
    if (day == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (time == null || !mounted) return;
    final start = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    if (!start.isAfter(DateTime.now()) || start.millisecondsSinceEpoch % 1800000 != 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Choose a future half-hour slot.'))); return;
    }
    await run(() => ref.read(appointmentRepositoryProvider).setSlot(start, true));
  }
  Future<void> schedule(Map<String, dynamic> row) async {
    await run(() async {
      final repo = ref.read(appointmentRepositoryProvider);
      final slots = await repo.slots(row['vet_id'] as String);
      if (!mounted) return;
      final selected = await showDialog<DateTime>(context: context, builder: (ctx) => SimpleDialog(title: const Text('Choose available time'), children: [
        if (slots.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('No available slots.')),
        for (final slot in slots) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, slot), child: Text(format(slot))),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx), child: const Text('Back')),
      ]));
      if (selected != null && mounted) await repo.change(row['id'] as String, 'accepted', start: selected);
    });
  }
  Future<void> change(Map<String, dynamic> row, String status) async {
    if (await confirm(status) && mounted) await run(() => ref.read(appointmentRepositoryProvider).change(row['id'] as String, status));
  }
  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(managedAppointmentsProvider(widget.isVet));
    return Scaffold(appBar: AppBar(title: Text(widget.isVet ? 'Manage appointments' : 'My appointment status'), actions: [IconButton(onPressed: busy ? null : refresh, icon: const Icon(Icons.refresh))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (busy) const LinearProgressIndicator(),
        if (widget.isVet) ...[
          Text('Availability', style: Theme.of(context).textTheme.titleLarge),
          FilledButton.icon(onPressed: busy ? null : addSlot, icon: const Icon(Icons.add), label: const Text('Add 30-minute slot')),
          ref.watch(myAvailabilityProvider).when(loading: () => const LinearProgressIndicator(), error: (_, __) => const Text('Could not load availability.'), data: (slots) => Column(children: [
            if (slots.isEmpty) const Text('No availability added.'),
            for (final slot in slots) ListTile(title: Text(format(slot)), trailing: IconButton(tooltip: 'Remove slot', onPressed: busy ? null : () => run(() => ref.read(appointmentRepositoryProvider).setSlot(slot, false)), icon: const Icon(Icons.delete_outline))),
          ])),
          const Divider(),
        ],
        Text('Appointments', style: Theme.of(context).textTheme.titleLarge),
        requests.when(loading: () => const Center(child: CircularProgressIndicator()), error: (_, __) => TextButton(onPressed: refresh, child: const Text('Could not load. Retry')), data: (rows) => Column(children: [
          if (rows.isEmpty) const Text('No appointment requests yet.'),
          for (final row in rows) Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(row['reason'] as String, style: Theme.of(context).textTheme.titleMedium),
            Text('Status: ${row['status']}'),
            if (row['appointment_at'] != null) Text(format(DateTime.parse(row['appointment_at'] as String))),
            Wrap(spacing: 8, children: [
              if (widget.isVet && row['status'] == 'pending') ...[
                FilledButton(onPressed: busy ? null : () => schedule(row), child: const Text('Accept')),
                OutlinedButton(onPressed: busy ? null : () => change(row, 'declined'), child: const Text('Decline')),
              ],
              if (row['status'] == 'accepted') ...[
                OutlinedButton(onPressed: busy ? null : () => schedule(row), child: const Text('Reschedule')),
                if (widget.isVet) TextButton(onPressed: busy ? null : () => change(row, 'completed'), child: const Text('Complete')),
              ],
              if (row['status'] == 'accepted' || (!widget.isVet && row['status'] == 'pending')) TextButton(onPressed: busy ? null : () => change(row, 'cancelled'), child: const Text('Cancel')),
            ]),
          ]))),
        ])),
      ]));
  }
}
