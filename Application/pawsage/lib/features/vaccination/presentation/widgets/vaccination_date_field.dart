import 'package:flutter/material.dart';

/// Date input styled consistently for the manual vaccination form.
class VaccinationDateField extends StatelessWidget {
  const VaccinationDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.optional = false,
    this.errorText,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final bool optional;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          optional ? '$label - optional' : label,
          style: const TextStyle(
            color: Color(0xFF24242A),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EEF6),
              borderRadius: BorderRadius.circular(12),
              border: errorText == null
                  ? null
                  : Border.all(color: const Color(0xFFC62828)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? 'Select date' : value,
                    style: TextStyle(
                      color: value.isEmpty
                          ? const Color(0xFF8E8E96)
                          : const Color(0xFF55555C),
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(Icons.calendar_today_outlined,
                    size: 17, color: Color(0xFF777780)),
              ],
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 5),
          Text(errorText!, style: const TextStyle(color: Color(0xFFC62828), fontSize: 12)),
        ],
      ],
    );
  }
}

