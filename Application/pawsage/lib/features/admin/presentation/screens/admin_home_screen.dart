import 'package:flutter/material.dart';

import '../../../auth/presentation/widgets/home_placeholder.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const HomePlaceholder(title: 'Admin Dashboard');
}
