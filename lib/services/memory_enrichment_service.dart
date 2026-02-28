import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/memory_event.dart';

class MemoryEnrichmentContext {
  const MemoryEnrichmentContext({
    required this.title,
    required this.locationName,
    required this.startAt,
    required this.endAt,
    required this.existingNote,
  });

  final String title;
  final String locationName;
  final DateTime startAt;
  final DateTime endAt;
  final String existingNote;
}

abstract class MemoryEnrichmentGateway {
  Future<String> enrichFromImage({
    required String apiKey,
    required bool enableThinking,
    required Uint8List imageBytes,
    required MemoryEnrichmentContext context,
  });
}

class MemoryEnrichmentService {
  const MemoryEnrichmentService({required MemoryEnrichmentGateway gateway})
      : _gateway = gateway;

  final MemoryEnrichmentGateway _gateway;

  Future<String> enrichMemoryEvent({
    required String apiKey,
    required bool enableThinking,
    required Uint8List imageBytes,
    required MemoryEvent event,
    required String existingNote,
  }) {
    return _gateway.enrichFromImage(
      apiKey: apiKey,
      enableThinking: enableThinking,
      imageBytes: imageBytes,
      context: MemoryEnrichmentContext(
        title: event.title,
        locationName: event.locationName,
        startAt: event.startAt,
        endAt: event.endAt,
        existingNote: existingNote,
      ),
    );
  }
}

class GlmDirectVisionGateway implements MemoryEnrichmentGateway {
  GlmDirectVisionGateway({
    String endpoint =
        'https://open.bigmodel.cn/api/coding/paas/v4/chat/completions',
    String model = 'glm-4.6v',
  })  : _endpoint = endpoint,
        _model = model;

  final String _endpoint;
  final String _model;

  @override
  Future<String> enrichFromImage({
    required String apiKey,
    required bool enableThinking,
    required Uint8List imageBytes,
    required MemoryEnrichmentContext context,
  }) async {
    final String key = apiKey.trim();
    if (key.isEmpty) {
      throw StateError('未配置 GLM API Key。');
    }

    final String imageBase64 = base64Encode(imageBytes);
    final Uri uri = Uri.parse(_endpoint);
    final HttpClient httpClient = HttpClient();
    try {
      final HttpClientRequest request = await httpClient.postUrl(uri);
      request.headers.set(
          HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $key');

      final String prompt = _buildPrompt(context);
      final Map<String, dynamic> payload = <String, dynamic>{
        'model': _model,
        'temperature': 0.7,
        'max_tokens': 420,
        'thinking': <String, dynamic>{
          'type': enableThinking ? 'enabled' : 'disabled',
        },
        'messages': <Map<String, dynamic>>[
          <String, dynamic>{
            'role': 'system',
            'content': '你是回忆写作助手。输出必须是中文，语气真实、具体、温暖，不要夸张。'
          },
          <String, dynamic>{
            'role': 'user',
            'content': <Map<String, dynamic>>[
              <String, dynamic>{'type': 'text', 'text': prompt},
              <String, dynamic>{
                'type': 'image_url',
                'image_url': <String, dynamic>{
                  'url': 'data:image/jpeg;base64,$imageBase64'
                }
              },
            ],
          },
        ],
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

    final String reasoning = _extractDynamicText(message?['reasoning_content']);
    if (reasoning.isNotEmpty) {
      return reasoning;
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

  String _buildPrompt(MemoryEnrichmentContext context) {
    final String dateText =
        '${context.startAt.year}-${context.startAt.month.toString().padLeft(2, '0')}-${context.startAt.day.toString().padLeft(2, '0')}';
    return '''
请基于这张照片，帮我补全一段「回忆卡」内容。

已知信息：
- 标题：${context.title}
- 地点：${context.locationName}
- 日期：$dateText
- 当前笔记：${context.existingNote.isEmpty ? '（空）' : context.existingNote}

输出要求：
1. 生成 120~220 字中文回忆文案，分 2~3 段。
2. 描述要具体，优先写看得到的细节（天气、光线、人物动作、物体状态）。
3. 结尾补一句“当下感受”。
4. 不要编造明确不存在的人名/店名/价格。
5. 直接输出正文，不要标题、不要解释。
''';
  }
}
