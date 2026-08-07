import 'dart:convert';
import 'package:http/http.dart' as http;
import 'ai_provider.dart';
import '../../../../utils/secure_storage.dart';

class CustomProvider extends AiProvider {
  @override
  final String id = 'custom';
  @override
  final String name = 'Custom';
  @override
  String get baseUrl => _cachedUrl ?? '';
  @override
  List<String> get models => _cachedModels ?? ['custom-model'];
  @override
  final bool isEnabled = true;

  String? _apiKey;
  String? _cachedUrl;
  List<String>? _cachedModels;

  Future<void> _loadConfig() async {
    _apiKey ??= await AppSecureStorage.getApiKey(id);
    if (_cachedUrl == null) {
      _cachedUrl = await AppSecureStorage.read('custom_api_url');
      final modelsStr = await AppSecureStorage.read('custom_models');
      _cachedModels = modelsStr?.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList() ?? ['custom-model'];
    }
  }

  Future<String?> get apiKey async {
    await _loadConfig();
    return _apiKey;
  }

  String get configuredUrl => _cachedUrl ?? '';
  bool get isConfigured => (_cachedUrl ?? '').isNotEmpty;

  Future<void> saveConfig({required String url, required String modelsStr}) async {
    _cachedUrl = url;
    _cachedModels = modelsStr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    await AppSecureStorage.write('custom_api_url', url);
    await AppSecureStorage.write('custom_models', modelsStr);
  }

  @override
  Map<String, dynamic> defaultHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  @override
  Future<AiCompletionResult> complete({
    required String model,
    required List<Map<String, String>> messages,
    double temperature = 0.7,
    int maxTokens = 8192,
  }) async {
    final key = await apiKey;
    final url = configuredUrl;
    if (url.isEmpty) throw Exception('Custom API URL not configured');

    final response = await http.post(
      Uri.parse('$url/chat/completions'),
      headers: {
        ...defaultHeaders(),
        if (key != null && key.isNotEmpty) 'Authorization': 'Bearer $key',
      },
      body: jsonEncode({
        'model': model,
        'messages': messages,
        'temperature': temperature,
        'max_tokens': maxTokens,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Custom API error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final choice = (data['choices'] as List).first as Map<String, dynamic>;
    final usage = data['usage'] as Map<String, dynamic>?;

    return AiCompletionResult(
      content: (choice['message'] as Map<String, dynamic>)['content'] as String? ?? '',
      inputTokens: usage?['prompt_tokens'] as int? ?? 0,
      outputTokens: usage?['completion_tokens'] as int? ?? 0,
      model: model,
      providerId: id,
    );
  }

  @override
  Stream<String> completeStream({
    required String model,
    required List<Map<String, String>> messages,
    double temperature = 0.7,
    int maxTokens = 8192,
  }) async* {
    final key = await apiKey;
    final url = configuredUrl;
    if (url.isEmpty) throw Exception('Custom API URL not configured');

    final request = http.Request('POST', Uri.parse('$url/chat/completions'));
    request.headers.addAll({
      ...defaultHeaders(),
      if (key != null && key.isNotEmpty) 'Authorization': 'Bearer $key',
    });
    request.body = jsonEncode({
      'model': model,
      'messages': messages,
      'temperature': temperature,
      'max_tokens': maxTokens,
      'stream': true,
    });

    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
      throw Exception('Custom API error ${response.statusCode}');
    }

    await for (final chunk in response.stream.transform(utf8.decoder)) {
      final lines = chunk.split('\n');
      for (final line in lines) {
        if (line.startsWith('data: ')) {
          final dataStr = line.substring(6).trim();
          if (dataStr == '[DONE]') return;
          if (dataStr.isEmpty) continue;

          try {
            final data = jsonDecode(dataStr) as Map<String, dynamic>;
            final choice = (data['choices'] as List).first as Map<String, dynamic>;
            final delta = choice['delta'] as Map<String, dynamic>?;
            final content = delta?['content'] as String?;
            if (content != null && content.isNotEmpty) {
              yield content;
            }
          } catch (_) {}
        }
      }
    }
  }
}
