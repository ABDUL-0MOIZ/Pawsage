part of 'owner_home_screen.dart';

class _Content extends StatelessWidget {
  const _Content({
    required this.workspace,
    required this.firstName,
    required this.pets,
    required this.selected,
    required this.onSelect,
  });

  final _WorkspaceState workspace;
  final String firstName;
  final List<Pet> pets;
  final Pet? selected;
  final ValueChanged<String> onSelect;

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
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: SectionHeader(
            title: 'My Pets',
            actionLabel: 'Manage',
            onAction: () => workspace.switchTab(1),
          ),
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
                  onTap: () => workspace.go(_Page.add),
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
            onTap: () => workspace.switchTab(1),
          ),
          const SizedBox(height: 16),
          SurfaceCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.vaccines_outlined, color: AppColors.primary),
              title: const Text('Vaccination Schedule'),
              subtitle: Consumer(builder: (context, ref, _) {
                final records = ref.watch(vaccinationRecordsProvider);
                final pet = selected!;
                if (records.hasError) return const Text('Open schedule to retry');
                if (records.isLoading) return const Text('Loading vaccinations…');
                final doses = records.requireValue
                    .where((r) => r.petId == pet.id)
                    .toList();
                if (doses.isEmpty) return Text('Record the first dose for ${pet.name}');
                final due = doses.where((r) => r.nextDueDate != null).firstOrNull;
                if (due == null) return const Text('No due date recorded');
                final label = due.isOverdue ? 'Overdue' : due.isDueToday ? 'Due today' : 'Due';
                return Text('${due.vaccineName} · $label ${formatDate(due.nextDueDate!)}');
              }),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => workspace.openVaccines(selected!.id),
            ),
          ),
        ],
        const SizedBox(height: 16),
        SurfaceCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month_outlined, color: AppColors.primary),
            title: const Text('My appointments'),
            subtitle: const Text('Track requests, cancel or reschedule'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const AppointmentsScreen(),
            )),
          ),
        ),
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
                onTap: () => workspace.switchTab(2),
              ),
              QuickAction(
                label: 'Feeding Guide',
                icon: Icons.restaurant_outlined,
                accent: Accent.amber,
                onTap: () => workspace.go(selected == null ? _Page.add : _Page.guide),
              ),
              QuickAction(
                label: 'Vaccinations',
                icon: Icons.vaccines_outlined,
                accent: Accent.green,
                onTap: () {
                  if (selected == null) {
                    workspace.go(_Page.add);
                  } else {
                    workspace.openVaccines(selected!.id);
                  }
                },
              ),
              QuickAction(
                label: 'Health History',
                icon: Icons.monitor_heart_outlined,
                accent: Accent.violet,
                onTap: () {
                  if (selected == null) {
                    workspace.go(_Page.add);
                  } else {
                    workspace.openHistory(selected!.id);
                  }
                },
              ),
              QuickAction(
                label: 'Add Pet',
                icon: Icons.add_circle_outline,
                accent: Accent.gold,
                onTap: () => workspace.go(_Page.add),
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
                  _Photo(pet, 52),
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
          _Photo(pet, 76),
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
                Text('${pet.breed} • ${pet.species}',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _Pill(icon: Icons.cake_outlined, text: '${_number(pet.age)} ${pet.age == 1 ? "year" : "years"}'),
                    _Pill(
                        icon: Icons.monitor_weight_outlined,
                        text: '${_number(pet.weight)} kg'),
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

String _number(num value) => value.toString().replaceFirst(RegExp(r'\.0$'), '');

class _Photo extends StatelessWidget {
  const _Photo(this.pet, this.size);
  final Pet pet;
  final double size;

  @override
  Widget build(BuildContext context) {
    final state = context.findAncestorStateOfType<_WorkspaceState>()!;
    final path = pet.photo;
    const fallback = Icon(Icons.pets, color: AppColors.primary);
    return ClipOval(
      child: Container(
        width: size, height: size, color: AppColors.primarySoft,
        child: path == null ? fallback : FutureBuilder<Uint8List>(
          key: ValueKey(path),
          future: state.photos.putIfAbsent(path, () => state.widget.store.photoBytes(path)),
          builder: (_, snapshot) => snapshot.hasData
              ? Image.memory(snapshot.data!, fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => fallback,
          )
              : fallback,
        ),
      ),
    );
  }
}
