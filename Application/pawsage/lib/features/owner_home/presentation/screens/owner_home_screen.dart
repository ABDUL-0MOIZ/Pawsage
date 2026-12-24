import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'appointments_screen.dart';

import '../../../../core/widgets/app_shell.dart';
import '../../../../shared/widgets/profile_tab.dart';
import '../../widgets/owner_dashboard_tab.dart';
import '../../../vet_home/presentation/providers/owner_providers.dart';
import 'pet_management_screen.dart';
import 'vet_search_tab.dart';

class OwnerHomeScreen extends ConsumerWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(ownerAppointmentsRealtimeProvider);
    Future<void> addPet() async {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const PetManagementScreen(openAddOnStart: true),
        ),
      );
      ref.invalidate(petsProvider);
    }

    return AppShell(
      tabs: const [
        OwnerDashboardTab(),
        PetManagementScreen(),
        VetSearchTab(),
        ProfileTab(),
      ],
      items: const [
        ShellNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
        ),
        ShellNavItem(
          icon: Icons.pets_outlined,
          activeIcon: Icons.pets,
          label: 'My Pets',
        ),
        ShellNavItem(
          icon: Icons.local_hospital_outlined,
          activeIcon: Icons.local_hospital,
          label: 'Vets',
        ),
        ShellNavItem(
          icon: Icons.person_outline,
          activeIcon: Icons.person,
          label: 'Profile',
        ),
      ],
      onCenterTap: addPet,
      centerLabel: 'Add Pet',
      centerIcon: Icons.add,
    );
  }
}
