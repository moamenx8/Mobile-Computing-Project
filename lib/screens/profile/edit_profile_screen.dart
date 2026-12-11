import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../services/user_repository.dart';
import '../../utils/sync.dart';
import '../../utils/validators.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/status_view.dart';
import '../../widgets/user_avatar.dart';

/// Edit the name and photo URL stored in Firestore.
///
/// The photo is just a link to an image on the web (no Firebase Storage,
/// which needs a paid plan). The preview updates as you type.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _photoUrl = TextEditingController(text: widget.user.photoUrl);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _photoUrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);

    final updated = widget.user.copyWith(
      name: _name.text.trim(),
      photoUrl: _photoUrl.text.trim(),
    );
    try {
      final result =
          await context.read<UserRepository>().updateProfile(updated);
      if (!mounted) return;
      // Keep Firebase Auth's display name in sync (used as announcement
      // author). Not critical, so errors are ignored.
      context
          .read<AuthService>()
          .currentUser
          ?.updateDisplayName(updated.name)
          .catchError((Object _) {});
      showMessage(
        context,
        result == WriteResult.synced
            ? 'Profile saved'
            : 'Saved on this phone — it will sync when you are back online',
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not save your profile: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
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
              // Live preview — rebuilds whenever either field changes.
              ListenableBuilder(
                listenable: Listenable.merge([_name, _photoUrl]),
                builder: (context, _) => Center(
                  child: UserAvatar(
                    photoUrl: Validators.optionalImageUrl(_photoUrl.text) == null
                        ? _photoUrl.text
                        : '',
                    name: _name.text,
                    email: widget.user.email,
                    radius: 56,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'If the link is empty or broken, your initials are shown.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Name',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: Validators.name,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _photoUrl,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'Photo URL',
                  hintText: 'https://example.com/me.jpg',
                  helperText: 'Paste a direct link to a .jpg or .png image',
                  prefixIcon: const Icon(Icons.link),
                  suffixIcon: IconButton(
                    tooltip: 'Clear photo URL',
                    icon: const Icon(Icons.clear),
                    onPressed: _photoUrl.clear,
                  ),
                ),
                validator: Validators.optionalImageUrl,
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => _photoUrl.text =
                      'https://picsum.photos/seed/${widget.user.uid}/300',
                  icon: const Icon(Icons.auto_awesome_outlined),
                  label: const Text('Try a sample image'),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
