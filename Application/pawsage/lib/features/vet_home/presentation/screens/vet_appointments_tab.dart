import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  return rows.map((r) => {
    ...Map<String, dynamic>.from(r),
  }).toList();
});

/// Refreshes the vet's appointment query when a request assigned to them changes.
final vetAppointmentsRealtimeProvider = Provider.autoDispose<void>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return;

  final db = ref.watch(supabaseProvider);
  final channel = db
      .channel('vet-appointments-${user.id}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'consultation_requests',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'vet_id',
          value: user.id,
        ),
        callback: (_) => ref.invalidate(vetAppointmentsProvider),
      )
      .subscribe();

  ref.onDispose(() {
    db.removeChannel(channel);
  });
});

class VetAppointmentsTab extends ConsumerWidget {
  const VetAppointmentsTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(vetAppointmentsRealtimeProvider);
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
                Text('Request #${(row['id'] as String).substring(0, 8)}', style: Theme.of(context).textTheme.titleMedium),
                Text('Pet reference: ${(row['pet_id'] as String).substring(0, 8)}'),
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
