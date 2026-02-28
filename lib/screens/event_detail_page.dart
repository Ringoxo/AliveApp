import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';

import '../controllers/alive_controller.dart';
import '../models/memory_event.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/app_icons.dart';

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({
    super.key,
    required this.controller,
    required this.event,
  });

  final AliveController controller;
  final MemoryEvent event;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late CardMode _mode;
  List<GuidePlanItem> _planItems = <GuidePlanItem>[];
  bool _isSaving = false;
  bool _isGeneratingAi = false;
  bool _enableAiThinking = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _noteController = TextEditingController(text: widget.event.note);
    _mode = widget.event.cardMode;
    _planItems = List<GuidePlanItem>.from(widget.event.planItems);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MemoryEvent current =
        widget.controller.eventById(widget.event.id) ?? widget.event;
    _mode = current.cardMode;
    _planItems = List<GuidePlanItem>.from(current.planItems);

    return Scaffold(
      appBar: AppBar(
        title: const Text('事件详情'),
        actions: <Widget>[
          IconButton(
            onPressed: _isSaving ? null : _save,
            icon: const CheckIcon(color: AppTheme.primary, size: 22),
            tooltip: '保存',
          ),
        ],
      ),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _StatusBanner(
            availability: current.availability,
            isOffline: widget.controller.isOffline,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: '事件标题',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceVariant.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _ModeButton(
                    selected: _mode == CardMode.guide,
                    label: '攻略卡模式',
                    icon: GuideIcon(
                      color: _mode == CardMode.guide
                          ? AppTheme.guideCardColor
                          : AppTheme.textMuted,
                      size: 20,
                    ),
                    onTap: () => _switchMode(CardMode.guide),
                  ),
                ),
                Expanded(
                  child: _ModeButton(
                    selected: _mode == CardMode.memory,
                    label: '回忆卡模式',
                    icon: MemoryIcon(
                      color: _mode == CardMode.memory
                          ? AppTheme.memoryCardColor
                          : AppTheme.textMuted,
                      size: 20,
                    ),
                    onTap: () => _switchMode(CardMode.memory),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${formatDateRange(current.startAt, current.endAt)} · ${current.locationName}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          Text(
            '本事件共 ${current.photoCount} 张照片',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (current.assetIds.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            _MemoryPhotoPreviewSection(assetIds: current.assetIds),
          ],
          const SizedBox(height: 16),
          if (_mode == CardMode.memory)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: _noteController,
                  maxLines: 8,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: '游记 / 日记',
                    alignLabelWithHint: true,
                    hintText: '记录你想记住的片刻、心情和细节。',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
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
                      value: _enableAiThinking,
                      onChanged: _isGeneratingAi
                          ? null
                          : (bool value) {
                              setState(() {
                                _enableAiThinking = value;
                              });
                            },
                    ),
                    Text(
                      _enableAiThinking ? '已开启' : '已关闭（仅最终答案）',
                      style: const TextStyle(color: AppTheme.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed:
                      _isGeneratingAi ? null : () => _generateAiNote(current),
                  icon: _isGeneratingAi
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(_isGeneratingAi ? 'AI 正在补全...' : 'AI 读图补全回忆'),
                ),
              ],
            )
          else
            _GuidePlanEditor(
              items: _planItems,
              onToggleDone: (String itemId, bool done) async {
                final List<GuidePlanItem> next =
                    _planItems.map((GuidePlanItem item) {
                  if (item.id != itemId) {
                    return item;
                  }
                  return item.copyWith(isCompleted: done);
                }).toList();
                await widget.controller.updateEvent(
                  current.id,
                  planItems: next,
                );
                if (mounted) {
                  setState(() {
                    _planItems = next;
                  });
                }
              },
              onAddItem: () => _addGuideItem(current.id),
              onEditItem: (GuidePlanItem item) =>
                  _editGuideItem(current.id, item),
              onAddPhotoNote: (GuidePlanItem item) =>
                  _addPhotoNoteToGuideItem(current.id, item),
            ),
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('收藏这个事件'),
            value: current.isFavorite,
            onChanged: (bool value) async {
              await widget.controller
                  .updateEvent(current.id, isFavorite: value);
              if (mounted) {
                setState(() {});
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
    });
    await widget.controller.updateEvent(
      widget.event.id,
      title: _titleController.text.trim(),
      note: _noteController.text.trim(),
      cardMode: _mode,
      planItems: _planItems,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSaving = false;
    });
    Navigator.of(context).pop();
  }

  Future<void> _switchMode(CardMode nextMode) async {
    if (_mode == nextMode) {
      return;
    }
    setState(() {
      _mode = nextMode;
    });
    await widget.controller.updateEvent(
      widget.event.id,
      cardMode: nextMode,
    );
  }

  Future<void> _generateAiNote(MemoryEvent event) async {
    if (event.assetIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前事件没有可用于 AI 读图的照片。')),
      );
      return;
    }

    setState(() {
      _isGeneratingAi = true;
    });

    try {
      final Uint8List? imageBytes = await _loadFirstAssetImage(event.assetIds);
      if (imageBytes == null) {
        throw StateError('未读取到可分析的照片。');
      }

      final String generated =
          await widget.controller.generateMemoryNoteFromImage(
        event: event,
        imageBytes: imageBytes,
        existingNote: _noteController.text.trim(),
        enableThinking: _enableAiThinking,
      );

      if (!mounted) {
        return;
      }
      setState(() {
        _noteController.text = generated;
        _noteController.selection = TextSelection.collapsed(
          offset: _noteController.text.length,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI 已生成回忆文案，可继续手动调整。')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI 生成失败：$error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingAi = false;
        });
      }
    }
  }

  Future<Uint8List?> _loadFirstAssetImage(List<String> assetIds) async {
    for (final String id in assetIds) {
      final AssetEntity? asset = await AssetEntity.fromId(id);
      if (asset == null) {
        continue;
      }
      final Uint8List? data =
          await asset.thumbnailDataWithSize(const ThumbnailSize(1280, 1280));
      if (data != null && data.isNotEmpty) {
        return data;
      }
    }
    return null;
  }

  Future<void> _addGuideItem(String eventId) async {
    final TextEditingController titleController = TextEditingController();
    String category = '景点';
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('新增攻略计划'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: '计划标题'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: '分类'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: '景点', child: Text('景点')),
                  DropdownMenuItem<String>(value: '美食', child: Text('美食')),
                  DropdownMenuItem<String>(value: '体验', child: Text('体验')),
                ],
                onChanged: (String? value) {
                  if (value != null) {
                    category = value;
                  }
                },
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                final String title = titleController.text.trim();
                if (title.isEmpty) {
                  return;
                }
                final GuidePlanItem item = GuidePlanItem(
                  id: 'plan-${DateTime.now().microsecondsSinceEpoch}',
                  title: title,
                  category: category,
                );
                final List<GuidePlanItem> next = <GuidePlanItem>[
                  ..._planItems,
                  item
                ];
                await widget.controller.updateEvent(eventId, planItems: next);
                if (!mounted) {
                  return;
                }
                setState(() {
                  _planItems = next;
                });
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('添加'),
            ),
          ],
        );
      },
    );
    titleController.dispose();
  }

  Future<void> _editGuideItem(String eventId, GuidePlanItem item) async {
    final TextEditingController titleController =
        TextEditingController(text: item.title);
    final TextEditingController noteController =
        TextEditingController(text: item.note);
    String category = item.category;
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('编辑攻略计划'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: '计划标题'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: '分类'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem<String>(value: '景点', child: Text('景点')),
                  DropdownMenuItem<String>(value: '美食', child: Text('美食')),
                  DropdownMenuItem<String>(value: '体验', child: Text('体验')),
                ],
                onChanged: (String? value) {
                  if (value != null) {
                    category = value;
                  }
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: '备注文字',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                final List<GuidePlanItem> next =
                    _planItems.map((GuidePlanItem currentItem) {
                  if (currentItem.id != item.id) {
                    return currentItem;
                  }
                  return currentItem.copyWith(
                    title: titleController.text.trim(),
                    category: category,
                    note: noteController.text.trim(),
                  );
                }).toList();
                await widget.controller.updateEvent(eventId, planItems: next);
                if (!mounted) {
                  return;
                }
                setState(() {
                  _planItems = next;
                });
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    titleController.dispose();
    noteController.dispose();
  }

  Future<void> _addPhotoNoteToGuideItem(
      String eventId, GuidePlanItem item) async {
    final TextEditingController controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('添加照片说明'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: '照片说明',
              hintText: '例如：东方明珠夜景、蟹黄小笼…',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () async {
                final String text = controller.text.trim();
                if (text.isEmpty) {
                  return;
                }
                final List<GuidePlanItem> next =
                    _planItems.map((GuidePlanItem currentItem) {
                  if (currentItem.id != item.id) {
                    return currentItem;
                  }
                  return currentItem.copyWith(
                    photoNotes: <String>[...currentItem.photoNotes, text],
                  );
                }).toList();
                await widget.controller.updateEvent(eventId, planItems: next);
                if (!mounted) {
                  return;
                }
                setState(() {
                  _planItems = next;
                });
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('添加'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.selected,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppTheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          border: selected
              ? Border.all(color: AppTheme.textMuted.withValues(alpha: 0.28))
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            icon,
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color:
                      selected ? AppTheme.textPrimary : AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuidePlanEditor extends StatelessWidget {
  const _GuidePlanEditor({
    required this.items,
    required this.onToggleDone,
    required this.onAddItem,
    required this.onEditItem,
    required this.onAddPhotoNote,
  });

  final List<GuidePlanItem> items;
  final Future<void> Function(String itemId, bool done) onToggleDone;
  final Future<void> Function() onAddItem;
  final Future<void> Function(GuidePlanItem item) onEditItem;
  final Future<void> Function(GuidePlanItem item) onAddPhotoNote;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            const Text('游玩攻略计划', style: TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            TextButton.icon(
              onPressed: onAddItem,
              icon: const Icon(Icons.add),
              label: const Text('添加计划'),
            ),
          ],
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('暂无攻略计划，先添加景点或美食安排吧。'),
          ),
        ...items.map((GuidePlanItem item) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Checkbox(
                        value: item.isCompleted,
                        onChanged: (bool? value) {
                          onToggleDone(item.id, value ?? false);
                        },
                      ),
                      Expanded(
                        child: Text(
                          item.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration: item.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      Chip(label: Text(item.category)),
                    ],
                  ),
                  if (item.note.trim().isNotEmpty)
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 12, right: 12, bottom: 6),
                      child: Text('备注：${item.note}'),
                    ),
                  if (item.photoNotes.isNotEmpty)
                    Padding(
                      padding:
                          const EdgeInsets.only(left: 12, right: 12, bottom: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: item.photoNotes
                            .map((String photo) =>
                                Chip(label: Text('照片：$photo')))
                            .toList(),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: <Widget>[
                        TextButton(
                          onPressed: () => onEditItem(item),
                          child: const Text('编辑文字'),
                        ),
                        TextButton(
                          onPressed: () => onAddPhotoNote(item),
                          child: const Text('添加照片'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _MemoryPhotoPreviewSection extends StatefulWidget {
  const _MemoryPhotoPreviewSection({required this.assetIds});

  final List<String> assetIds;

  @override
  State<_MemoryPhotoPreviewSection> createState() =>
      _MemoryPhotoPreviewSectionState();
}

class _MemoryPhotoPreviewSectionState
    extends State<_MemoryPhotoPreviewSection> {
  late Future<List<_AssetPreview>> _futurePreviews;

  @override
  void initState() {
    super.initState();
    _futurePreviews = _loadPreviews(widget.assetIds);
  }

  @override
  void didUpdateWidget(covariant _MemoryPhotoPreviewSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_idsHash(oldWidget.assetIds) != _idsHash(widget.assetIds)) {
      _futurePreviews = _loadPreviews(widget.assetIds);
    }
  }

  int _idsHash(List<String> ids) => Object.hashAll(ids);

  Future<List<_AssetPreview>> _loadPreviews(List<String> ids) async {
    final List<_AssetPreview> previews = <_AssetPreview>[];
    for (final String id in ids.take(18)) {
      final AssetEntity? asset = await AssetEntity.fromId(id);
      if (asset == null) {
        continue;
      }
      final Uint8List? bytes =
          await asset.thumbnailDataWithSize(const ThumbnailSize(360, 360));
      if (bytes == null) {
        continue;
      }
      previews.add(_AssetPreview(asset: asset, bytes: bytes));
    }
    return previews;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<_AssetPreview>>(
      future: _futurePreviews,
      builder: (BuildContext context, AsyncSnapshot<List<_AssetPreview>> snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(minHeight: 3),
          );
        }

        final List<_AssetPreview> previews = snap.data ?? <_AssetPreview>[];
        if (previews.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('照片预览', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: previews.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (BuildContext context, int index) {
                  final _AssetPreview preview = previews[index];
                  return GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (BuildContext context) =>
                            _PhotoPreviewViewerPage(
                          previews: previews,
                          initialIndex: index,
                        ),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.memory(
                        preview.bytes,
                        width: 92,
                        height: 92,
                        fit: BoxFit.cover,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PhotoPreviewViewerPage extends StatefulWidget {
  const _PhotoPreviewViewerPage({
    required this.previews,
    required this.initialIndex,
  });

  final List<_AssetPreview> previews;
  final int initialIndex;

  @override
  State<_PhotoPreviewViewerPage> createState() =>
      _PhotoPreviewViewerPageState();
}

class _PhotoPreviewViewerPageState extends State<_PhotoPreviewViewerPage> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('照片 ${_index + 1}/${widget.previews.length}'),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.previews.length,
        onPageChanged: (int value) {
          setState(() {
            _index = value;
          });
        },
        itemBuilder: (BuildContext context, int index) {
          return InteractiveViewer(
            minScale: 0.8,
            maxScale: 4,
            child: Center(
              child: Image.memory(
                widget.previews[index].bytes,
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AssetPreview {
  const _AssetPreview({required this.asset, required this.bytes});

  final AssetEntity asset;
  final Uint8List bytes;
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.availability,
    required this.isOffline,
  });

  final AssetAvailability availability;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    late final String text;
    late final Color color;

    switch (availability) {
      case AssetAvailability.local:
        text = '所有照片都可在当前设备查看。';
        color = Colors.green;
      case AssetAvailability.cloudOnly:
        text = isOffline ? '照片来自云相册，当前离线状态下暂不可查看。' : '照片来自云相册，可能按需加载。';
        color = Colors.orange;
      case AssetAvailability.missing:
        text = '原始照片已缺失，但你仍可编辑这段回忆文字。';
        color = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: color)),
    );
  }
}
