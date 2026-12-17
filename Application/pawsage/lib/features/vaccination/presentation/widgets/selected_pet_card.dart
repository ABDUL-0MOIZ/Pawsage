import 'package:flutter/material.dart';

import '../../domain/entities/vaccination_pet.dart';

class SelectedPetCard extends StatelessWidget {
  const SelectedPetCard({super.key, required this.pet});

  final VaccinationPet? pet;

  @override
  Widget build(BuildContext context) {
    final selectedPet = pet;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: selectedPet?.imageUrl == null
                ? Container(
                    width: 52,
                    height: 52,
                    color: const Color(0xFFE3F1EC),
                    child: const Icon(Icons.pets, color: Color(0xFF0B4D3F)),
                  )
                : Image.network(
                    selectedPet!.imageUrl!,
                    width: 52,
                    height: 52,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 52,
                      height: 52,
                      color: const Color(0xFFE3F1EC),
                      child: const Icon(Icons.pets, color: Color(0xFF0B4D3F)),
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
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  selectedPet?.description ?? 'Choose a pet to record vaccination',
                  style: const TextStyle(fontSize: 11, color: Color(0xFF777780)),
                ),
              ],
            ),
          ),
          Text(
            selectedPet == null ? 'Required' : 'Selected',
            style: const TextStyle(
              color: Color(0xFF0B4D3F), fontSize: 11, fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
