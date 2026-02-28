import 'dart:convert';
import 'dart:io';

class GlmChatMessage {
  const GlmChatMessage({required this.role, required this.content});

  final String role;
  final String content;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'role': role,
      'content': content,
    };
  }
}

abstract class GlmChatGateway {
  Future<String> chat({
    required String apiKey,
    required List<GlmChatMessage> messages,
    required bool enableThinking,
  });
}

class GlmChatService {
  const GlmChatService({required GlmChatGateway gateway}) : _gateway = gateway;

  final GlmChatGateway _gateway;

  Future<String> send({
    required String apiKey,
    required List<GlmChatMessage> history,
    required String userPrompt,
    required bool enableThinking,
  }) {
    final List<GlmChatMessage> messages = <GlmChatMessage>[
      const GlmChatMessage(
        role: 'system',
        content: '你是 Alive 的回忆助手。输出中文，简洁温暖，信息具体。',
      ),
      ...history,
      GlmChatMessage(role: 'user', content: userPrompt),
    ];
    return _gateway.chat(
      apiKey: apiKey,
      messages: messages,
      enableThinking: enableThinking,
    );
  }
}

class GlmDirectChatGateway implements GlmChatGateway {
  GlmDirectChatGateway({
    String endpoint =
        'https://open.bigmodel.cn/api/coding/paas/v4/chat/completions',
    String model = 'glm-5',
  })  : _endpoint = endpoint,
        _model = model;

  final String _endpoint;
  final String _model;

  @override
  Future<String> chat({
    required String apiKey,
    required List<GlmChatMessage> messages,
    required bool enableThinking,
  }) async {
    final String key = apiKey.trim();
    if (key.isEmpty) {
      throw StateError('未配置 GLM API Key。');
    }
    final Uri uri = Uri.parse(_endpoint);
    final HttpClient httpClient = HttpClient();
    try {
      final HttpClientRequest request = await httpClient.postUrl(uri);
      request.headers.set(
          HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');

      final Map<String, dynamic> payload = <String, dynamic>{
        'model': _model,
        'temperature': 0.7,
        'max_tokens': 380,
        'messages':
            messages.map((GlmChatMessage item) => item.toJson()).toList(),
        'thinking': <String, dynamic>{
          'type': enableThinking ? 'enabled' : 'disabled',
        },
      };

      request.add(utf8.encode(jsonEncode(payload)));
      final HttpClientResponse response = await request.close();
      final String body = await utf8.decodeStream(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('GLM 请求失败（${response.statusCode}）: $body');
      }
      final Map<String, dynamic> data =
          jsonDecode(body) as Map<String, dynamic>;
      final String content = _extractMessageContent(data).trim();
      if (content.isEmpty) {
        final String snippet =
            body.length > 260 ? '${body.substring(0, 260)}...' : body;
        throw StateError('AI 返回为空，请重试。响应片段: $snippet');
      }
      return content;
    } finally {
      httpClient.close(force: true);
    }
  }

  String _extractMessageContent(Map<String, dynamic> data) {
    final List<dynamic>? choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      return '';
    }
    final Map<String, dynamic>? first = choices.first as Map<String, dynamic>?;
    final Map<String, dynamic>? message =
        first?['message'] as Map<String, dynamic>?;
    final String primary = _extractDynamicText(message?['content']);
    if (primary.isNotEmpty) {
      return primary;
    }

    final String fromChoiceContent = _extractDynamicText(first?['content']);
    if (fromChoiceContent.isNotEmpty) {
      return fromChoiceContent;
    }

    final String fromChoiceText = _extractDynamicText(first?['text']);
    if (fromChoiceText.isNotEmpty) {
      return fromChoiceText;
    }

    final String topOutput = _extractDynamicText(data['output_text']);
    if (topOutput.isNotEmpty) {
      return topOutput;
    }

    final String topContent = _extractDynamicText(data['content']);
    if (topContent.isNotEmpty) {
      return topContent;
    }

    return '';
  }

  String _extractDynamicText(dynamic value) {
    if (value is String) {
      return value.trim();
    }
    if (value is num || value is bool) {
      return value.toString();
    }
    if (value is List<dynamic>) {
      return value
          .map<String>((dynamic item) => _extractDynamicText(item))
          .where((String text) => text.isNotEmpty)
          .join('\n')
          .trim();
    }
    if (value is Map<String, dynamic>) {
      for (final String key in <String>['text', 'content', 'output_text']) {
        final String extracted = _extractDynamicText(value[key]);
        if (extracted.isNotEmpty) {
          return extracted;
        }
      }
      return '';
    }
    return '';
  }
}
