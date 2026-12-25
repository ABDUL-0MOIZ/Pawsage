import 'package:flutter/material.dart';

import '../../../appointment_management/presentation/screens/appointment_management_screen.dart';

class VetAppointmentsTab extends StatelessWidget {
  const VetAppointmentsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppointmentManagementScreen(isVet: true);
  }
}
