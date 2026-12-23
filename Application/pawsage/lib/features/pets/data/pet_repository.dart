import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants/db_tabels.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/pet.dart';

/// Only Supabase calls for pets. The database rules (RLS) make sure
/// an owner can only ever get their own pets.
class PetRepository {
  PetRepository(this._client);

  final SupabaseClient _client;

  Future<List<Pet>> getMyPets() async {
    try {
      final rows = await _client
          .from(DbTables.pets)
          .select()
          .order('created_at', ascending: false);
      return rows.map(Pet.fromMap).toList();
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<Pet> getPet(String petId) async {
    try {
      final row = await _client
          .from(DbTables.pets)
          .select()
          .eq('id', petId)
          .maybeSingle();
      // Another owner's pet also gives null, so nothing is leaked.
      if (row == null) {
        throw const AppException(
          'This pet could not be found.',
          title: 'Not found',
        );
      }
      return Pet.fromMap(row);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<void> addPet({
    required String name,
    required String species,
    String? breed,
  }) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw const AppException(
          'Please sign in again.',
          title: 'Signed out',
        );
      }
      final cleanBreed = breed?.trim() ?? '';
      await _client.from(DbTables.pets).insert({
        'owner_id': user.id,
        'name': name.trim(),
        'species': species,
        'breed': cleanBreed.isEmpty ? null : cleanBreed,
      });
    } catch (e) {
      throw AppException.from(e);
    }
  }
}
