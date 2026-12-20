import 'package:flutter/material.dart';

import '../../../../core/widgets/app_shell.dart';
import '../../../../core/widgets/coming_soon.dart';
import '../../../../shared/widgets/profile_tab.dart';
import '../widgets/vet_dashboard_tab.dart';

class VetHomeScreen extends StatelessWidget {
  const VetHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      tabs: const [
        VetDashboardTab(),
        ComingSoonTab(
          title: 'Appointments',
          icon: Icons.calendar_month_outlined,
        ),
        ComingSoonTab(title: 'Patients', icon: Icons.groups_outlined),
        ProfileTab(),
      ],
      items: const [
        ShellNavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home_rounded,
          label: 'Home',
        ),
        ShellNavItem(
          icon: Icons.calendar_month_outlined,
          activeIcon: Icons.calendar_month,
          label: 'Appointments',
        ),
        ShellNavItem(
          icon: Icons.groups_outlined,
          activeIcon: Icons.groups,
          label: 'Patients',
        ),
        ShellNavItem(
          icon: Icons.person_outline,
          activeIcon: Icons.person,
          label: 'Profile',
        ),
      ],
      centerLabel: 'New Appointment',
      onCenterTap: () => showComingSoon(context, 'New appointment'),
    );
  }
}
