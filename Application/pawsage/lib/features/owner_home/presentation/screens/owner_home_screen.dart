import 'package:flutter/material.dart';

import '../../../../core/widgets/app_shell.dart';
import '../../../../core/widgets/coming_soon.dart';
import '../../../../shared/widgets/profile_tab.dart';
import '../../widgets/owner_dashboard_tab.dart';
import 'pet_management_screen.dart';

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      tabs: const [
        OwnerDashboardTab(),
        PetManagementScreen(),
        ComingSoonTab(title: 'Find a Vet', icon: Icons.local_hospital_outlined),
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
      centerLabel: 'Symptom Check',
      centerIcon: Icons.healing,
      onCenterTap: () => showComingSoon(context, 'Symptom check'),
    );
  }
}
