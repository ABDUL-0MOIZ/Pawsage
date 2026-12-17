import 'package:flutter/material.dart';

import '../../../auth/presentation/widgets/home_placeholder.dart';

class VetHomeScreen extends StatelessWidget {
  const VetHomeScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const HomePlaceholder(title: 'Veterinarian Home');
}
