import '../../../../core/utils/clinic_location.dart';
import '../../data/pet_store.dart';
import 'appointments_screen.dart';
import '../../../appointment_management/presentation/providers/appointment_providers.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';

typedef Clinic = Map<String, dynamic>;

bool matchesClinic(Clinic row, String query) {
  if (row['verification_status'] != 'approved') return false;
  final text = [
    'display_name',
    'specialization',
    'clinic_name',
    'clinic_city',
    'clinic_address',
  ].map((key) => row[key] ?? '').join(' ').toLowerCase();
  return query.toLowerCase().trim().split(RegExp(r'\s+')).every(text.contains);
}

final _clinics = FutureProvider.autoDispose<List<Clinic>>((ref) async {
  final db = ref.watch(supabaseProvider);
  final profiles = await db
      .from('vet_profiles')
      .select(
        'user_id,verification_status,clinic_name,clinic_city,clinic_address,degree_name,university,experience_years',
      )
      .eq('verification_status', 'approved')
      .order('clinic_name');
  final directory = await db.from('vet_directory').select();
  final byId = {for (final row in directory) row['vet_id']: row};
  return [
    for (final row in profiles) {...row, ...?byId[row['user_id']]},
  ];
});

class VetSearchTab extends ConsumerStatefulWidget {
  const VetSearchTab({super.key, this.pets = const [], this.selected});
  final List<Pet> pets;
  final String? selected;

  @override
  ConsumerState<VetSearchTab> createState() => _VetSearchState();
}

class _VetSearchState extends ConsumerState<VetSearchTab> {
  String query = '';
  String? specialty;
  Point? origin;
  bool locating = false;
  Future<void> nearby(bool active) async {
    if (!active) {
      setState(() => origin = null);
      return;
    }
    setState(() => locating = true);
    try {
      final point = await locateClinicUser();
      if (mounted) setState(() => origin = point);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e is StateError
                  ? e.message
                  : 'Location unavailable. Search by city instead.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                field(row, 'clinic_name', 'Veterinary clinic'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              for (final item in const [
                ('Vet', 'display_name'),
                ('Specialization', 'specialization'),
                ('University', 'university'),
                ('City', 'clinic_city'),
                ('Clinic address', 'clinic_address'),
                ('Qualification', 'degree_name'),
                ('Experience (years)', 'experience_years'),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.$1),
                  subtitle: Text(field(row, item.$2, 'Not provided')),
                ),
              if (widget.pets.isEmpty)
                const Text('Add a pet in My Pets to request a consultation.')
              else
                FilledButton(
                  onPressed: () async {
                    final sent = await showDialog<bool>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => _Request(
                        pets: widget.pets,
                        selected: widget.selected,
                        vet: row['user_id'],
                      ),
                    );
                    if (sent == true && context.mounted) {
                      Navigator.pop(context);
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(content: Text(
                            'Request sent. Waiting for the vet to confirm.',
                          )),
                        );
                        await Navigator.of(this.context).push(MaterialPageRoute<void>(
                          builder: (_) => const AppointmentsScreen(),
                        ));
                      }
                    }
                  },
                  child: const Text('Request consultation'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(_clinics);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(_clinics);
          await ref
              .read(_clinics.future)
              .then<void>((_) {}, onError: (Object _) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Find a vet',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const AppointmentsScreen(),
              )),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('My appointments'),
            ),
            const SizedBox(height: 12),
            SearchBar(
              hintText: 'Vet, city, area or clinic',
              leading: const Icon(Icons.search),
              onChanged: (value) => setState(() => query = value),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                avatar: const Icon(Icons.near_me_outlined),
                label: Text(locating ? 'Locating…' : 'Nearest first'),
                selected: origin != null,
                onSelected: locating ? null : nearby,
              ),
            ),
            data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Column(
                children: [
                  const Text('Could not load clinics.'),
                  TextButton(
                    onPressed: () => ref.invalidate(_clinics),
                    child: const Text('Retry'),
                  ),
                ],
              ),
              data: (rows) {
                final options =
                    rows
                        .map((r) => r['specialization'])
                        .whereType<String>()
                        .toSet()
                        .toList()
                      ..sort();
                final active = options.contains(specialty) ? specialty : null;
                final results = filterClinics(rows, query, active, origin);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (options.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final value in options)
                            ChoiceChip(
                              label: Text(value),
                              selected: active == value,
                              onSelected: (on) =>
                                  setState(() => specialty = on ? value : null),
                            ),
                        ],
                      )
                    else
                      const Text('No specializations listed yet.'),
                    if (origin != null)
                      const Text(
                        'Showing clinics with a shared location only. Distances are approximate.',
                      ),
                    const SizedBox(height: 12),
                    if (results.isEmpty)
                      Text(
                        rows.isEmpty
                            ? 'No approved clinics available yet.'
                            : origin != null
                            ? 'No matching clinic locations. Turn off Nearest first to see all matches.'
                            : 'No matches. Try another area or specialization.',
                      ),
                    for (final row in results)
                      Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.local_hospital_outlined,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          title: Text(
                            field(row, 'clinic_name', 'Veterinary clinic'),
                          ),
                          subtitle: Text(
                            [
                              row['display_name'],
                              row['specialization'],
                              row['clinic_city'],
                              if (row['km'] != null)
                                "${row['km'].toStringAsFixed(1)} km",
                            ].whereType<String>().join(' · '),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => details(row),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

List<Clinic> filterClinics(
  List<Clinic> rows,
  String query,
  String? specialty,
  Point? origin,
) {
  final result = <Clinic>[];
  for (final row in rows) {
    if (!matchesClinic(row, query) ||
        (specialty != null && row['specialization'] != specialty))
      continue;
    if (origin == null) {
      result.add(row);
      continue;
    }
    final lat = row['latitude'], lon = row['longitude'];
    if (lat is num && lon is num) {
      result.add({
        ...row,
        'km': distanceKm(origin, (lat: lat.toDouble(), lon: lon.toDouble())),
      });
    }
  }
  if (origin != null) result.sort((a, b) => a['km'].compareTo(b['km']));
  return result;
}

class _Request extends ConsumerStatefulWidget {
  const _Request({
    required this.pets,
    required this.selected,
    required this.vet,
  });
  final List<Pet> pets;
  final String? selected;
  final String vet;
  @override
  ConsumerState<_Request> createState() => _RequestState();
}

class _RequestState extends ConsumerState<_Request> {
  late String pet = widget.pets.any((p) => p.id == widget.selected)
      ? widget.selected!
      : widget.pets.first.id;
  String reason = '';
  String? error;
  bool saving = false;
  Future<void> send() async {
    if (saving || reason.trim().isEmpty) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(supabaseProvider)
          .from('consultation_requests')
          .insert({
            'vet_id': widget.vet,
            'pet_id': pet,
            'reason': reason.trim(),
          })
          .select('id')
          .single();
      ref.invalidate(managedAppointmentsProvider(false));
      ref.invalidate(ownerAppointmentsProvider);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted)
        setState(() {
          saving = false;
          error = e is PostgrestException && e.code == '23505'
              ? 'A request for this pet is already pending with this vet.'
              : 'Could not send. Check your connection and try again.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      title: const Text('Request consultation'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: pet,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pet'),
            items: [
              for (final p in widget.pets)
                DropdownMenuItem(value: p.id, child: Text(p.name)),
            ],
            onChanged: saving ? null : (id) => setState(() => pet = id!),
          ),
          TextField(
            enabled: !saving,
            maxLength: 500,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Reason for visit'),
            onChanged: (s) => setState(() => reason = s),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving || reason.trim().isEmpty ? null : send,
          child: Text(saving ? 'Sending…' : 'Send request'),
        ),
      ],
    ),
  );
}
