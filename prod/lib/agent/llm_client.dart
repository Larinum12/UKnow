import 'dart:convert';

import 'package:http/http.dart' as http;

/// Provider configuration. PROD speaks the OpenAI-compatible Chat Completions
/// protocol, which DeepSeek serves natively. Two connection modes:
///  * proxy  — PROD AI proxy (prod/backend): holds the provider key server-side,
///             enforces quotas. The app only has an install token.
///  * direct — the user's own DeepSeek key, stored in OS secure storage.
class LlmConfig {
  const LlmConfig({required this.mode, required this.baseUrl, required this.model, this.token, this.inputPricePerM = 0.15, this.outputPricePerM = 0.6, this.monthlyTokenBudget = 2000000});

  final String mode; // 'proxy' | 'direct'
  final String baseUrl;
  final String model;
  final String? token;
  final double inputPricePerM;
  final double outputPricePerM;
  final int monthlyTokenBudget;

  static const defaultDirectUrl = 'https://api.deepseek.com';
  /// Verify against https://api-docs.deepseek.com/quick_start/pricing before release.
  static const defaultModel = 'deepseek-v4-flash';

  bool get isConfigured => baseUrl.isNotEmpty && model.isNotEmpty && (token?.isNotEmpty ?? false);
}

class ToolCall {
  ToolCall(this.id, this.name, this.arguments);
  final String id;
  final String name;
  final String arguments; // raw JSON string from the model
  Map<String, Object?> toJson() => {
        'id': id,
        'type': 'function',
        'function': {'name': name, 'arguments': arguments},
      };
}

class LlmReply {
  LlmReply({required this.content, required this.toolCalls, this.promptTokens = 0, this.completionTokens = 0, this.cacheHitTokens = 0});
  final String content;
  final List<ToolCall> toolCalls;
  final int promptTokens;
  final int completionTokens;
  final int cacheHitTokens;
}

class LlmException implements Exception {
  LlmException(this.message, {this.status});
  final String message;
  final int? status;
  @override
  String toString() => message;
}

abstract interface class LlmClient {
  Future<LlmReply> chat(List<Map<String, Object?>> messages, List<Map<String, Object?>> tools);
}

class OpenAiCompatibleClient implements LlmClient {
  OpenAiCompatibleClient(this.config, {http.Client? httpClient}) : _http = httpClient ?? http.Client();
  final LlmConfig config;
  final http.Client _http;

  @override
  Future<LlmReply> chat(List<Map<String, Object?>> messages, List<Map<String, Object?>> tools) async {
    final base = config.baseUrl.replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse(config.mode == 'proxy' ? '$base/v1/chat' : '$base/chat/completions');
    if (uri.scheme != 'https' && uri.host != 'localhost' && uri.host != '127.0.0.1') {
      throw LlmException('Разрешены только HTTPS-подключения к AI');
    }
    final body = {
      'model': config.model,
      'messages': messages,
      if (tools.isNotEmpty) 'tools': tools,
      if (tools.isNotEmpty) 'tool_choice': 'auto',
      'temperature': 0.3,
      'max_tokens': 2048,
      'stream': false,
    };
    http.Response res;
    var attempt = 0;
    while (true) {
      try {
        res = await _http
            .post(uri, headers: {'content-type': 'application/json', 'authorization': 'Bearer ${config.token}'}, body: jsonEncode(body))
            .timeout(const Duration(seconds: 90));
      } catch (e) {
        throw LlmException('Нет соединения с AI-сервисом: $e');
      }
      // Retry once on transient overload; never loop (each retry costs money).
      if ((res.statusCode == 429 || res.statusCode == 503) && attempt == 0) {
        attempt++;
        await Future<void>.delayed(const Duration(seconds: 2));
        continue;
      }
      break;
    }
    if (res.statusCode != 200) {
      final msg = switch (res.statusCode) {
        401 => 'Ключ или токен AI недействителен',
        402 => 'Недостаточно средств на балансе AI-провайдера',
        429 => 'Превышен лимит запросов, попробуйте позже',
        _ => 'AI-сервис вернул ошибку ${res.statusCode}',
      };
      throw LlmException(msg, status: res.statusCode);
    }
    final j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final msg = ((j['choices'] as List).first as Map)['message'] as Map<String, dynamic>;
    final calls = <ToolCall>[
      for (final c in (msg['tool_calls'] as List?) ?? const [])
        ToolCall(c['id'] as String, (c['function'] as Map)['name'] as String, ((c['function'] as Map)['arguments'] as String?) ?? '{}'),
    ];
    final usage = (j['usage'] as Map?) ?? const {};
    return LlmReply(
      content: (msg['content'] as String?) ?? '',
      toolCalls: calls,
      promptTokens: (usage['prompt_tokens'] as int?) ?? 0,
      completionTokens: (usage['completion_tokens'] as int?) ?? 0,
      cacheHitTokens: (usage['prompt_cache_hit_tokens'] as int?) ?? 0,
    );
  }
}
