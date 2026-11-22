import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:flutter/material.dart';

class ReminderCategoryStyle {
  const ReminderCategoryStyle({
    required this.label,
    required this.hint,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String label;
  final String hint;
  final IconData icon;
  final Color color;
  final Color tint;

  static ReminderCategoryStyle of(ReminderCategory category) =>
      switch (category) {
        ReminderCategory.medico => const ReminderCategoryStyle(
            label: 'Visita al médico',
            hint: 'Una cita, un examen, un control',
            icon: Icons.medical_services_outlined,
            color: AppColors.accent,
            tint: AppColors.accentTint,
          ),
        ReminderCategory.medicamento => const ReminderCategoryStyle(
            label: 'Medicamento',
            hint: 'Una pastilla, un remedio, unas gotas',
            icon: Icons.medication_outlined,
            color: AppColors.info,
            tint: AppColors.infoTint,
          ),
        ReminderCategory.otro => const ReminderCategoryStyle(
            label: 'Otra cosa',
            hint: 'Un trámite, un cumpleaños, regar las plantas',
            icon: Icons.push_pin_outlined,
            color: AppColors.success,
            tint: AppColors.successTint,
          ),
      };
}

class ReminderCategoryIcon extends StatelessWidget {
  const ReminderCategoryIcon({super.key, required this.category});

  final ReminderCategory category;

  @override
  Widget build(BuildContext context) {
    final style = ReminderCategoryStyle.of(category);
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: style.tint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(style.icon, color: style.color, size: 22),
      ),
    );
  }
}
