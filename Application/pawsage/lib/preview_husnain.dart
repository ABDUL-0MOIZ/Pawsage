// A local preview only. This entry point never opens a Supabase session.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'core/theme/app_theme.dart';
import 'features/owner_home/data/pet_store.dart';
import 'features/owner_home/presentation/screens/pet_management_screen.dart';

class PreviewStore implements PetStore {
  final rows = <String, Json>{};
  final photos = <String, Uint8List>{};
  @override
  Future<List<Pet>> load() async => rows.values.map(Pet.new).toList();
  @override
  Future<String> savePet(String? id, Json fields, XFile? photo) async {
    final key = id ?? 'demo-${rows.length + 1}';
    final row = <String, dynamic>{...?rows[key], ...fields, 'id': key};
    if (photo != null) {
      final path = '$key/${photos.length}';
      photos[path] = await photo.readAsBytes();
      row['photo'] = path;
    }
    rows[key] = row;
    return key;
  }

  @override
  Future<Uint8List> photoBytes(String path) async => photos[path]!;
}

void main() => runApp(
  MaterialApp(
    theme: AppTheme.light,
    debugShowCheckedModeBanner: false,
    home: const Preview(),
  ),
);

class Preview extends StatefulWidget {
  const Preview({super.key});
  @override
  State<Preview> createState() => _PreviewState();
}

class _PreviewState extends State<Preview> {
  PreviewStore? store;
  void start(bool samples) {
    final db = PreviewStore();
    if (samples) {
      db.rows['cat'] = {
        'id': 'cat',
        'name': 'Milo',
        'species': 'Cat',
        'breed': 'Domestic shorthair',
        'age': 3,
        'weight': 4.8,
      };
      db.rows['dog'] = {
        'id': 'dog',
        'name': 'Bruno',
        'species': 'Dog',
        'breed': 'Golden retriever',
        'age': 5,
        'weight': 28,
      };
    }
    setState(() => store = db);
  }

  @override
  Widget build(BuildContext context) {
    final db = store;
    if (db != null) {
      return OwnerWorkspace(
        store: db,
        signOut: () async {
          setState(() => store = null);
        },
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 18,
              children: [
                const Icon(Icons.pets, size: 56),
                Text(
                  'Pawsage · Pet preview',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text(
                  'Local demo. Signing out or restarting clears the sample data.',
                ),
                FilledButton(
                  onPressed: () => start(true),
                  child: const Text('Start with Milo and Bruno'),
                ),
                OutlinedButton(
                  onPressed: () => start(false),
                  child: const Text('Start with no pets'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
