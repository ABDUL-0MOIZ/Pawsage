import 'package:flutter/material.dart';

import '../../domain/entities/vaccination_pet.dart';

class SelectedPetCard extends StatelessWidget {
  const SelectedPetCard({super.key, required this.pet});

  final VaccinationPet? pet;

  @override
  Widget build(BuildContext context) {
    final selectedPet = pet;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: selectedPet?.imageUrl == null ||
                    selectedPet!.imageUrl!.isEmpty
                ? Container(
                    width: 52,
                    height: 52,
                    color: const Color(0xFFE3F1EC),
                    child: const Icon(
                      Icons.pets,
                      color: Color(0xFF0B4D3F),
                      size: 25,
                    ),
                  )
                : Image.network(
                    selectedPet.imageUrl!,
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 52,
                      height: 52,
                      color: const Color(0xFFE3F1EC),
                      child: const Icon(
                        Icons.pets,
                        color: Color(0xFF0B4D3F),
                        size: 25,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedPet?.name ?? 'No pet selected',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF24242A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  selectedPet?.description ??
                      'Choose a pet to record vaccination',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF777780),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'Selected',
            style: TextStyle(
              color: Color(0xFF0B4D3F),
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

