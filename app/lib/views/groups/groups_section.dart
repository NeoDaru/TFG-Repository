import 'package:flutter/material.dart';
import '../../models/excursion_group.dart';
import '../../models/excursion_member.dart';

class GroupsSection extends StatelessWidget {
  const GroupsSection({
    super.key,
    required this.groups,
    required this.coordinators,
    required this.isLoading,
    required this.error,
    required this.canManage,
    required this.onAdd,
  });

  final List<ExcursionGroup> groups;
  final List<ExcursionMember> coordinators;
  final bool isLoading;
  final String? error;
  final bool canManage;
  final VoidCallback onAdd;

  String _coordinatorNames(ExcursionGroup group) {
    if (group.coordinatorIds.isEmpty) return 'Sin coordinador asignado';

    final names = {
      for (final c in coordinators)
        c.userId: c.isMe ? '${c.displayName} (tú)' : c.displayName,
    };
    final list = group.coordinatorIds.map((id) => names[id] ?? 'Sin nombre');
    return 'Coordinan: ${list.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading && groups.isEmpty) {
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
        else if (groups.isEmpty)
          Text(
            canManage
                ? 'Todavía no hay grupos. Crea el primero.'
                : 'Todavía no hay grupos.',
          )
        else
          for (final group in groups)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(Icons.groups),
              title: Text(group.name),
              subtitle: Text(_coordinatorNames(group)),
            ),
        if (canManage) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.group_add),
            label: const Text('Crear grupo'),
          ),
        ],
      ],
    );
  }
}