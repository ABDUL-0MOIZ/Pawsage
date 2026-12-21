import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/accents.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/widgets/coming_soon.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/pet_avatar.dart';
import '../../../../core/widgets/quick_action_grid.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/surface_card.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../../vet_home/presentation/providers/owner_providers.dart';
import '../domain/entities/pet.dart';
import '../../vaccination/presentation/providers/vaccination_providers.dart';
import '../presentation/screens/pet_management_screen.dart';


class OwnerDashboardTab extends ConsumerWidget {
  const OwnerDashboardTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(petsProvider);
    final user = ref.watch(currentUserProvider).value;
    final firstName = firstNameOf(user?.fullName ?? '');

    Future<void> openPetManagement({bool add = false}) async {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PetManagementScreen(openAddOnStart: add),
        ),
      );
      ref.invalidate(petsProvider);
    }

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.read(petsProvider.notifier).reload(),
        child: state.when(
          skipLoadingOnReload: true,
          loading: () {
            final dummy = Pet.placeholders();
            return AppSkeleton(
              isLoading: true,
              child: _Content(
                firstName: firstName,
                pets: dummy,
                selected: dummy.first,
                onSelect: (_) {},
            onManage: () => openPetManagement(),
            onAdd: () => openPetManagement(add: true),
              ),
            );
          },
          error: (e, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 120),
              ErrorView(
                message: AppException.from(e).message,
                onRetry: () => ref.invalidate(petsProvider),
              ),
            ],
          ),
          data: (pets) => _Content(
            firstName: firstName,
            pets: pets,
            selected: ref.watch(selectedPetProvider),
            onSelect: (id) => ref.read(selectedPetIdProvider.notifier).select(id),
            onManage: () => openPetManagement(),
            onAdd: () => openPetManagement(add: true),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.firstName,
    required this.pets,
    required this.selected,
    required this.onSelect,
    required this.onManage,
    required this.onAdd,
  });

  final String firstName;
  final List<Pet> pets;
  final Pet? selected;
  final ValueChanged<String> onSelect;
  final VoidCallback onManage;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${greetingFor(DateTime.now())} 👋',
                      style: theme.textTheme.bodyMedium),
                  Text(
                    firstName.isEmpty ? 'Welcome' : firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            RoundIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Notifications',
              onTap: () => showComingSoon(context, 'Notifications'),
            ),
          ],
        ),
        const SizedBox(height: 22),
        SectionHeader(
          title: 'My Pets',
          actionLabel: 'Manage',
          onAction: onManage,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 112,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pets.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              if (i == pets.length) {
                return _AddPetChip(
                  onTap: onAdd,
                );
              }
              final pet = pets[i];
              return _PetChip(
                pet: pet,
                selected: pet.id == selected?.id,
                onTap: () => onSelect(pet.id),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (selected == null)
          SurfaceCard(
            child: Row(
              children: [
                const Icon(Icons.pets, color: AppColors.textHint, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Add your first pet to see care tips and vaccination reminders.',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          )
        else ...[
          _SelectedPetCard(
            pet: selected!,
            onTap: () => showComingSoon(context, 'Pet profile'),
          ),
          const SizedBox(height: 16),
          _VaccinationCard(pet: selected!),
        ],
        const SizedBox(height: 22),
        const SectionHeader(title: 'Quick Actions'),
        const SizedBox(height: 12),
        SurfaceCard(
          padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
          child: QuickActionGrid(
            actions: [
              QuickAction(
                label: 'Symptom Check',
                icon: Icons.healing_outlined,
                accent: Accent.rose,
                onTap: () => showComingSoon(context, 'Symptom check'),
              ),
              QuickAction(
                label: 'Find a Vet',
                icon: Icons.local_hospital_outlined,
                accent: Accent.blue,
                onTap: () => showComingSoon(context, 'Find a vet'),
              ),
              QuickAction(
                label: 'Feeding Guide',
                icon: Icons.restaurant_outlined,
                accent: Accent.amber,
                onTap: () => showComingSoon(context, 'Feeding guide'),
              ),
              QuickAction(
                label: 'Vaccinations',
                icon: Icons.vaccines_outlined,
                accent: Accent.green,
                onTap: selected == null
                    ? () => showComingSoon(context, 'Select a pet first')
                    : () => context.push('${RouteNames.vaccinationSchedule}?petId=${selected!.id}'),
              ),
              QuickAction(
                label: 'Health History',
                icon: Icons.monitor_heart_outlined,
                accent: Accent.violet,
                onTap: selected == null
                    ? () => showComingSoon(context, 'Select a pet first')
                    : () => context.push(RouteNames.petTimeline(selected!.id)),
              ),
              QuickAction(
                label: 'Add Pet',
                icon: Icons.add_circle_outline,
                accent: Accent.gold,
                onTap: onAdd,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PetChip extends StatelessWidget {
  const _PetChip({
    required this.pet,
    required this.selected,
    required this.onTap,
  });

  final Pet pet;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Select ${pet.name}',
      child: ExcludeSemantics(
        child: Material(
          color: selected ? AppColors.primarySoft : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: selected ? AppColors.primary : const Color(0xFFEEE9F2),
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 88,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PetAvatar(
                    name: pet.name,
                    photoUrl: pet.photoUrl,
                    size: 52,
                    accent: pet.species == PetSpecies.dog
                        ? Accent.green
                        : Accent.violet,
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      pet.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddPetChip extends StatelessWidget {
  const _AddPetChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add a pet',
      child: ExcludeSemantics(
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFEEE9F2)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: const SizedBox(
              width: 88,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_circle_outline,
                      size: 32, color: AppColors.primary),
                  SizedBox(height: 8),
                  Text(
                    'Add pet',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedPetCard extends StatelessWidget {
  const _SelectedPetCard({required this.pet, required this.onTap});

  final Pet pet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SurfaceCard(
      onTap: onTap,
      child: Row(
        children: [
          PetAvatar(
            name: pet.name,
            photoUrl: pet.photoUrl,
            size: 76,
            accent:
                pet.species == PetSpecies.dog ? Accent.green : Accent.violet,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text('${pet.breed} • ${pet.species.label}',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _Pill(icon: Icons.cake_outlined, text: pet.ageText),
                    _Pill(
                        icon: Icons.monitor_weight_outlined,
                        text: pet.weightText),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textHint),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// AM-04: pichli/agli vaccination aur status. Tareekh na ho to
/// "Due date not recorded" likha aata hai.
class _VaccinationCard extends ConsumerWidget {
  const _VaccinationCard({required this.pet});
  final Pet pet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordsAsync = ref.watch(vaccinationRecordsProvider);
    return recordsAsync.when(
      loading: () => const SurfaceCard(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const SurfaceCard(
        child: Text('Vaccination details could not be loaded.'),
      ),
      data: (records) {
        final petRecords = records.where((record) => record.petId == pet.id).toList();
        if (petRecords.isEmpty) {
          return SurfaceCard(
            child: Row(
              children: [
                const Icon(Icons.vaccines_outlined, color: AppColors.primary, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No vaccination recorded for ${pet.name} yet.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push(RouteNames.recordVaccination),
                  child: const Text('Record'),
                ),
              ],
            ),
          );
        }

        petRecords.sort((a, b) {
          final aDate = a.nextDueDate ?? DateTime(9999);
          final bDate = b.nextDueDate ?? DateTime(9999);
          final byDueDate = aDate.compareTo(bDate);
          return byDueDate != 0 ? byDueDate : b.doseDate.compareTo(a.doseDate);
        });
        final record = petRecords.first;
        final vaccine = VaccineDue(
          name: record.vaccineName,
          dueDate: record.nextDueDate,
          lastGiven: record.doseDate,
        );
        final state = vaccine.stateAt(DateTime.now());
        final days = vaccine.daysUntilDue(DateTime.now()) ?? 0;
        final (Accent accent, String chip, String detail) = switch (state) {
          VaccineState.overdue => (
              Accent.rose,
              'Overdue',
              'Overdue by ${-days} ${-days == 1 ? 'day' : 'days'}',
            ),
          VaccineState.dueSoon => (
              Accent.amber,
              'Due soon',
              days == 0
                  ? 'Due today'
                  : 'Due in $days ${days == 1 ? 'day' : 'days'}',
            ),
          VaccineState.upcoming => (
              Accent.green,
              'Upcoming',
              'Due on ${formatDate(vaccine.dueDate!)}',
            ),
          VaccineState.notRecorded => (
              Accent.gold,
              'No date',
              'Due date not recorded',
            ),
        };

        return SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.vaccines_outlined, color: accent.foreground, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Next vaccination', style: TextStyle(
                          fontSize: 12.5, color: AppColors.textSecondary,
                        )),
                        Text(vaccine.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800, color: AppColors.textPrimary,
                        )),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: accent.background,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(chip, style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700, color: accent.foreground,
                    )),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(detail, style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary,
              )),
              if (vaccine.lastGiven != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Last given ${formatDate(vaccine.lastGiven!)}',
                    style: Theme.of(context).textTheme.bodyMedium),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => context.push('${RouteNames.vaccinationSchedule}?petId=${pet.id}'),
                      child: const Text('View schedule'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => context.push(RouteNames.recordVaccination),
                      child: const Text('Record dose'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
