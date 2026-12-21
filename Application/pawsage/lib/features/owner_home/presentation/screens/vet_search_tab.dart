import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';

typedef Clinic = Map<String, dynamic>;

bool matchesClinic(Clinic row, String query) {
  if (row['verification_status'] != 'approved') return false;
  final text = ['clinic_name', 'clinic_city', 'clinic_address']
      .map((key) => row[key] ?? '').join(' ').toLowerCase();
  return query.toLowerCase().trim().split(RegExp(r'\s+')).every(text.contains);
}

final _clinics = FutureProvider.autoDispose<List<Clinic>>((ref) async {
  final db = ref.watch(supabaseProvider);
  return await db.from('vet_profiles')
      .select('user_id,verification_status,clinic_name,clinic_city,clinic_address,degree_name,experience_years')
      .eq('verification_status', 'approved')
      .order('clinic_name');
});

class VetSearchTab extends ConsumerStatefulWidget {
  const VetSearchTab({super.key});

  @override
  ConsumerState<VetSearchTab> createState() => _VetSearchState();
}

class _VetSearchState extends ConsumerState<VetSearchTab> {
  String query = '';

  String field(Clinic row, String key, String fallback) {
    final value = row[key]?.toString().trim() ?? '';
    return value.isEmpty ? fallback : value;
  }

  void details(Clinic row) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(field(row, 'clinic_name', 'Veterinary clinic'),
                style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            for (final item in const [
              ('City', 'clinic_city'),
              ('Clinic address', 'clinic_address'),
              ('Qualification', 'degree_name'),
              ('Experience (years)', 'experience_years'),
            ])
              ListTile(contentPadding: EdgeInsets.zero,
                title: Text(item.$1),
                subtitle: Text(field(row, item.$2, 'Not provided'))),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(_clinics);
    return SafeArea(child: RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(_clinics);
        await ref.read(_clinics.future).then<void>((_) {}, onError: (Object _) {});
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(20),
        children: [
          Text('Find a vet', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          SearchBar(
            hintText: 'City, area or clinic',
            leading: const Icon(Icons.search),
            onChanged: (value) => setState(() => query = value),
          ),
          const SizedBox(height: 20),
          data.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Column(children: [
              const Text('Could not load clinics.'),
              TextButton(onPressed: () => ref.invalidate(_clinics), child: const Text('Retry')),
            ]),
            data: (rows) {
              final results = rows.where((row) => matchesClinic(row, query)).toList();
              if (results.isEmpty) {
                return Text(rows.isEmpty ? 'No approved clinics available yet.'
                    : 'No matches. Try another city or area.');
              }
              return Column(children: [
                for (final row in results)
                  Card(child: ListTile(
                    leading: Icon(Icons.local_hospital_outlined,
                        color: Theme.of(context).colorScheme.primary),
                    title: Text(field(row, 'clinic_name', 'Veterinary clinic')),
                    subtitle: Text(field(row, 'clinic_city', 'City unavailable')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => details(row),
                  )),
              ]);
            },
          ),
        ],
      ),
    ));
  }
}
