import 'package:flutter/material.dart';

import '../controllers/alive_controller.dart';
import '../services/glm_chat_service.dart';
import '../theme/app_theme.dart';

class AiChatTestPage extends StatefulWidget {
  const AiChatTestPage({super.key, required this.controller});

  final AliveController controller;

  @override
  State<AiChatTestPage> createState() => _AiChatTestPageState();
}

class _AiChatTestPageState extends State<AiChatTestPage> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<GlmChatMessage> _messages = <GlmChatMessage>[];
  bool _sending = false;
  bool _enableThinking = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI 聊天测试（glm-5）')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Row(
              children: <Widget>[
                const Text(
                  'Thinking',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Switch(
                  value: _enableThinking,
                  onChanged: _sending
                      ? null
                      : (bool value) {
                          setState(() {
                            _enableThinking = value;
                          });
                        },
                ),
                Text(
                  _enableThinking ? '已开启' : '已关闭（仅最终答案）',
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Text(
                      '输入一句话开始测试模型。',
                      style: TextStyle(color: AppTheme.textMuted),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (BuildContext context, int index) {
                      final GlmChatMessage message = _messages[index];
                      final bool isUser = message.role == 'user';
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          decoration: BoxDecoration(
                            color: isUser
                                ? AppTheme.primary.withValues(alpha: 0.15)
                                : AppTheme.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppTheme.textMuted.withValues(alpha: 0.18),
                            ),
                          ),
                          child: Text(message.content),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(
                        hintText: '例如：帮我生成一段温暖的今日回忆文案',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: _sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('发送'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send() async {
    final String text = _inputController.text.trim();
    if (text.isEmpty) {
      return;
    }
    if (!widget.controller.hasGlmApiKey) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先在设置中填写 GLM API Key。')),
      );
      return;
    }

    setState(() {
      _sending = true;
      _messages.add(GlmChatMessage(role: 'user', content: text));
      _inputController.clear();
    });
    _scrollToBottom();

    try {
      final List<GlmChatMessage> history = _messages
          .where((GlmChatMessage item) => item.role != 'system')
          .take(_messages.length - 1)
          .toList();
      final String reply = await widget.controller.sendAiChatMessage(
        userPrompt: text,
        history: history,
        enableThinking: _enableThinking,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _messages.add(GlmChatMessage(role: 'assistant', content: reply));
      });
      _scrollToBottom();
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('发送失败：$error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _sending = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }
}
