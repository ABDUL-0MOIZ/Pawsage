import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../vet_home/presentation/providers/owner_providers.dart';
import '../../../owner_home/domain/entities/pet.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import 'appointments_screen.dart';

final vetDirectoryProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final rows = await ref.watch(supabaseProvider)
      .from('vet_directory')
      .select('vet_id, display_name, clinic_name, specialization')
      .order('clinic_name');
  return rows.map((row) => Map<String, dynamic>.from(row)).toList();
});

class VetSearchTab extends ConsumerStatefulWidget {
  const VetSearchTab({super.key});
  @override
  ConsumerState<VetSearchTab> createState() => _VetSearchTabState();
}

class _VetSearchTabState extends ConsumerState<VetSearchTab> {
  String query = '';
  String? specialty;

  @override
  Widget build(BuildContext context) {
    final directory = ref.watch(vetDirectoryProvider);
    final petsState = ref.watch(petsProvider);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(vetDirectoryProvider);
          await ref.read(vetDirectoryProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          children: [
            Text('Find a vet', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AppointmentsScreen()),
              ),
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('My appointments'),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search vet, clinic or specialization',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => query = value.trim().toLowerCase()),
            ),
            const SizedBox(height: 12),
            directory.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Column(children: [
                const Text('Could not load approved vets.'),
                TextButton(onPressed: () => ref.invalidate(vetDirectoryProvider), child: const Text('Retry')),
              ]),
              data: (rows) {
                final specialties = rows.map((r) => r['specialization'] as String?)
                    .whereType<String>().where((s) => s.trim().isNotEmpty).toSet().toList()..sort();
                final visible = rows.where((r) {
                  final text = [r['display_name'], r['clinic_name'], r['specialization']]
                      .whereType<String>().join(' ').toLowerCase();
                  return text.contains(query) && (specialty == null || r['specialization'] == specialty);
                }).toList();
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (specialties.isNotEmpty)
                    Wrap(spacing: 8, children: [
                      ChoiceChip(label: const Text('All'), selected: specialty == null,
                        onSelected: (_) => setState(() => specialty = null)),
                      for (final value in specialties)
                        ChoiceChip(label: Text(value), selected: specialty == value,
                          onSelected: (_) => setState(() => specialty = specialty == value ? null : value)),
                    ]),
                  const SizedBox(height: 8),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(rows.isEmpty ? 'No approved vets are listed yet.' : 'No matching vets found.'),
                    ),
                  for (final vet in visible)
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.medical_services_outlined)),
                        title: Text((vet['display_name'] as String?) ?? 'Veterinarian'),
                        subtitle: Text([
                          vet['clinic_name'], vet['specialization'],
                        ].whereType<String>().where((s) => s.isNotEmpty).join(' · ')),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _showVet(context, vet, petsState),
                      ),
                    ),
                ]);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showVet(BuildContext context, Map<String, dynamic> vet, AsyncValue<List<Pet>> petsState) async {
    final pets = petsState.value ?? [];
    if (pets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add a pet before requesting a consultation.')));
      return;
    }
    final reason = TextEditingController();
    String selectedPet = pets.first.id;
    bool sending = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: Text((vet['display_name'] as String?) ?? 'Veterinarian'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text((vet['clinic_name'] as String?) ?? 'Clinic details not provided'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedPet,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Select pet'),
            items: [for (final pet in pets) DropdownMenuItem(value: pet.id, child: Text(pet.name))],
            onChanged: sending ? null : (value) => setDialogState(() => selectedPet = value!),
          ),
          TextField(controller: reason, maxLines: 3, maxLength: 500,
            decoration: const InputDecoration(labelText: 'Reason for consultation')),
        ]),
        actions: [
          TextButton(onPressed: sending ? null : () => Navigator.pop(dialogContext), child: const Text('Close')),
          FilledButton(
            onPressed: sending ? null : () async {
              if (reason.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a reason.')));
                return;
              }
              setDialogState(() => sending = true);
              try {
                await ref.read(supabaseProvider).from('consultation_requests').insert({
                  'vet_id': vet['vet_id'], 'pet_id': selectedPet, 'reason': reason.text.trim(),
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(
                  const SnackBar(content: Text('Consultation request sent.')),
                );
              } catch (_) {
                setDialogState(() => sending = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Request could not be sent. You may already have a pending request.')),
                );
              }
            },
            child: Text(sending ? 'Sending…' : 'Send request'),
          ),
        ],
      )),
    );
    reason.dispose();
  }
}
