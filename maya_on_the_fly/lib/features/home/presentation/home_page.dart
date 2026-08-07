import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../design/tokens.dart';
import '../../../utils/error_handler.dart';
import '../../documents/data/document_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final DocumentService _docService = DocumentService();
  List<Map<String, dynamic>> _documents = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    final docs = await _docService.getDocuments();
    if (mounted) setState(() { _documents = docs; _loading = false; });
  }

  Future<void> _createDocument() async {
    final id = await _docService.createDocument();
    if (mounted) context.push('/doc/$id');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Maya on the Fly')),
      body: RefreshIndicator(
        onRefresh: _loadDocuments,
        child: ListView(
          padding: const EdgeInsets.all(DesignTokens.spaceMd),
          children: [
            _QuickActions(onNewDoc: _createDocument),
            const SizedBox(height: DesignTokens.spaceLg),
            const SectionHeader(title: 'Recent Documents'),
            const SizedBox(height: DesignTokens.spaceSm),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_documents.isEmpty)
              _EmptyState(
                icon: Icons.description_outlined,
                message: 'No documents yet',
                action: 'Create your first document',
                onAction: _createDocument,
              )
            else
               ..._documents.map((doc) => _DocumentTile(doc: doc, onRenamed: _loadDocuments)),
            const SizedBox(height: DesignTokens.spaceLg),
            const SectionHeader(title: 'Recent Chats'),
            const SizedBox(height: DesignTokens.spaceSm),
            _EmptyState(
              icon: Icons.chat_bubble_outline,
              message: 'No chats yet',
              action: 'Start a conversation',
              onAction: () => context.push('/chat/new'),
              compact: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  final VoidCallback onNewDoc;
  const _QuickActions({required this.onNewDoc});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _ActionCard(icon: Icons.note_add_outlined, label: 'New Doc', onTap: onNewDoc),
        const SizedBox(width: DesignTokens.spaceSm),
        _ActionCard(icon: Icons.add_comment_outlined, label: 'New Chat', onTap: () => context.push('/chat/new')),
        const SizedBox(width: DesignTokens.spaceSm),
        _ActionCard(icon: Icons.source_outlined, label: 'Open Repo', onTap: () => context.push('/git')),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _ActionCard({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DesignTokens.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(DesignTokens.spaceMd),
            child: Column(
              children: [
                Icon(icon, size: 24),
                const SizedBox(height: DesignTokens.spaceXxs),
                Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  final Map<String, dynamic> doc;
  final VoidCallback onRenamed;
  const _DocumentTile({required this.doc, required this.onRenamed});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: DesignTokens.spaceXs),
      child: ListTile(
        title: Text(doc['title'] as String? ?? 'Untitled'),
        subtitle: Text(doc['content_preview'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${doc['word_count'] ?? 0}w', style: Theme.of(context).textTheme.bodySmall),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 18),
              onSelected: (value) {
                if (value == 'rename') _showRenameDialog(context);
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(value: 'rename', child: Row(
                  children: [Icon(Icons.edit, size: 18), SizedBox(width: 8), Text('Rename')],
                )),
              ],
            ),
          ],
        ),
        onTap: () => context.push('/doc/${doc['id']}'),
      ),
    );
  }

  void _showRenameDialog(BuildContext context) {
    final controller = TextEditingController(text: doc['title'] as String? ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename Document'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              final title = controller.text.trim();
              if (title.isNotEmpty) {
                await DocumentService().renameDocument(doc['id'] as String, title);
                if (context.mounted) {
                  Navigator.pop(ctx);
                  onRenamed();
                  ErrorHandler.showSuccess(context, 'Document renamed');
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader({super.key, required this.title, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String action;
  final VoidCallback onAction;
  final bool compact;
  const _EmptyState({required this.icon, required this.message, required this.action, required this.onAction, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? DesignTokens.spaceMd : DesignTokens.spaceXl),
        child: Column(
          children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: DesignTokens.spaceSm),
            Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: DesignTokens.spaceSm),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
