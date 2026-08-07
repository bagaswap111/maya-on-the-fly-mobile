import 'package:flutter/material.dart';
import '../../../utils/error_handler.dart';
import '../../../utils/secure_storage.dart';
import '../data/git_service.dart';

class GitRepoListPage extends StatefulWidget {
  const GitRepoListPage({super.key});

  @override
  State<GitRepoListPage> createState() => _GitRepoListPageState();
}

class _GitRepoListPageState extends State<GitRepoListPage> {
  final GitService _git = GitService();
  List<Map<String, String>> _remotes = [];
  final _urlController = TextEditingController();
  final _nameController = TextEditingController();
  final _patController = TextEditingController();
  bool _hasPat = false;

  @override
  void initState() {
    super.initState();
    _load();
    _checkPat();
  }

  Future<void> _checkPat() async {
    final pat = await AppSecureStorage.getGitHubPat();
    if (mounted) setState(() => _hasPat = pat != null && pat.isNotEmpty);
  }

  void _load() {
    try { _remotes = _git.getRemotes(); } catch (e) {
      debugPrint('GitRepoListPage._load error: $e');
      _remotes = [];
      if (mounted) ErrorHandler.showError(context, 'Failed to load remotes');
    }
    if (mounted) setState(() {});
  }

  void _addRemote() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Remote'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name', hintText: 'origin')),
            TextField(controller: _urlController, decoration: const InputDecoration(labelText: 'URL', hintText: 'https://github.com/user/repo.git')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () {
            _git.addRemote(_nameController.text, _urlController.text);
            _nameController.clear();
            _urlController.clear();
            Navigator.pop(ctx);
            _load();
          }, child: const Text('Add')),
        ],
      ),
    );
  }

  void _showGitHubPatDialog() {
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.login),
            SizedBox(width: 8),
            Text('Connect GitHub'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter your GitHub Personal Access Token to enable push/pull operations.'),
            const SizedBox(height: 12),
            TextField(
              controller: _patController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Personal Access Token',
                hintText: 'ghp_...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create a token at github.com/settings/tokens',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          if (_hasPat)
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await AppSecureStorage.delete('github_pat');
                _patController.clear();
                await _checkPat();
                messenger.showSnackBar(const SnackBar(content: Text('GitHub disconnected')));
              },
              child: Text('Disconnect', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final pat = _patController.text.trim();
              if (pat.isNotEmpty) {
                Navigator.pop(ctx);
                await AppSecureStorage.saveGitHubPat(pat);
                _patController.clear();
                await _checkPat();
                messenger.showSnackBar(const SnackBar(content: Text('GitHub connected')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _urlController.dispose();
    _nameController.dispose();
    _patController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Remotes'),
        actions: [
          IconButton(icon: const Icon(Icons.login), tooltip: 'Connect GitHub', onPressed: _showGitHubPatDialog),
          IconButton(icon: const Icon(Icons.add), onPressed: _addRemote),
        ],
      ),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(12),
            color: _hasPat ? theme.colorScheme.primaryContainer : theme.colorScheme.surfaceContainerHighest,
            child: ListTile(
              leading: Icon(Icons.login, color: _hasPat ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant),
              title: Text(_hasPat ? 'GitHub Connected' : 'Connect GitHub'),
              subtitle: Text(_hasPat ? 'Personal Access Token saved' : 'Sign in to push/pull from GitHub'),
              trailing: TextButton(onPressed: _showGitHubPatDialog, child: Text(_hasPat ? 'Manage' : 'Connect')),
            ),
          ),
          Expanded(
            child: _remotes.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_off, size: 48, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(height: 12),
                      Text('No remotes configured', style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 8),
                      FilledButton.tonal(onPressed: _addRemote, child: const Text('Add Remote')),
                    ],
                  ),
                )
              : ListView(
                  children: _remotes.map((r) => ListTile(
                    leading: const Icon(Icons.cloud),
                    title: Text(r['name'] ?? ''),
                    subtitle: Text(r['url'] ?? ''),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        _git.removeRemote(r['name']!);
                        _load();
                      },
                    ),
                  )).toList(),
                ),
          ),
         ],
      ),
    );
  }
}
