import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../../core/services/appointment_notification_service.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../appointment_management/presentation/providers/appointment_providers.dart';
import '../../../appointment_management/presentation/screens/appointment_management_screen.dart';

final ownerAppointmentsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final user = await ref.watch(currentUserProvider.future);
  if (user == null) throw StateError('Please sign in again.');
  final db = ref.watch(supabaseProvider);
  final requests = await ref.watch(managedAppointmentsProvider(false).future);
  if (requests.isEmpty) return [];
  final petIds = requests.map((r) => r.petId).toSet().toList();
  final vetIds = requests.map((r) => r.vetId).toSet().toList();
  final pets = await db.from('pets').select('id, name').inFilter('id', petIds);
  final vets = await db.from('vet_directory').select('vet_id, display_name, clinic_name').inFilter('vet_id', vetIds);
  final petNames = {for (final p in pets) p['id'] as String: p['name'] as String};
  final vetNames = {for (final v in vets) v['vet_id'] as String: (v['display_name'] ?? v['clinic_name'] ?? 'Veterinarian') as String};
  return requests.map((r) => {
    'id': r.id,
    'pet_id': r.petId,
    'vet_id': r.vetId,
    'reason': r.reason,
    'status': r.status,
    'appointment_at': r.appointmentAt?.toIso8601String(),
    'created_at': r.createdAt.toIso8601String(),
    'pet_name': petNames[r.petId] ?? 'Pet',
    'vet_name': vetNames[r.vetId] ?? 'Veterinarian',
  }).toList();
});

/// Refreshes the owner's appointment query whenever one of their requests changes.
final ownerAppointmentsRealtimeProvider = Provider.autoDispose<void>((ref) {
  final user = ref.watch(currentUserProvider).value;
  if (user == null) return;

  final db = ref.watch(supabaseProvider);
  final lastKnownStatuses = <String, String>{};
  ref.listen(ownerAppointmentsProvider, (_, next) {
    next.whenData((rows) {
      lastKnownStatuses
        ..clear()
        ..addEntries(rows.map((row) => MapEntry(
          row['id'] as String,
          row['status'] as String,
        )));
    });
  });
  unawaited(AppointmentNotificationService.instance.requestPermission());

  final channel = db
      .channel('owner-appointments-${user.id}')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'consultation_requests',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'owner_id',
          value: user.id,
        ),
        callback: (payload) {
          final record = payload.newRecord;
          final requestId = record['id'] as String?;
          final newStatus = record['status'] as String?;
          if (requestId != null && newStatus != null) {
            final previousStatus = lastKnownStatuses[requestId];
            if (previousStatus != null && previousStatus != newStatus) {
              unawaited(
                AppointmentNotificationService.instance.showStatusUpdate(
                  requestId: requestId,
                  status: newStatus,
                ),
              );
            }
            lastKnownStatuses[requestId] = newStatus;
          }
          ref.invalidate(managedAppointmentsProvider(false));
          ref.invalidate(ownerAppointmentsProvider);
        },
      )
      .subscribe();

  ref.onDispose(() {
    db.removeChannel(channel);
  });
});

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ownerAppointmentsRealtimeProvider);
    final state = ref.watch(ownerAppointmentsProvider);
    void refresh() {
      ref.invalidate(managedAppointmentsProvider(false));
      ref.invalidate(ownerAppointmentsProvider);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('My appointments'),
        actions: [
          TextButton(
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const AppointmentManagementScreen(isVet: false),
              ));
              if (context.mounted) refresh();
            },
            child: const Text('Manage'),
          ),
        ],
      ),
      body: state.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Could not load appointments.'),
          TextButton(onPressed: refresh, child: const Text('Retry')),
        ])),
        data: (rows) {
          if (rows.isEmpty) return const Center(child: Text('No appointment requests yet.'));
          final now = DateTime.now();
          final upcoming = rows.where((r) => r['status'] == 'accepted' &&
              r['appointment_at'] != null && DateTime.parse(r['appointment_at']).isAfter(now)).toList();
          final history = rows.where((r) {
            final status = r['status'] as String;
            final date = r['appointment_at'] == null ? null : DateTime.parse(r['appointment_at']);
            return ['completed', 'declined', 'cancelled'].contains(status) ||
                (date != null && date.isBefore(now));
          }).toList();
          return RefreshIndicator(
            onRefresh: () async {
              refresh();
              await ref.read(ownerAppointmentsProvider.future);
            },
            child: ListView(padding: const EdgeInsets.all(16), children: [
              _AppointmentGroup(title: 'Upcoming', rows: upcoming, onChanged: refresh),
              const SizedBox(height: 16),
              _AppointmentGroup(title: 'All requests', rows: rows, onChanged: refresh),
              const SizedBox(height: 16),
              _AppointmentGroup(title: 'History', rows: history, onChanged: refresh),
            ]),
          );
        },
      ),
    );
  }
}

class _AppointmentGroup extends ConsumerWidget {
  const _AppointmentGroup({required this.title, required this.rows, required this.onChanged});
  final String title;
  final List<Map<String, dynamic>> rows;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (rows.isEmpty) const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('Nothing to show here yet.'),
      ),
      for (final row in rows)
        Card(child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(row['vet_name'] as String, style: Theme.of(context).textTheme.titleMedium),
            Text('Pet: ${row['pet_name']}'),
            Text('Reason: ${row['reason']}'),
            Text('Status: ${(row['status'] as String).toUpperCase()}'),
            if (row['appointment_at'] != null)
              Text('Appointment: ${DateTime.parse(row['appointment_at']).toLocal().toString().substring(0, 16)}'),
            if (row['status'] == 'pending' || row['status'] == 'accepted')
              Align(alignment: Alignment.centerRight, child: TextButton(
                onPressed: () async {
                  try {
                    await ref.read(supabaseProvider).from('consultation_requests')
                        .update({'status': 'cancelled'})
                        .eq('id', row['id']).select('id').single();
                    onChanged();
                  } catch (_) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not cancel this request.')),
                    );
                  }
                },
                child: const Text('Cancel request'),
              )),
          ]),
        )),
    ],
  );
}
