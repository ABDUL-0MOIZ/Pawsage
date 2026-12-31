import '../../../appointment_management/presentation/screens/appointment_management_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/supabse_clint.dart';
import '../../../../core/utils/clinic_location.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

final _inbox = FutureProvider.autoDispose.family((ref, String id) async {
  final db = ref.watch(supabaseProvider);
  final listing = await db
      .from('vet_directory')
      .select()
      .eq('vet_id', id)
      .maybeSingle();
  final requests = await db
      .from('consultation_requests')
      .select('reason,status,created_at')
      .eq('vet_id', id)
      .order('created_at');
  return (listing: listing, requests: requests);
});

class ConsultationsTab extends ConsumerWidget {
  const ConsultationsTab({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;
    if (user == null) return const SizedBox.shrink();
    final provider = _inbox(user.id);
    final data = ref.watch(provider);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          try {
            ref.invalidate(provider);
            await ref.read(provider.future);
          } catch (_) {
            /* The error is rendered below. */
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Consultation requests',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: const Text('Manage appointments'),
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AppointmentManagementScreen(isVet: true),
                  ),
                );
                if (context.mounted) ref.invalidate(provider);
              },
            ),
            data.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => TextButton(
                onPressed: () => ref.invalidate(provider),
                child: const Text('Unable to load requests. Retry'),
              ),
              data: (inbox) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.edit_location_alt_outlined),
                    label: const Text('Edit clinic listing'),
                    onPressed: () async {
                      final saved = await showDialog<bool>(
                        context: context,
                        builder: (_) => _Listing(
                          id: user.id,
                          name: user.fullName,
                          row: inbox.listing,
                        ),
                        barrierDismissible: false,
                      );
                      if (context.mounted && saved == true)
                        ref.invalidate(provider);
                    },
                  ),
                  if (inbox.requests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('No requests yet. Swipe down to refresh.'),
                    ),
                  for (final item in inbox.requests)
                    Card(
                      child: ListTile(
                        title: Text(item['reason']),
                        subtitle: Text(
                          "${item['status']} · ${DateTime.parse(item['created_at']).toLocal().toString().substring(0, 16)}",
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Listing extends ConsumerStatefulWidget {
  const _Listing({required this.id, required this.name, required this.row});
  final String id, name;
  final Map<String, dynamic>? row;
  @override
  ConsumerState<_Listing> createState() => _ListingState();
}

class _ListingState extends ConsumerState<_Listing> {
  late String specialty = widget.row?['specialization'] ?? '';
  late Point? point = widget.row?['latitude'] == null
      ? null
      : (
          lat: (widget.row!['latitude'] as num).toDouble(),
          lon: (widget.row!['longitude'] as num).toDouble(),
        );
  bool busy = false;
  String? error;
  Future<void> run(bool save) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (save) {
        await ref.read(supabaseProvider).from('vet_directory').upsert({
          'vet_id': widget.id,
          'display_name': widget.name.trim(),
          'specialization': specialty.trim().isEmpty ? null : specialty.trim(),
          'latitude': point?.lat,
          'longitude': point?.lon,
        });
        if (mounted) Navigator.pop(context, true);
      } else {
        final pos = await locateClinicUser();
        if (mounted) setState(() => point = pos);
      }
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is StateError
              ? e.message
              : save
              ? 'Could not save clinic listing.'
              : 'Could not find your location. Try again.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Clinic listing'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.name),
          TextFormField(
            initialValue: specialty,
            enabled: !busy,
            maxLength: 80,
            onChanged: (v) => specialty = v,
            decoration: const InputDecoration(labelText: 'Specialization'),
          ),
          const Text(
            'Only use your location while at the clinic. Saving shares the coordinates below with signed-in users.',
          ),
          if (point != null)
            Text(
              '${point!.lat.toStringAsFixed(6)}, ${point!.lon.toStringAsFixed(6)}',
            )
          else
            const Text('Location hidden'),
          TextButton(
            onPressed: busy ? null : () => run(false),
            child: const Text('Use current location'),
          ),
          if (point != null)
            TextButton(
              onPressed: busy ? null : () => setState(() => point = null),
              child: const Text('Remove location'),
            ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: busy ? null : () => run(true),
          child: const Text('Save listing'),
        ),
      ],
    ),
  );
}
