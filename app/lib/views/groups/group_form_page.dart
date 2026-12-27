import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/groups/group_form_controller.dart';
import '../../core/validators.dart';
import '../../models/excursion_member.dart';
import '../../repositories/group_repository.dart';

class GroupFormArgs {
  const GroupFormArgs({required this.coordinators});

  final List<ExcursionMember> coordinators;
}

class GroupFormPage extends StatefulWidget {
  const GroupFormPage({
    super.key,
    required this.excursionId,
    required this.args,
  });

  final String excursionId;
  final GroupFormArgs args;

  @override
  State<GroupFormPage> createState() => _GroupFormPageState();
}

class _GroupFormPageState extends State<GroupFormPage> {
  late final GroupFormController _controller;
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final Set<String> _selected;
  String? _coordinatorsError;

  @override
  void initState() {
    super.initState();
    _controller = GroupFormController(GroupRepository(), widget.excursionId);
    _selected = {
      for (final c in widget.args.coordinators)
        if (c.isMe) c.userId,
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final formOk = _formKey.currentState!.validate();
    final hasCoordinator = _selected.isNotEmpty;
    setState(() {
      _coordinatorsError =
      hasCoordinator ? null : 'Elige al menos un coordinador para el grupo';
    });
    if (!formOk || !hasCoordinator) return;

    final saved = await _controller.create(
      name: _name.text.trim(),
      coordinatorIds: _selected.toList(),
    );
    if (saved && mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo grupo')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _name,
                      decoration:
                      const InputDecoration(labelText: 'Nombre del grupo'),
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 100,
                      validator: Validators.groupName,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Coordinadores del grupo',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    for (final coordinator in widget.args.coordinators)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          coordinator.isMe
                              ? '${coordinator.displayName} (tú)'
                              : coordinator.displayName,
                        ),
                        value: _selected.contains(coordinator.userId),
                        onChanged: (checked) => setState(() {
                          if (checked == true) {
                            _selected.add(coordinator.userId);
                          } else {
                            _selected.remove(coordinator.userId);
                          }
                        }),
                      ),
                    if (_coordinatorsError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          _coordinatorsError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (_controller.error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _controller.error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _controller.isSaving ? null : _submit,
                        child: _controller.isSaving
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child:
                          CircularProgressIndicator(strokeWidth: 2),
                        )
                            : const Text('Crear grupo'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}