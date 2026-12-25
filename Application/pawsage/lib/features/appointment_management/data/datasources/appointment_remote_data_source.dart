import 'package:supabase_flutter/supabase_flutter.dart';

class AppointmentRemoteDataSource {
  const AppointmentRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<Map<String, dynamic>>> getRequests({
    required String userId,
    required bool isVet,
  }) async {
    final rows = await _client
        .from('consultation_requests')
        .select(
          'id, owner_id, vet_id, pet_id, reason, status, appointment_at, created_at',
        )
        .eq(isVet ? 'vet_id' : 'owner_id', userId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<DateTime>> getSlots(
    String vetId, {
    bool includeBooked = false,
  }) async {
    final rows = includeBooked
        ? await _client
            .from('vet_availability_slots')
            .select('starts_at')
            .eq('vet_id', vetId)
            .order('starts_at')
        : await _client.rpc(
            'appointment_open_slots',
            params: {'p_vet': vetId},
          );

    return (rows as List)
        .map(
          (row) => DateTime.parse(row['starts_at'] as String).toLocal(),
        )
        .toList();
  }

  Future<void> setAvailability(DateTime startsAt, {required bool add}) async {
    await _client.rpc(
      'appointment_set_slot',
      params: {
        'p_start': startsAt.toUtc().toIso8601String(),
        'p_add': add,
      },
    );
  }

  Future<void> updateRequest(
    String requestId,
    String status, {
    DateTime? appointmentAt,
  }) async {
    await _client.rpc(
      'appointment_change',
      params: {
        'p_id': requestId,
        'p_status': status,
        'p_start': appointmentAt?.toUtc().toIso8601String(),
      },
    );
  }
}
