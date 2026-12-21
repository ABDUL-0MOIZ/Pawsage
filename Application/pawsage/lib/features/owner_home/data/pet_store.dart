import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabse_clint.dart';

typedef Json = Map<String, dynamic>;

class Pet {
  final String id, name, species, breed;
  final num age, weight;
  final String? photo;
  Pet(Json row)
    : id = row['id'],
      name = row['name'],
      species = row['species'],
      breed = row['breed'],
      age = row['age'],
      weight = row['weight'],
      photo = row['photo'];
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
  StorageFileApi get photos => client.storage.from('pet-photos');
  @override
  Future<Uint8List> photoBytes(String path) {
    if (!path.startsWith('$owner/')) throw const FormatException();
    return photos.download(path);
  }

  @override
  Future<List<Pet>> load() async {
    final data = await client
        .from('pets')
        .select('id, name, species, breed, age, weight, photo')
        .eq('owner_id', owner)
        .order('created_at');
    return data.map(Pet.new).toList();
  }

  @override
  Future<String> savePet(String? id, Json fields, XFile? photo) async {
    final data = {
      for (final key in ['name', 'species', 'age', 'weight', 'breed'])
        key: fields[key],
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
      data['photo'] = path;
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
