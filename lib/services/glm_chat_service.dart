import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef ReasoningChunkCallback = void Function(String chunk);
typedef ShouldCancelCallback = bool Function();

class AiRequestCancelled implements Exception {
  const AiRequestCancelled();

  @override
  String toString() => 'AI 请求已取消';
}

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
    ReasoningChunkCallback? onReasoningChunk,
    ShouldCancelCallback? shouldCancel,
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
    ReasoningChunkCallback? onReasoningChunk,
    ShouldCancelCallback? shouldCancel,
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
      onReasoningChunk: onReasoningChunk,
      shouldCancel: shouldCancel,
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
    ReasoningChunkCallback? onReasoningChunk,
    ShouldCancelCallback? shouldCancel,
  }) async {
    const int maxAttempts = 3;
    final bool wantsStreaming = onReasoningChunk != null;
    for (int attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        return await _chatOnce(
          apiKey: apiKey,
          messages: messages,
          enableThinking: enableThinking,
          onReasoningChunk: wantsStreaming ? onReasoningChunk : null,
          shouldCancel: shouldCancel,
        );
      } on AiRequestCancelled {
        rethrow;
      } catch (error) {
        final bool canRetry = _isTransientNetworkError(error);
        if (!canRetry) {
          rethrow;
        }
        if (attempt == maxAttempts) {
          if (wantsStreaming) {
            try {
              return await _chatOnce(
                apiKey: apiKey,
                messages: messages,
                enableThinking: enableThinking,
                onReasoningChunk: null,
                shouldCancel: shouldCancel,
              );
            } catch (_) {
              // Fall through and throw richer network error below.
            }
          }
          throw StateError('网络连接不稳定，已自动重试多次仍失败，请稍后再试。原始错误: $error');
        }
        await Future<void>.delayed(Duration(milliseconds: 450 * attempt));
      }
    }
    throw StateError('AI 请求失败，请稍后重试。');
  }

  Future<String> _chatOnce({
    required String apiKey,
    required List<GlmChatMessage> messages,
    required bool enableThinking,
    ReasoningChunkCallback? onReasoningChunk,
    ShouldCancelCallback? shouldCancel,
  }) async {
    final String key = apiKey.trim();
    if (key.isEmpty) {
      throw StateError('未配置 GLM API Key。');
    }
    final Uri uri = Uri.parse(_endpoint);
    final HttpClient httpClient = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final HttpClientRequest request = await httpClient.postUrl(uri);
      request.headers.set(
          HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');
      request.persistentConnection = false;
      if (onReasoningChunk != null) {
        request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
      }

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

      if (onReasoningChunk != null) {
        payload['stream'] = true;
      }

      request.add(utf8.encode(jsonEncode(payload)));
      final HttpClientResponse response =
          await request.close().timeout(const Duration(seconds: 45));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final String body = await utf8.decodeStream(response);
        throw StateError('GLM 请求失败（${response.statusCode}）: $body');
      }

      if (onReasoningChunk != null) {
        return _parseStreamingResponse(
          response,
          onReasoningChunk: onReasoningChunk,
          shouldCancel: shouldCancel,
        ).timeout(const Duration(minutes: 3));
      }

      final String body = await utf8
          .decodeStream(response)
          .timeout(const Duration(seconds: 90));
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

  bool _isTransientNetworkError(Object error) {
    if (error is SocketException || error is TimeoutException) {
      return true;
    }
    if (error is HttpException) {
      final String msg = error.message.toLowerCase();
      if (msg.contains('connection closed') ||
          msg.contains('connection reset') ||
          msg.contains('timed out') ||
          msg.contains('broken pipe')) {
        return true;
      }
    }
    return false;
  }

  Future<String> _parseStreamingResponse(
    HttpClientResponse response, {
    required ReasoningChunkCallback onReasoningChunk,
    ShouldCancelCallback? shouldCancel,
  }) async {
    final StringBuffer contentBuffer = StringBuffer();
    await for (final String rawLine
        in response.transform(utf8.decoder).transform(const LineSplitter())) {
      if (shouldCancel?.call() ?? false) {
        throw const AiRequestCancelled();
      }
      final String line = rawLine.trim();
      if (!line.startsWith('data:')) {
        continue;
      }
      final String payload = line.substring(5).trim();
      if (payload.isEmpty) {
        continue;
      }
      if (payload == '[DONE]') {
        break;
      }
      final dynamic decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) {
        continue;
      }
      final List<dynamic> choices =
          decoded['choices'] as List<dynamic>? ?? <dynamic>[];
      if (choices.isEmpty) {
        continue;
      }
      final Map<String, dynamic> first =
          choices.first as Map<String, dynamic>? ?? <String, dynamic>{};
      final Map<String, dynamic> delta =
          first['delta'] as Map<String, dynamic>? ?? <String, dynamic>{};

      final String reasoning = _extractDynamicText(delta['reasoning_content']);
      if (reasoning.isNotEmpty) {
        onReasoningChunk(reasoning);
      }
      final String content = _extractDynamicText(delta['content']);
      if (content.isNotEmpty) {
        contentBuffer.write(content);
      }
    }

    final String finalContent = contentBuffer.toString().trim();
    if (finalContent.isEmpty) {
      throw StateError('AI 返回为空，请重试。');
    }
    return finalContent;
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
