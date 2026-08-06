import 'package:flutter/material.dart';
import '../../../design/tokens.dart';
import '../../../utils/secure_storage.dart';

class EditorSettingsPage extends StatefulWidget {
  const EditorSettingsPage({super.key});

  @override
  State<EditorSettingsPage> createState() => _EditorSettingsPageState();
}

class _EditorSettingsPageState extends State<EditorSettingsPage> {
  bool _spellCheck = true;
  bool _autoCapitalization = false;
  bool _lineNumbers = true;
  int _tabWidth = 2;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final spellCheck = await AppSecureStorage.read('editor_spell_check');
    final autoCap = await AppSecureStorage.read('editor_auto_capitalization');
    final lineNumbers = await AppSecureStorage.read('editor_line_numbers');
    final tabWidth = await AppSecureStorage.read('editor_tab_width');
    if (mounted) {
      setState(() {
        _spellCheck = spellCheck != 'false';
        _autoCapitalization = autoCap == 'true';
        _lineNumbers = lineNumbers != 'false';
        _tabWidth = int.tryParse(tabWidth ?? '2') ?? 2;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    await AppSecureStorage.write('editor_spell_check', _spellCheck.toString());
    await AppSecureStorage.write('editor_auto_capitalization', _autoCapitalization.toString());
    await AppSecureStorage.write('editor_line_numbers', _lineNumbers.toString());
    await AppSecureStorage.write('editor_tab_width', _tabWidth.toString());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Editor settings saved')));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editor Settings'),
        actions: [IconButton(icon: const Icon(Icons.save), onPressed: _save)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(DesignTokens.spaceMd),
        children: [
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Spell Check'),
                  subtitle: const Text('Highlight spelling errors in editor'),
                  value: _spellCheck,
                  onChanged: (v) => setState(() => _spellCheck = v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Auto-capitalization'),
                  subtitle: const Text('Capitalize first letter of sentences'),
                  value: _autoCapitalization,
                  onChanged: (v) => setState(() => _autoCapitalization = v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Line Numbers'),
                  subtitle: const Text('Show line numbers in editor gutter'),
                  value: _lineNumbers,
                  onChanged: (v) => setState(() => _lineNumbers = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: DesignTokens.spaceMd),
          Card(
            child: ListTile(
              title: const Text('Tab Width'),
              subtitle: Text('$_tabWidth spaces'),
              trailing: DropdownButton<int>(
                value: _tabWidth,
                items: const [
                  DropdownMenuItem(value: 2, child: Text('2 spaces')),
                  DropdownMenuItem(value: 4, child: Text('4 spaces')),
                ],
                onChanged: (v) => setState(() => _tabWidth = v ?? _tabWidth),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
