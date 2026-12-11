import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/class_session.dart';
import '../../services/auth_service.dart';
import '../../services/schedule_repository.dart';
import '../../utils/validators.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/status_view.dart';

/// Add a new class, or edit an existing one when [existing] is given.
class ClassFormScreen extends StatefulWidget {
  const ClassFormScreen({super.key, this.existing});

  final ClassSession? existing;

  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _course;
  late final TextEditingController _room;
  late int _day;
  late TimeOfDay _start;
  late TimeOfDay _end;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _course = TextEditingController(text: e?.courseName ?? '');
    _room = TextEditingController(text: e?.room ?? '');
    _day = e?.day ?? DateTime.now().weekday;
    _start = e != null ? _toTime(e.startMinutes) : const TimeOfDay(hour: 9, minute: 0);
    _end = e != null ? _toTime(e.endMinutes) : const TimeOfDay(hour: 10, minute: 30);
  }

  @override
  void dispose() {
    _course.dispose();
    _room.dispose();
    super.dispose();
  }

  static TimeOfDay _toTime(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  static int _toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      helpText: isStart ? 'Class starts at' : 'Class ends at',
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        // Keep the same duration when moving the start time.
        if (_toMinutes(_end) <= _toMinutes(_start)) {
          final end = _toMinutes(_start) + 90;
          _end = _toTime(end > 1439 ? 1439 : end);
        }
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (_toMinutes(_end) <= _toMinutes(_start)) {
      setState(() => _error = 'The end time must be after the start time.');
      return;
    }

    final uid = context.read<AuthService>().currentUser?.uid;
    if (uid == null) return;
    final repo = context.read<ScheduleRepository>();

    final session = ClassSession(
      id: widget.existing?.id ?? ScheduleRepository.newId(),
      ownerUid: uid,
      courseName: _course.text.trim(),
      day: _day,
      startMinutes: _toMinutes(_start),
      endMinutes: _toMinutes(_end),
      room: _room.text.trim(),
    );

    final conflict = repo.findConflict(session);
    if (conflict != null) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Time conflict'),
          content: Text(
            'This overlaps with "${conflict.courseName}" '
            '(${conflict.timeRange}) on ${conflict.dayName}. Save anyway?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Go back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save anyway'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    await repo.save(session);
    if (!mounted) return;
    showMessage(context, _isEditing ? 'Class updated' : 'Class added');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit class' : 'Add class')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _course,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Course name',
                  hintText: 'e.g. Mobile Computing',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
                validator: (v) => Validators.requiredField(v, 'course name'),
              ),
              const SizedBox(height: 20),
              Text('Day', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final d in ClassSession.weekOrder)
                    ChoiceChip(
                      label: Text(ClassSession.weekdayName(d)),
                      selected: _day == d,
                      onSelected: (_) => setState(() => _day = d),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Time', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickTime(isStart: true),
                    icon: const Icon(Icons.schedule),
                    label: Text(
                        'Starts ${ClassSession.formatMinutes(_toMinutes(_start))}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickTime(isStart: false),
                    icon: const Icon(Icons.schedule_outlined),
                    label: Text(
                        'Ends ${ClassSession.formatMinutes(_toMinutes(_end))}'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _room,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: 'Room',
                  hintText: 'e.g. B-204 or Lab 3',
                  prefixIcon: Icon(Icons.meeting_room_outlined),
                ),
                validator: (v) => Validators.requiredField(v, 'room'),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(_isEditing ? 'Save changes' : 'Add class'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
