import 'package:supabase_flutter/supabase_flutter.dart';

class AppointmentRepository {
  const AppointmentRepository(this.db);
  final SupabaseClient db;
  Future<List<Map<String, dynamic>>> requests(String userId, {required bool vet}) async =>
      List<Map<String, dynamic>>.from(await db.from('consultation_requests')
          .select('id,owner_id,vet_id,pet_id,reason,status,appointment_at,created_at')
          .eq(vet ? 'vet_id' : 'owner_id', userId)
          .order('created_at', ascending: false));
  Future<List<DateTime>> slots(String vetId, {bool all = false}) async {
    final rows = all
        ? await db.from('vet_availability_slots').select('starts_at').eq('vet_id', vetId).order('starts_at')
        : await db.rpc('appointment_open_slots', params: {'p_vet': vetId});
    return (rows as List).map((r) => DateTime.parse(r['starts_at'] as String).toLocal()).toList();
  }
  Future<void> setSlot(DateTime start, bool add) async {
    await db.rpc('appointment_set_slot', params: {'p_start': start.toUtc().toIso8601String(), 'p_add': add});
  }
  Future<void> change(String id, String status, {DateTime? start}) async {
    await db.rpc('appointment_change', params: {'p_id': id, 'p_status': status, 'p_start': start?.toUtc().toIso8601String()});
  }
}
