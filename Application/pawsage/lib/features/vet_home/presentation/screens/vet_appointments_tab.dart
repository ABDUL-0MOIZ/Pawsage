import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

final vetAppointmentsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Please sign in again.');
  final db = ref.watch(supabaseProvider);
  final rows = await db.from('consultation_requests')
      .select('id, owner_id, pet_id, reason, status, appointment_at, created_at')
      .eq('vet_id', user.id)
      .order('created_at', ascending: false);
  if (rows.isEmpty) return [];
  final petIds = rows.map((r) => r['pet_id'] as String).toSet().toList();
  final ownerIds = rows.map((r) => r['owner_id'] as String).toSet().toList();
  final pets = await db.from('pets').select('id, name, species').inFilter('id', petIds);
  final owners = await db.from('profiles').select('id, full_name').inFilter('id', ownerIds);
  final petNames = {for (final p in pets) p['id'] as String: '${p['name']} · ${p['species']}'};
  final ownerNames = {for (final o in owners) o['id'] as String: (o['full_name'] ?? 'Pet owner') as String};
  return rows.map((r) => {
    ...Map<String, dynamic>.from(r),
    'pet_label': petNames[r['pet_id']] ?? 'Pet',
    'owner_name': ownerNames[r['owner_id']] ?? 'Pet owner',
  }).toList();
});

class VetAppointmentsTab extends ConsumerWidget {
  const VetAppointmentsTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(vetAppointmentsProvider);
    return SafeArea(child: state.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => Center(child: TextButton(
        onPressed: () => ref.invalidate(vetAppointmentsProvider),
        child: const Text('Could not load appointments. Retry'),
      )),
      data: (rows) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(vetAppointmentsProvider);
          await ref.read(vetAppointmentsProvider.future);
        },
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Appointment requests', style: Theme.of(context).textTheme.headlineSmall),
          if (rows.isEmpty) const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('No appointment requests yet.'),
          ),
          for (final row in rows)
            Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row['pet_label'] as String, style: Theme.of(context).textTheme.titleMedium),
                Text('Owner: ${row['owner_name']}'),
                Text('Reason: ${row['reason']}'),
                Text('Status: ${(row['status'] as String).toUpperCase()}'),
                if (row['appointment_at'] != null)
                  Text('Time: ${DateTime.parse(row['appointment_at']).toLocal().toString().substring(0, 16)}'),
                if (row['status'] == 'pending')
                  Wrap(children: [
                    TextButton(onPressed: () => _respond(context, ref, row, false), child: const Text('Decline')),
                    FilledButton(onPressed: () => _respond(context, ref, row, true), child: const Text('Accept & set time')),
                  ]),
                if (row['status'] == 'accepted')
                  Align(alignment: Alignment.centerRight, child: TextButton(
                    onPressed: () => _complete(context, ref, row['id'] as String),
                    child: const Text('Mark completed'),
                  )),
              ]),
            )),
        ]),
      ),
    ));
  }

  Future<void> _respond(BuildContext context, WidgetRef ref, Map<String, dynamic> row, bool accept) async {
    DateTime? appointment;
    if (accept) {
      final day = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)), initialDate: DateTime.now());
      if (day == null || !context.mounted) return;
      final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
      if (time == null || !context.mounted) return;
      appointment = DateTime(day.year, day.month, day.day, time.hour, time.minute);
    }
    try {
      await ref.read(supabaseProvider).from('consultation_requests').update({
        'status': accept ? 'accepted' : 'declined',
        if (appointment != null) 'appointment_at': appointment.toUtc().toIso8601String(),
      }).eq('id', row['id']).select('id').single();
      ref.invalidate(vetAppointmentsProvider);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update this request.')),
      );
    }
  }

  Future<void> _complete(BuildContext context, WidgetRef ref, String id) async {
    try {
      await ref.read(supabaseProvider).from('consultation_requests')
          .update({'status': 'completed'}).eq('id', id).select('id').single();
      ref.invalidate(vetAppointmentsProvider);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not mark appointment completed.')),
      );
    }
  }
}
