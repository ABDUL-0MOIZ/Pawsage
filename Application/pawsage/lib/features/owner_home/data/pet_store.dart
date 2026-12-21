import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabse_clint.dart';
import '../../../core/constants/db_tabels.dart';

typedef Json = Map<String, dynamic>;

class Pet {
  final String id, name, species, breed;
  final num age, weight;
  final String? photo;

  Pet(Json row)
      : id = row['id'] as String,
        name = row['name'] as String,
        species = (row['species'] as String).toLowerCase() == 'dog' ? 'Dog' : 'Cat',
        breed = (row['breed'] ?? '') as String,
        age = _ageFromDate(row['date_of_birth'] as String?),
        weight = (row['weight_kg'] as num?) ?? 0,
        photo = row['image_url'] as String?;

  static num _ageFromDate(String? value) {
    if (value == null || value.isEmpty) return 0;
    final dob = DateTime.tryParse(value);
    if (dob == null) return 0;
    final today = DateTime.now();
    var years = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      years--;
    }
    return years < 0 ? 0 : years;
  }
}

abstract interface class PetStore {
  Future<List<Pet>> load();
  Future<String> savePet(String? id, Json fields, XFile? photo);
  Future<Uint8List> photoBytes(String path);
}

final petStoreProvider = Provider.autoDispose.family<PetStore, String>(
  (ref, owner) => SupabasePetStore(ref.watch(supabaseProvider), owner),
);

class SupabasePetStore implements PetStore {
  SupabasePetStore(this.client, this.owner);

  final SupabaseClient client;
  final String owner;

  StorageFileApi get photos => client.storage.from(StorageBuckets.petPhotos);

  @override
  Future<Uint8List> photoBytes(String path) {
    if (!path.startsWith('$owner/')) throw const FormatException();
    return photos.download(path);
  }

  @override
  Future<List<Pet>> load() async {
    final data = await client
        .from('pets')
        .select('id, owner_id, name, species, breed, date_of_birth, weight_kg, image_url')
        .eq('owner_id', owner)
        .order('created_at');
    return data.map((row) => Pet(row)).toList();
  }

  @override
  Future<String> savePet(String? id, Json fields, XFile? photo) async {
    final age = (fields['age'] as num).toDouble();
    final dob = DateTime.now().subtract(
      Duration(days: (age * 365.2425).round()),
    );
    final data = <String, dynamic>{
      'name': fields['name'],
      'species': (fields['species'] as String).toLowerCase(),
      'breed': fields['breed'],
      'date_of_birth': dob.toIso8601String().split('T').first,
      'weight_kg': fields['weight'],
    };

    if (photo != null) {
      final ext = photo.name.split('.').last.toLowerCase();
      final type = switch (ext) {
        'png' => 'png',
        'webp' => 'webp',
        _ => 'jpeg',
      };
      final path = '$owner/${DateTime.now().microsecondsSinceEpoch}.$type';
      await photos.uploadBinary(
        path,
        await photo.readAsBytes(),
        fileOptions: FileOptions(contentType: 'image/$type'),
      );
      data['image_url'] = path;
    }

    final table = client.from('pets');
    final result = id == null
        ? await table.insert({...data, 'owner_id': owner}).select('id').single()
        : await table
            .update(data)
            .eq('id', id)
            .eq('owner_id', owner)
            .select('id')
            .single();
    return result['id'] as String;
  }
}
