import 'package:flutter/material.dart';
import '../../../design/tokens.dart';
import '../../../utils/error_handler.dart';
import '../../settings/data/database/daos/profile_dao.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ProfileDao _dao = ProfileDao();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _signatureController = TextEditingController();
  String _mode = 'writer';
  bool _loading = true;
  bool _nameTouched = false;
  bool _emailTouched = false;
  final String _profileId = 'default';

  static final RegExp _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

  bool get _nameValid => _nameController.text.trim().isNotEmpty;
  bool get _emailValid => _emailController.text.trim().isEmpty || _emailRegex.hasMatch(_emailController.text.trim());
  bool get _canSave => _nameValid && _emailValid;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _dao.getProfile(_profileId);
    if (mounted && profile != null) {
      setState(() {
        _nameController.text = profile['name'] as String? ?? '';
        _emailController.text = profile['email'] as String? ?? '';
        _signatureController.text = profile['signature'] as String? ?? '';
        _mode = profile['mode'] as String? ?? 'writer';
        _loading = false;
      });
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_canSave) {
      setState(() { _nameTouched = true; _emailTouched = true; });
      return;
    }
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final existing = await _dao.getProfile(_profileId);
      await _dao.upsertProfile({
        'id': _profileId,
        'name': _nameController.text,
        'email': _emailController.text,
        'signature': _signatureController.text,
        'mode': _mode,
        'theme': existing?['theme'] ?? 'system',
        'code_theme': existing?['code_theme'] ?? 'github-dark',
        'font_size': existing?['font_size'] ?? 16,
        'created_at': existing?['created_at'] ?? now,
        'updated_at': now,
      });
      if (mounted) ErrorHandler.showSuccess(context, 'Profile saved');
    } catch (e) {
      if (mounted) ErrorHandler.showError(context, 'Failed to save: $e');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [IconButton(
          icon: const Icon(Icons.save),
          onPressed: _save,
          tooltip: 'Save profile',
        )],
      ),
      body: ListView(
        padding: const EdgeInsets.all(DesignTokens.spaceMd),
        children: [
          TextField(
            controller: _nameController,
            onChanged: (_) { if (_nameTouched) setState(() {}); },
            decoration: InputDecoration(
              labelText: 'Name',
              hintText: 'Your display name',
              errorText: _nameTouched && !_nameValid ? 'Name is required' : null,
            ),
          ),
          const SizedBox(height: DesignTokens.spaceMd),
          TextField(
            controller: _emailController,
            onChanged: (_) { if (_emailTouched) setState(() {}); },
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'your@email.com',
              errorText: _emailTouched && !_emailValid
                ? (_emailController.text.trim().isEmpty ? null : 'Enter a valid email address')
                : null,
            ),
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: DesignTokens.spaceMd),
          TextField(
            controller: _signatureController,
            decoration: const InputDecoration(labelText: 'Signature', hintText: 'Your name / title for documents'),
            maxLines: 2,
          ),
          const SizedBox(height: DesignTokens.spaceLg),
          Text('Mode', style: theme.textTheme.titleMedium),
          const SizedBox(height: DesignTokens.spaceSm),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'writer', label: Text('Writer'), icon: Icon(Icons.edit)),
              ButtonSegment(value: 'developer', label: Text('Developer'), icon: Icon(Icons.code)),
              ButtonSegment(value: 'researcher', label: Text('Researcher'), icon: Icon(Icons.search)),
              ButtonSegment(value: 'manager', label: Text('Manager'), icon: Icon(Icons.manage_accounts)),
            ],
            selected: {_mode},
            onSelectionChanged: (v) => setState(() => _mode = v.first),
          ),
          const SizedBox(height: DesignTokens.spaceSm),
          Text(
            _mode == 'writer'
              ? 'Optimized for document creation and editing'
              : _mode == 'developer'
                ? 'Tailored for code and technical writing'
                : _mode == 'researcher'
                  ? 'Focused on research and analysis'
                  : 'Designed for project management and planning',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
