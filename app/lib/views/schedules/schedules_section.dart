import 'package:flutter/material.dart';
import '../../core/date_format.dart';
import '../../models/schedule.dart';

enum _ScheduleAction { edit, delete }

class SchedulesSection extends StatelessWidget {
  const SchedulesSection({
    super.key,
    required this.schedules,
    required this.isLoading,
    required this.error,
    required this.canManage,
    required this.hasMeetingPoints,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onOpenMeetingPoint,
  });

  final List<Schedule> schedules;
  final bool isLoading;
  final String? error;
  final bool canManage;
  final bool hasMeetingPoints;
  final VoidCallback onAdd;
  final void Function(Schedule schedule) onEdit;
  final void Function(Schedule schedule) onDelete;
  final void Function(Schedule schedule) onOpenMeetingPoint;

  Widget _buildTrailing(Schedule schedule) {
    if (!canManage) return const Icon(Icons.chevron_right);

    return PopupMenuButton<_ScheduleAction>(
      tooltip: 'Opciones',
      onSelected: (action) {
        switch (action) {
          case _ScheduleAction.edit:
            onEdit(schedule);
          case _ScheduleAction.delete:
            onDelete(schedule);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: _ScheduleAction.edit, child: Text('Editar')),
        PopupMenuItem(value: _ScheduleAction.delete, child: Text('Eliminar')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && schedules.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          )
        else if (schedules.isEmpty)
          Text(
            canManage && !hasMeetingPoints
                ? 'Todavía no hay horarios. Crea primero un punto de encuentro.'
                : canManage
                ? 'Todavía no hay horarios. Añade el primero.'
                : 'Todavía no hay horarios establecidos.',
          )
        else
          for (final schedule in schedules)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.schedule),
              title: Text(formatDateTime(schedule.scheduledAt)),
              subtitle: Text(
                schedule.label.isEmpty
                    ? schedule.meetingPointName
                    : '${schedule.label} · ${schedule.meetingPointName}',
              ),
              trailing: _buildTrailing(schedule),
              onTap: () => onOpenMeetingPoint(schedule),
            ),
        if (canManage) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: hasMeetingPoints ? onAdd : null,
            icon: const Icon(Icons.add_alarm),
            label: const Text('Añadir horario'),
          ),
        ],
      ],
    );
  }
}