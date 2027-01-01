import 'package:flutter/material.dart';

import '../../domain/entities/user_role.dart';

class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _RoleTab(
            label: 'Pet owner',
            icon: Icons.pets_outlined,
            active: selected == UserRole.owner,
            onTap: () => onChanged(UserRole.owner),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _RoleTab(
            label: 'Veterinarian',
            icon: Icons.medical_services_outlined,
            active: selected == UserRole.vet,
            onTap: () => onChanged(UserRole.vet),
          ),
        ),
      ],
    );
  }
}

class _RoleTab extends StatelessWidget {
  const _RoleTab({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  static const green = Color(0xFF145643);

  @override
  Widget build(BuildContext context) {
    final foreground = active ? Colors.white : green;

    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: Material(
        color: active ? green : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: active ? green : const Color(0xFFE9EDE8),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}