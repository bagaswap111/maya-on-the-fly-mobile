import 'dart:convert';
import 'package:http/http.dart' as http;
import 'ai_provider.dart';
import '../../../../utils/secure_storage.dart';

class AnthropicProvider extends AiProvider {
  @override
  final String id = 'anthropic';
  @override
  final String name = 'Anthropic';
  @override
  final String baseUrl = 'https://api.anthropic.com/v1';
  @override
  final List<String> models = ['claude-3-5-sonnet-20241022', 'claude-3-opus-20240229', 'claude-3-haiku-20240307'];
  @override
  final bool isEnabled = true;

  String? _apiKey;

  Future<String?> get apiKey async {
    _apiKey ??= await AppSecureStorage.getApiKey(id);
    return _apiKey;
  }

  @override
  Map<String, dynamic> defaultHeaders() {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'anthropic-version': '2023-06-01',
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
    if (key == null) throw Exception('Anthropic API key not configured');

    final systemMsg = messages.where((m) => m['role'] == 'system').toList();
    final chatMsgs = messages.where((m) => m['role'] != 'system').toList();

    final body = <String, dynamic>{
      'model': model,
      'messages': chatMsgs,
      'max_tokens': maxTokens,
      'temperature': temperature,
    };
    if (systemMsg.isNotEmpty) {
      body['system'] = systemMsg.map((m) => m['content']).join('\n');
    }

    final response = await http.post(
      Uri.parse('$baseUrl/messages'),
      headers: {
        ...defaultHeaders(),
        'x-api-key': key,
      },
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      throw Exception('Anthropic API error ${response.statusCode}: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final content = (data['content'] as List).first as Map<String, dynamic>;
    final usage = data['usage'] as Map<String, dynamic>?;

    return AiCompletionResult(
      content: content['text'] as String? ?? '',
      inputTokens: usage?['input_tokens'] as int? ?? 0,
      outputTokens: usage?['output_tokens'] as int? ?? 0,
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
    if (key == null) throw Exception('Anthropic API key not configured');

    final systemMsg = messages.where((m) => m['role'] == 'system').toList();
    final chatMsgs = messages.where((m) => m['role'] != 'system').toList();

    final body = <String, dynamic>{
      'model': model,
      'messages': chatMsgs,
      'max_tokens': maxTokens,
      'temperature': temperature,
      'stream': true,
    };
    if (systemMsg.isNotEmpty) {
      body['system'] = systemMsg.map((m) => m['content']).join('\n');
    }

    final request = http.Request('POST', Uri.parse('$baseUrl/messages'));
    request.headers.addAll({
      ...defaultHeaders(),
      'x-api-key': key,
    });
    request.body = jsonEncode(body);

    final response = await http.Client().send(request);

    if (response.statusCode != 200) {
      throw Exception('Anthropic API error ${response.statusCode}');
    }

    await for (final chunk in response.stream.transform(utf8.decoder)) {
      final lines = chunk.split('\n');
      for (final line in lines) {
        if (line.startsWith('data: ')) {
          final dataStr = line.substring(6).trim();
          if (dataStr.isEmpty) continue;

          try {
            final data = jsonDecode(dataStr) as Map<String, dynamic>;
            final type = data['type'] as String?;
            if (type == 'content_block_delta') {
              final delta = data['delta'] as Map<String, dynamic>?;
              final text = delta?['text'] as String?;
              if (text != null && text.isNotEmpty) {
                yield text;
              }
            }
          } catch (_) {}
        }
      }
    }
  }
}
