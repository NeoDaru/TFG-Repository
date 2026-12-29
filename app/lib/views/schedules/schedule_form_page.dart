import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/schedules/schedule_form_controller.dart';
import '../../core/date_format.dart';
import '../../models/meeting_point.dart';
import '../../models/schedule.dart';
import '../../repositories/schedule_repository.dart';

class ScheduleFormArgs {
  const ScheduleFormArgs({
    required this.points,
    required this.initialDate,
    this.initialPointId,
    this.schedule,
  });

  final List<MeetingPoint> points;
  final DateTime initialDate;
  final String? initialPointId;
  final Schedule? schedule;
}

class ScheduleFormPage extends StatefulWidget {
  const ScheduleFormPage({super.key, required this.args});

  final ScheduleFormArgs args;

  @override
  State<ScheduleFormPage> createState() => _ScheduleFormPageState();
}

class _ScheduleFormPageState extends State<ScheduleFormPage> {
  late final ScheduleFormController _controller;
  final _formKey = GlobalKey<FormState>();
  final _dateField = TextEditingController();
  final _timeField = TextEditingController();
  final _label = TextEditingController();

  String? _pointId;
  DateTime? _date;
  TimeOfDay? _time;

  @override
  void initState() {
    super.initState();
    final args = widget.args;
    _controller = ScheduleFormController(
      ScheduleRepository(),
      schedule: args.schedule,
    );

    final schedule = args.schedule;
    if (schedule != null) {
      final at = schedule.scheduledAt;
      _pointId = schedule.meetingPointId;
      _date = DateTime(at.year, at.month, at.day);
      _time = TimeOfDay(hour: at.hour, minute: at.minute);
      _dateField.text = formatDate(at);
      _timeField.text = formatTime(at);
      _label.text = schedule.label;
    } else {
      _pointId = args.initialPointId ??
          (args.points.length == 1 ? args.points.first.id : null);
      final d = args.initialDate;
      _date = DateTime(d.year, d.month, d.day);
      _dateField.text = formatDate(_date!);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _dateField.dispose();
    _timeField.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = _date ?? today;
    final first = current.isBefore(today) ? current : today;

    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: first,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null && mounted) {
      setState(() => _date = picked);
      _dateField.text = formatDate(picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null && mounted) {
      setState(() => _time = picked);
      _timeField.text = MaterialLocalizations.of(context)
          .formatTimeOfDay(picked, alwaysUse24HourFormat: true);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final scheduledAt = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );
    final saved = await _controller.save(
      meetingPointId: _pointId!,
      scheduledAt: scheduledAt,
      label: _label.text.trim(),
    );
    if (saved && mounted) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_controller.isEditing ? 'Editar horario' : 'Nuevo horario'),
      ),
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
                    DropdownButtonFormField<String>(
                      initialValue: _pointId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Punto de encuentro',
                      ),
                      items: [
                        for (final point in widget.args.points)
                          DropdownMenuItem(
                            value: point.id,
                            child: Text(
                              point.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _pointId = value),
                      validator: (value) =>
                      value == null ? 'Elige el punto de encuentro' : null,
                    ),
                    TextFormField(
                      controller: _dateField,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Fecha',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: _pickDate,
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Elige la fecha'
                          : null,
                    ),
                    TextFormField(
                      controller: _timeField,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Hora',
                        suffixIcon: Icon(Icons.access_time),
                      ),
                      onTap: _pickTime,
                      validator: (value) => (value == null || value.isEmpty)
                          ? 'Elige la hora'
                          : null,
                    ),
                    TextFormField(
                      controller: _label,
                      decoration: const InputDecoration(
                        labelText: 'Etiqueta (opcional)',
                        hintText: 'Por ejemplo: Salida, Regreso',
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      maxLength: 100,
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
                            : Text(
                          _controller.isEditing
                              ? 'Guardar cambios'
                              : 'Guardar horario',
                        ),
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