import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/announcement.dart';
import '../../services/announcement_repository.dart';
import '../../services/auth_service.dart';
import '../../utils/sync.dart';
import '../../utils/validators.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/status_view.dart';

/// Create a new announcement, or edit one when [existing] is given.
class AnnouncementFormScreen extends StatefulWidget {
  const AnnouncementFormScreen({super.key, this.existing});

  final Announcement? existing;

  @override
  State<AnnouncementFormScreen> createState() => _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState extends State<AnnouncementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _body = TextEditingController(text: widget.existing?.body);
  bool _busy = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthService>().currentUser;
    if (user == null) return;
    final repo = context.read<AnnouncementRepository>();

    setState(() => _busy = true);
    try {
      final WriteResult result;
      if (_isEditing) {
        result = await repo.update(
          id: widget.existing!.id,
          title: _title.text,
          body: _body.text,
        );
      } else {
        final displayName = user.displayName?.trim() ?? '';
        result = await repo.add(
          title: _title.text,
          body: _body.text,
          author: displayName.isNotEmpty ? displayName : (user.email ?? ''),
          authorUid: user.uid,
        );
      }
      if (!mounted) return;
      showMessage(
        context,
        result == WriteResult.queuedOffline
            ? 'Saved offline — it will be published when you are back online'
            : (_isEditing ? 'Announcement updated' : 'Announcement published'),
      );
      Navigator.of(context).pop();
    } catch (e) {
      // e.g. PERMISSION_DENIED from the database rules.
      if (mounted) setState(() => _error = 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit announcement' : 'New announcement'),
      ),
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
                controller: _title,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g. Library closes early on Thursday',
                ),
                validator: (v) => Validators.requiredField(v, 'title'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _body,
                maxLength: 2000,
                minLines: 5,
                maxLines: 12,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Message',
                  alignLabelWithHint: true,
                ),
                validator: (v) => Validators.requiredField(v, 'message'),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_outlined),
                label: Text(_isEditing ? 'Save changes' : 'Publish'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
