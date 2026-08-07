import 'package:flutter/material.dart';
import '../../../design/tokens.dart';
import '../../../utils/secure_storage.dart';

class ModelManagerPage extends StatefulWidget {
  const ModelManagerPage({super.key});

  @override
  State<ModelManagerPage> createState() => _ModelManagerPageState();
}

class _ModelManagerPageState extends State<ModelManagerPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _currentTab = 0;

  static const _providers = [
    {'id': 'deepseek', 'name': 'DeepSeek', 'icon': Icons.psychology, 'hint': 'sk-...', 'prefix': 'sk-', 'url': 'platform.deepseek.com'},
    {'id': 'openai', 'name': 'OpenAI', 'icon': Icons.auto_awesome, 'hint': 'sk-...', 'prefix': 'sk-', 'url': 'platform.openai.com'},
    {'id': 'anthropic', 'name': 'Anthropic', 'icon': Icons.smart_toy, 'hint': 'sk-ant-...', 'prefix': 'sk-ant-', 'url': 'console.anthropic.com'},
    {'id': 'custom', 'name': 'Custom', 'icon': Icons.dns, 'hint': 'optional', 'prefix': '', 'url': ''},
  ];

  static const _models = {
    'deepseek': ['deepseek-v4-flash', 'deepseek-chat', 'deepseek-reasoner'],
    'openai': ['gpt-4o', 'gpt-4o-mini', 'o1-preview', 'o1-mini'],
    'anthropic': ['claude-3-5-sonnet-20241022', 'claude-3-opus-20240229', 'claude-3-haiku-20240307'],
    'custom': ['custom-model'],
  };

  final Map<String, TextEditingController> _apiKeyControllers = {};
  final Map<String, bool> _obscureKeys = {};
  final Map<String, bool> _showKeyWarnings = {};
  final Map<String, bool> _keyTouched = {};
  final Map<String, String> _selectedModels = {};
  final Map<String, String> _loadedKeys = {};
  bool _loading = true;

  final _customUrlController = TextEditingController();
  final _customModelsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _providers.length, vsync: this);
    _tabController.addListener(() {
      if (_currentTab != _tabController.index) {
        setState(() => _currentTab = _tabController.index);
      }
    });
    for (final p in _providers) {
      final id = p['id'] as String;
      _apiKeyControllers[id] = TextEditingController();
      _obscureKeys[id] = true;
      _showKeyWarnings[id] = false;
      _keyTouched[id] = false;
      _selectedModels[id] = _models[id]?.first ?? '';
    }
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final c in _apiKeyControllers.values) {
      c.dispose();
    }
    _customUrlController.dispose();
    _customModelsController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    for (final p in _providers) {
      final id = p['id'] as String;
      final key = await AppSecureStorage.getApiKey(id);
      final model = await AppSecureStorage.read('${id}_selected_model');
      if (id == 'custom' && mounted) {
        final url = await AppSecureStorage.read('custom_api_url');
        final models = await AppSecureStorage.read('custom_models');
        setState(() {
          _customUrlController.text = url ?? '';
          _customModelsController.text = models ?? 'custom-model';
        });
      }
      if (mounted) {
        setState(() {
          if (key != null) {
            _apiKeyControllers[id]!.text = key;
            _loadedKeys[id] = key;
          }
          if (model != null) _selectedModels[id] = model;
        });
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  String get _currentProviderId => _providers[_currentTab]['id'] as String;
  bool get _isKeyValid {
    final provider = _providers[_currentTab];
    final prefix = provider['prefix'] as String;
    final key = _apiKeyControllers[_currentProviderId]!.text.trim();
    return key.isEmpty || (prefix.isEmpty || key.startsWith(prefix));
  }

  Future<void> _saveCurrent() async {
    final id = _currentProviderId;

    if (!_isKeyValid) {
      setState(() => _keyTouched[id] = true);
      return;
    }

    final key = _apiKeyControllers[id]!.text.trim();
    if (key.isEmpty) {
      await AppSecureStorage.delete('api_key_$id');
    } else {
      await AppSecureStorage.saveApiKey(id, key);
    }
    await AppSecureStorage.write('${id}_selected_model', _selectedModels[id]!);

    if (id == 'custom') {
      await AppSecureStorage.write('custom_api_url', _customUrlController.text.trim());
      await AppSecureStorage.write('custom_models', _customModelsController.text.trim());
    }

    setState(() {
      _showKeyWarnings[id] = false;
      _keyTouched[id] = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${_providers[_currentTab]['name']} settings saved'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          action: SnackBarAction(
            label: 'OK',
            onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    final id = _currentProviderId;
    final provider = _providers[_currentTab];
    final providerName = provider['name'] as String;
    final providerIcon = provider['icon'] as IconData;
    final hint = provider['hint'] as String;
    final url = provider['url'] as String;
    final hasKey = (_loadedKeys[id] ?? '').isNotEmpty;
    final models = _models[id] ?? ['custom-model'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Providers'),
        actions: [IconButton(icon: const Icon(Icons.save), onPressed: _saveCurrent)],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: _providers.map((p) => Tab(
            icon: Icon(p['icon'] as IconData, size: 20),
            text: p['name'] as String,
          )).toList(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(DesignTokens.spaceMd),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(DesignTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(providerIcon, color: theme.colorScheme.primary),
                      const SizedBox(width: DesignTokens.spaceSm),
                      Text(providerName, style: theme.textTheme.titleMedium),
                      const Spacer(),
                      Icon(
                        hasKey ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: hasKey ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: DesignTokens.spaceMd),
                  if (id == 'custom') ...[
                    TextField(
                      controller: _customUrlController,
                      decoration: const InputDecoration(
                        labelText: 'API URL',
                        hintText: 'https://api.example.com/v1',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: DesignTokens.spaceMd),
                    TextField(
                      controller: _customModelsController,
                      decoration: const InputDecoration(
                        labelText: 'Models (comma-separated)',
                        hintText: 'model-a, model-b',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: DesignTokens.spaceMd),
                  ],
                  TextField(
                    controller: _apiKeyControllers[id],
                    obscureText: _obscureKeys[id]!,
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: hint,
                      suffixIcon: IconButton(
                        icon: Icon(_obscureKeys[id]! ? Icons.visibility : Icons.visibility_off),
                        onPressed: () => setState(() => _obscureKeys[id] = !_obscureKeys[id]!),
                      ),
                      errorText: _keyTouched[id] == true && !_isKeyValid
                          ? 'API key should start with "${provider['prefix']}"'
                          : null,
                    ),
                    onChanged: (_) {
                      if (!_showKeyWarnings[id]!) setState(() => _showKeyWarnings[id] = true);
                      if (_keyTouched[id] == true) setState(() {});
                    },
                  ),
                  if (_showKeyWarnings[id] == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('Save your changes', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
                    ),
                  if (url.isNotEmpty) ...[
                    const SizedBox(height: DesignTokens.spaceSm),
                    Text('Get an API key at $url', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: DesignTokens.spaceMd),
          Text('Available Models', style: theme.textTheme.titleMedium),
          const SizedBox(height: DesignTokens.spaceSm),
          ...(models.map((m) => Card(
            child: ListTile(
              leading: const Icon(Icons.memory),
              title: Text(m),
              subtitle: Text(m == models.first ? 'Recommended' : ''),
              trailing: Icon(
                _selectedModels[id] == m ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: _selectedModels[id] == m ? theme.colorScheme.primary : null,
              ),
              onTap: () => setState(() => _selectedModels[id] = m),
            ),
          ))),
        ],
      ),
    );
  }
}
