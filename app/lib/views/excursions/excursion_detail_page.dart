import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/excursions/excursion_detail_controller.dart';
import '../../controllers/meeting_points/meeting_point_list_controller.dart';
import '../../controllers/schedules/schedule_list_controller.dart';
import '../../controllers/groups/group_list_controller.dart';
import '../../core/date_format.dart';
import '../../models/excursion.dart';
import '../../models/excursion_member.dart';
import '../../models/excursion_role.dart';
import '../../models/meeting_point.dart';
import '../../models/schedule.dart';
import '../../repositories/excursion_repository.dart';
import '../../repositories/meeting_point_repository.dart';
import '../../repositories/schedule_repository.dart';
import '../../repositories/group_repository.dart';
import '../meeting_points/meeting_point_sheet.dart';
import '../meeting_points/meeting_points_section.dart';
import '../schedules/schedule_form_page.dart';
import '../groups/group_form_page.dart';
import '../groups/groups_section.dart';
import '../schedules/schedules_section.dart';
import '../widgets/confirm_dialog.dart';
import 'access_code_section.dart';
import 'excursion_status_section.dart';

class ExcursionDetailPage extends StatefulWidget {
  const ExcursionDetailPage({super.key, required this.excursionId});

  final String excursionId;

  @override
  State<ExcursionDetailPage> createState() => _ExcursionDetailPageState();
}

class _ExcursionDetailPageState extends State<ExcursionDetailPage> {
  late final ExcursionDetailController _controller;
  late final MeetingPointListController _points;
  late final ScheduleListController _schedules;
  late final GroupListController _groups;

  @override
  void initState() {
    super.initState();
    _controller =
        ExcursionDetailController(ExcursionRepository(), widget.excursionId);
    _points = MeetingPointListController(
      MeetingPointRepository(),
      widget.excursionId,
    );
    _schedules = ScheduleListController(
      ScheduleRepository(),
      widget.excursionId,
    );
    _groups = GroupListController(GroupRepository(), widget.excursionId);
    _controller.load();
    _points.load();
    _schedules.load();
    _groups.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    _points.dispose();
    _schedules.dispose();
    _groups.dispose();
    super.dispose();
  }

  Future<void> _refresh() => Future.wait([
    _controller.load(),
    _points.load(),
    _schedules.load(),
    _groups.load(),
  ]);

  Future<void> _edit(Excursion excursion) async {
    final updated = await context.push<bool>(
      '/excursions/${excursion.id}/edit',
      extra: excursion,
    );
    if (updated == true) _controller.load();
  }

  Future<void> _addMeetingPoint() async {
    final created = await context.push<bool>(
      '/excursions/${widget.excursionId}/meeting-points/new',
    );
    if (created == true) _points.load();
  }

  Future<void> _editMeetingPoint(MeetingPoint point) async {
    final updated = await context.push<bool>(
      '/excursions/${widget.excursionId}/meeting-points/${point.id}/edit',
      extra: point,
    );
    if (updated == true) {
      _points.load();
      _schedules.load();
    }
  }

  Future<void> _deleteMeetingPoint(MeetingPoint point) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Eliminar punto de encuentro',
      message: 'Se eliminará «${point.name}» y sus horarios. '
          'Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final deleted = await _points.delete(point.id);
    _schedules.load();
    if (!deleted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _points.actionError ?? 'No se pudo eliminar el punto de encuentro',
          ),
        ),
      );
    }
  }

  Future<void> _addSchedule({String? pointId}) async {
    final excursion = _controller.excursion;
    if (excursion == null) return;

    final created = await context.push<bool>(
      '/excursions/${widget.excursionId}/schedules/new',
      extra: ScheduleFormArgs(
        points: _points.points,
        initialDate: excursion.startAt,
        initialPointId: pointId,
      ),
    );
    if (created == true) _schedules.load();
  }

  Future<void> _editSchedule(Schedule schedule) async {
    final excursion = _controller.excursion;
    if (excursion == null) return;

    final updated = await context.push<bool>(
      '/excursions/${widget.excursionId}/schedules/${schedule.id}/edit',
      extra: ScheduleFormArgs(
        points: _points.points,
        initialDate: excursion.startAt,
        schedule: schedule,
      ),
    );
    if (updated == true) _schedules.load();
  }

  Future<void> _deleteSchedule(Schedule schedule) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Eliminar horario',
      message: 'Se eliminará el horario del '
          '${formatDateTime(schedule.scheduledAt)} en '
          '«${schedule.meetingPointName}». Esta acción no se puede deshacer.',
      confirmLabel: 'Eliminar',
    );
    if (!confirmed) return;

    final deleted = await _schedules.delete(schedule.id);
    if (!deleted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _schedules.actionError ?? 'No se pudo eliminar el horario',
          ),
        ),
      );
    }
  }

  Future<void> _addGroup() async {
    final created = await context.push<bool>(
      '/excursions/${widget.excursionId}/groups/new',
      extra: GroupFormArgs(coordinators: _controller.coordinators),
    );
    if (created == true) _groups.load();
  }

  void _openMeetingPoint(Schedule schedule) {
    final matches = _points.points.where((p) => p.id == schedule.meetingPointId);
    if (matches.isEmpty) return;
    showMeetingPointSheet(context, matches.first);
  }

  // Pide confirmación, ejecuta la acción y avisa si falla
  Future<void> _confirmMemberAction({
    required String title,
    required String message,
    required String confirmLabel,
    required Future<bool> Function() action,
  }) async {
    final confirmed = await showConfirmDialog(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
    if (!confirmed) return;

    final ok = await action();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _controller.actionError ?? 'No se pudo completar la acción',
          ),
        ),
      );
    }
  }

  Future<void> _removeParticipant(ExcursionMember member) {
    return _confirmMemberAction(
      title: 'Retirar participante',
      message: 'Se retirará a «${member.displayName}» de la excursión y dejará '
          'de verla. Podría volver a unirse si conoce un código de acceso válido.',
      confirmLabel: 'Retirar',
      action: () => _controller.removeParticipant(member.userId),
    );
  }

  Future<void> _promote(ExcursionMember member) {
    return _confirmMemberAction(
      title: 'Hacer coordinador',
      message: '«${member.displayName}» pasará a ser coordinador y podrá editar '
          'la excursión y gestionar participantes, grupos, puntos de encuentro '
          'y horarios.',
      confirmLabel: 'Hacer coordinador',
      action: () => _controller.promoteToCoordinator(member.userId),
    );
  }

  Future<void> _demote(ExcursionMember member) {
    return _confirmMemberAction(
      title: 'Quitar rol de coordinador',
      message: '«${member.displayName}» pasará a ser participante y dejará de '
          'gestionar la excursión. Si coordinaba algún grupo en solitario, '
          'ese grupo pasará al propietario.',
      confirmLabel: 'Quitar rol',
      action: () async {
        final ok = await _controller.demoteCoordinator(member.userId);
        _groups.load();
        return ok;
      },
    );
  }

  Future<void> _onMemberAction(ExcursionMember member, _MemberAction action) {
    switch (action) {
      case _MemberAction.promote:
        return _promote(member);
      case _MemberAction.remove:
        return _removeParticipant(member);
      case _MemberAction.demote:
        return _demote(member);
    }
  }

  Widget _membersContent({
    required List<ExcursionMember> members,
    required String emptyText,
    String? ownerId,
    bool showJoinDate = false,
    List<_MemberAction> Function(ExcursionMember member)? actionsFor,
    void Function(ExcursionMember member, _MemberAction action)? onAction,
  }) {
    if (_controller.membersError != null) {
      return Text(
        _controller.membersError!,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      );
    }
    if (members.isEmpty) return Text(emptyText);
    return Column(
      children: [
        for (final member in members)
          _MemberTile(
            member: member,
            showJoinDate: showJoinDate,
            isOwner: member.userId == ownerId,
            actions: actionsFor == null ? const [] : actionsFor(member),
            onAction:
            onAction == null ? null : (action) => onAction(member, action),
          ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, Excursion? excursion) {
    if (excursion == null) {
      if (_controller.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _controller.error ?? 'No se pudo cargar la excursión.',
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: _controller.load,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final isCoordinator = excursion.role == ExcursionRole.coordinator;
    final canManage = isCoordinator && excursion.status.allowsEditing;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                excursion.name,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text(excursion.status.label)),
                  Chip(label: Text(excursion.role.label)),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'Fecha y hora',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _InfoRow(
                      icon: Icons.calendar_today,
                      text: MaterialLocalizations.of(context)
                          .formatFullDate(excursion.startAt),
                    ),
                    _InfoRow(
                      icon: Icons.access_time,
                      text: formatTime(excursion.startAt),
                    ),
                  ],
                ),
              ),
              _InfoSection(
                title: 'Descripción',
                child: Text(
                  excursion.description.isEmpty
                      ? 'Esta excursión no tiene descripción.'
                      : excursion.description,
                ),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([_points, _schedules]),
                builder: (context, _) => _InfoSection(
                  title: 'Puntos de encuentro',
                  child: MeetingPointsSection(
                    points: _points.points,
                    schedules: _schedules.schedules,
                    isLoading: _points.isLoading,
                    error: _points.error,
                    canManage: canManage,
                    onAdd: _addMeetingPoint,
                    onAddSchedule: (point) => _addSchedule(pointId: point.id),
                    onEdit: _editMeetingPoint,
                    onDelete: _deleteMeetingPoint,
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: Listenable.merge([_points, _schedules]),
                builder: (context, _) => _InfoSection(
                  title: 'Horarios',
                  child: SchedulesSection(
                    schedules: _schedules.schedules,
                    isLoading: _schedules.isLoading,
                    error: _schedules.error,
                    canManage: canManage,
                    hasMeetingPoints: _points.points.isNotEmpty,
                    onAdd: _addSchedule,
                    onEdit: _editSchedule,
                    onDelete: _deleteSchedule,
                    onOpenMeetingPoint: _openMeetingPoint,
                  ),
                ),
              ),
              _InfoSection(
                title: 'Coordinadores',
                child: _membersContent(
                  members: _controller.coordinators,
                  emptyText: 'Esta excursión no tiene coordinadores.',
                  ownerId: excursion.ownerId,
                  actionsFor: canManage
                      ? (ExcursionMember member) =>
                  member.userId == excursion.ownerId || member.isMe
                      ? const <_MemberAction>[]
                      : const [_MemberAction.demote]
                      : null,
                  onAction: _onMemberAction,
                ),
              ),
              if (isCoordinator)
                _InfoSection(
                  title: 'Participantes (${_controller.participants.length})',
                  child: _membersContent(
                    members: _controller.participants,
                    showJoinDate: true,
                    emptyText: 'Todavía no se ha unido ningún participante. '
                        'Comparte el código de acceso para invitarlos.',
                    actionsFor: canManage
                        ? (ExcursionMember member) => const [
                      _MemberAction.promote,
                      _MemberAction.remove,
                    ]
                        : null,
                    onAction: _onMemberAction,
                  ),
                ),
              if (isCoordinator)
                ListenableBuilder(
                  listenable: _groups,
                  builder: (context, _) => _InfoSection(
                    title: 'Grupos (${_groups.groups.length})',
                    child: GroupsSection(
                      groups: _groups.groups,
                      coordinators: _controller.coordinators,
                      isLoading: _groups.isLoading,
                      error: _groups.error,
                      canManage: canManage,
                      onAdd: _addGroup,
                    ),
                  ),
                ),
              if (isCoordinator)
                _InfoSection(
                  title: 'Estado de la excursión',
                  child: ExcursionStatusSection(
                    excursion: excursion,
                    onChanged: _controller.load,
                  ),
                ),
              if (isCoordinator && excursion.status.isActive)
                _InfoSection(
                  title: 'Código de acceso',
                  child: AccessCodeSection(excursionId: excursion.id),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final excursion = _controller.excursion;
        final canEdit = excursion != null &&
            excursion.role == ExcursionRole.coordinator &&
            excursion.status.allowsEditing;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detalle de la excursión'),
            actions: [
              if (canEdit)
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Editar excursión',
                  onPressed: () => _edit(excursion),
                ),
            ],
          ),
          body: _buildBody(context, excursion),
        );
      },
    );
  }
}

class _InfoSection extends StatelessWidget {
  const _InfoSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

enum _MemberAction { promote, remove, demote }

String _memberActionLabel(_MemberAction action) => switch (action) {
  _MemberAction.promote => 'Hacer coordinador',
  _MemberAction.remove => 'Retirar de la excursión',
  _MemberAction.demote => 'Quitar rol de coordinador',
};

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    this.showJoinDate = false,
    this.isOwner = false,
    this.actions = const [],
    this.onAction,
  });

  final ExcursionMember member;
  final bool showJoinDate;
  final bool isOwner;
  final List<_MemberAction> actions;
  final void Function(_MemberAction action)? onAction;

  @override
  Widget build(BuildContext context) {
    final name = member.displayName;
    final initial = String.fromCharCode(name.runes.first).toUpperCase();
    final details = [
      if (isOwner) 'Propietario',
      if (showJoinDate) 'Se unió el ${formatDate(member.joinedAt)}',
    ];

    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: CircleAvatar(child: Text(initial)),
      title: Text(member.isMe ? '$name (tú)' : name),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      trailing: actions.isEmpty
          ? null
          : PopupMenuButton<_MemberAction>(
        tooltip: 'Opciones',
        onSelected: onAction,
        itemBuilder: (context) => [
          for (final action in actions)
            PopupMenuItem(
              value: action,
              child: Text(_memberActionLabel(action)),
            ),
        ],
      ),
    );
  }
}