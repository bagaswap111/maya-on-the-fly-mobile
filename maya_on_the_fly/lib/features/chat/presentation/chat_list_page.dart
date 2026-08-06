import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/chat_service.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  final ChatService _chatService = ChatService();
  List<Map<String, dynamic>> _sessions = [];
  List<Map<String, dynamic>> _filteredSessions = [];
  bool _loading = true;
  bool _searching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSessions();
    _searchController.addListener(_filterSessions);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    final sessions = await _chatService.getSessions();
    if (mounted) {
      setState(() { _sessions = sessions; _filteredSessions = sessions; _loading = false; });
    }
  }

  void _filterSessions() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredSessions = query.isEmpty
          ? _sessions
          : _sessions.where((s) => (s['title'] as String? ?? '').toLowerCase().contains(query)).toList();
    });
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) { _searchController.clear(); _filteredSessions = _sessions; }
    });
  }

  Future<void> _newSession() async {
    final id = await _chatService.createSession();
    if (mounted) context.push('/chat/$id');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(controller: _searchController, autofocus: true, decoration: const InputDecoration(hintText: 'Search chats...', border: InputBorder.none))
            : const Text('Chats'),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: _toggleSearch),
          IconButton(icon: const Icon(Icons.add), onPressed: _newSession),
        ],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _sessions.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 48, color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  Text('No conversations yet', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
                  const SizedBox(height: 16),
                  FilledButton.tonal(onPressed: _newSession, child: const Text('Start a chat')),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadSessions,
              child: ListView.builder(
                itemCount: _filteredSessions.length,
                itemBuilder: (context, index) {
                  final session = _filteredSessions[index];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.chat)),
                    title: Text(session['title'] as String? ?? 'Chat'),
                    subtitle: Text(session['agent_id'] as String? ?? ''),
                    trailing: Text(session['token_count'].toString()),
                    onTap: () => context.push('/chat/${session['id']}'),
                  );
                },
              ),
            ),
    );
  }
}
