import 'package:flutter/material.dart';
import 'package:amap_map/amap_map.dart';
import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart' as pm;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:x_amap_base/x_amap_base.dart';

import 'controllers/alive_controller.dart';
import 'data/local_event_repository.dart';
import 'models/memory_event.dart';
import 'models/memories_query_models.dart';
import 'models/recommendation.dart';
import 'models/footprint_models.dart';
import 'screens/ai_chat_test_page.dart';
import 'screens/event_detail_page.dart';
import 'services/recommendation_service.dart';
import 'services/device_album_service.dart';
import 'services/glm_chat_service.dart';
import 'services/memory_enrichment_service.dart';
import 'services/track_recorder_service.dart';
import 'theme/app_theme.dart';
import 'utils/formatters.dart';
import 'widgets/app_icons.dart';
import 'widgets/event_card.dart';
import 'widgets/recommendation_banner.dart';

const String _amapAndroidKey = String.fromEnvironment('ALIVE_AMAP_ANDROID_KEY');
const String _amapIosKey = String.fromEnvironment('ALIVE_AMAP_IOS_KEY');
const String _glmApiKey = String.fromEnvironment('ALIVE_GLM_API_KEY');
const String _debugFallbackAmapAndroidKey = '9a740b78839488ee35248a49326c8fea';
const String _debugFallbackAmapIosKey = 'd00fa41be119e702096b6786ac6faac4';

String get _resolvedAmapAndroidKey => _amapAndroidKey.isNotEmpty
    ? _amapAndroidKey
    : (kDebugMode ? _debugFallbackAmapAndroidKey : '');
String get _resolvedAmapIosKey => _amapIosKey.isNotEmpty
    ? _amapIosKey
    : (kDebugMode ? _debugFallbackAmapIosKey : '');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final AliveController controller = AliveController(
    LocalEventRepository(prefs),
    RecommendationService(),
    TrackRecorderService(),
    DeviceAlbumService(),
    initialGlmApiKey: _glmApiKey,
    memoryEnrichmentService: MemoryEnrichmentService(
      gateway: GlmDirectVisionGateway(),
    ),
    glmChatService: GlmChatService(
      gateway: GlmDirectChatGateway(),
    ),
  );
  final Future<void> initializeFuture = controller.initialize();
  runApp(
    AliveBootstrapApp(
      controller: controller,
      initializeFuture: initializeFuture,
    ),
  );
}

class AliveBootstrapApp extends StatelessWidget {
  const AliveBootstrapApp({
    super.key,
    required this.controller,
    required this.initializeFuture,
  });

  final AliveController controller;
  final Future<void> initializeFuture;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: initializeFuture,
      builder: (BuildContext context, AsyncSnapshot<void> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Alive',
            theme: AppTheme.buildTheme(),
            home: const _AppLoadingPage(),
          );
        }
        return AliveApp(controller: controller);
      },
    );
  }
}

class _AppLoadingPage extends StatelessWidget {
  const _AppLoadingPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.asset(
            'assets/alive_loading_banner.png',
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Colors.white.withValues(alpha: 0.08),
                  AppTheme.background.withValues(alpha: 0.55),
                  AppTheme.background.withValues(alpha: 0.9),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Text(
                      'Alive 正在整理你的回忆',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '马上就好，准备进入你的今日足迹',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: const LinearProgressIndicator(minHeight: 5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AliveApp extends StatelessWidget {
  const AliveApp({super.key, required this.controller});

  final AliveController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Alive',
          theme: AppTheme.buildTheme(),
          scrollBehavior: const _AliveScrollBehavior(),
          builder: (BuildContext context, Widget? child) {
            return _KeyboardDismissShell(
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: HomeShell(controller: controller),
        );
      },
    );
  }
}

class _AliveScrollBehavior extends MaterialScrollBehavior {
  const _AliveScrollBehavior();

  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
      BuildContext context) {
    return ScrollViewKeyboardDismissBehavior.onDrag;
  }
}

class _KeyboardDismissShell extends StatelessWidget {
  const _KeyboardDismissShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Stack(
        children: <Widget>[
          child,
          if (keyboardOpen)
            Positioned(
              right: 16,
              bottom: 20,
              child: FloatingActionButton.small(
                heroTag: 'global-keyboard-dismiss',
                onPressed: () => FocusManager.instance.primaryFocus?.unfocus(),
                child: const Icon(Icons.keyboard_hide_rounded),
              ),
            ),
        ],
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AliveController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = <Widget>[
      MemoriesPage(controller: widget.controller),
      FootprintPage(controller: widget.controller),
      TimelinePage(events: widget.controller.events),
      FavoritesPage(controller: widget.controller),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alive'),
        actions: <Widget>[
          IconButton(
            icon: const SettingsIcon(color: AppTheme.textSecondary),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: _BottomBarWithCreate(
        currentIndex: _currentIndex,
        onTabSelected: (int index) {
          setState(() {
            _currentIndex = index;
          });
        },
        onCreatePressed: () => _openCreateCardSheet(context),
      ),
    );
  }

  Future<void> _openCreateCardSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _CreateOptionTile(
                  icon:
                      const GuideIcon(color: AppTheme.guideCardColor, size: 28),
                  title: '新建攻略卡',
                  subtitle: '用于规划景点、美食与行程清单',
                  onTap: () async {
                    final MemoryEvent created =
                        await widget.controller.createGuideEvent();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                    if (mounted) {
                      setState(() {
                        _currentIndex = 0;
                      });
                      await _openCreatedEvent(created);
                    }
                  },
                ),
                const SizedBox(height: 8),
                _CreateOptionTile(
                  icon: const MemoryIcon(
                      color: AppTheme.memoryCardColor, size: 28),
                  title: '新建回忆卡',
                  subtitle: '用于记录旅行回忆与照片故事',
                  onTap: () async {
                    final MemoryEvent created =
                        await widget.controller.createMemoryEvent();
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                    if (mounted) {
                      setState(() {
                        _currentIndex = 0;
                      });
                      await _openCreatedEvent(created);
                    }
                  },
                ),
                const SizedBox(height: 8),
                _CreateOptionTile(
                  icon: const MapIcon(color: AppTheme.accentApricot, size: 28),
                  title: '从足迹创建',
                  subtitle: '按城市和时间筛选后选照片创建',
                  onTap: () {
                    Navigator.of(context).pop();
                    if (mounted) {
                      setState(() {
                        _currentIndex = 1;
                      });
                    }
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('已切换到足迹页，请按城市或时间筛选后创建。')),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openCreatedEvent(MemoryEvent event) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => EventDetailPage(
          controller: widget.controller,
          event: event,
        ),
      ),
    );
  }

  Future<void> _openSettings(BuildContext context) async {
    final TextEditingController apiKeyController = TextEditingController();
    bool obscure = true;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter modalSetState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  SwitchListTile(
                    title: const Text('模拟离线模式'),
                    subtitle: const Text('用于验证云相册兼容状态。'),
                    value: widget.controller.isOffline,
                    onChanged: (bool value) {
                      widget.controller.setOffline(value);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('仅推荐本地可查看事件'),
                    subtitle: const Text('避免提示仅云端可访问的事件。'),
                    value: widget.controller.recommendLocalOnly,
                    onChanged: (bool value) {
                      widget.controller.setRecommendLocalOnly(value);
                    },
                  ),
                  SwitchListTile(
                    title: const Text('显示 AI 功能'),
                    subtitle: const Text('关闭后将隐藏 AI 入口（回忆补全、聊天测试等）。'),
                    value: widget.controller.aiFeaturesVisible,
                    onChanged: (bool value) {
                      widget.controller.setAiVisible(value);
                      modalSetState(() {});
                    },
                  ),
                  SwitchListTile(
                    title: const Text('AI Thinking 模式'),
                    subtitle: const Text('开启后会显示思考过程流，最终仅使用答案内容。'),
                    value: widget.controller.aiThinkingEnabled,
                    onChanged: widget.controller.aiFeaturesVisible
                        ? (bool value) {
                            widget.controller.setAiThinkingEnabled(value);
                            modalSetState(() {});
                          }
                        : null,
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: apiKeyController,
                    obscureText: obscure,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'GLM API Key',
                      hintText: widget.controller.glmApiKeyMasked,
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        onPressed: () {
                          modalSetState(() {
                            obscure = !obscure;
                          });
                        },
                        icon: Icon(
                          obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: widget.controller.aiFeaturesVisible
                          ? () {
                              Navigator.of(context).pop();
                              Navigator.of(this.context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AiChatTestPage(
                                      controller: widget.controller),
                                ),
                              );
                            }
                          : null,
                      child: const Text('打开 AI 聊天测试页'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonal(
                      onPressed: () async {
                        final ScaffoldMessengerState messenger =
                            ScaffoldMessenger.of(this.context);
                        await widget.controller
                            .setGlmApiKey(apiKeyController.text);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(widget.controller.hasGlmApiKey
                                ? '已保存 GLM API Key。'
                                : '已清空 GLM API Key。'),
                          ),
                        );
                      },
                      child: const Text('保存 AI Key'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Alive 本地优先：无需登录，不上传云端。',
                    style:
                        TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
    apiKeyController.dispose();
  }
}

class _BottomBarWithCreate extends StatelessWidget {
  const _BottomBarWithCreate({
    required this.currentIndex,
    required this.onTabSelected,
    required this.onCreatePressed,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onCreatePressed;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: AppTheme.textMuted.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _BottomNavItem(
                iconBuilder: (Color color, double size) => MemoryIcon(
                  color: color,
                  size: size,
                ),
                label: '回忆',
                selected: currentIndex == 0,
                onTap: () => onTabSelected(0),
              ),
            ),
            Expanded(
              child: _BottomNavItem(
                iconBuilder: (Color color, double size) => FootprintIcon(
                  color: color,
                  size: size,
                ),
                label: '足迹',
                selected: currentIndex == 1,
                onTap: () => onTabSelected(1),
              ),
            ),
            Container(
              width: 56,
              height: 56,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: const BoxDecoration(
                color: AppTheme.primary,
                shape: BoxShape.circle,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onCreatePressed,
                  child: const Center(
                    child: AddIcon(color: AppTheme.surface, size: 28),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _BottomNavItem(
                iconBuilder: (Color color, double size) => TimelineIcon(
                  color: color,
                  size: size,
                ),
                label: '时间线',
                selected: currentIndex == 2,
                onTap: () => onTabSelected(2),
              ),
            ),
            Expanded(
              child: _BottomNavItem(
                iconBuilder: (Color color, double size) => FavoriteIcon(
                  color: color,
                  size: size,
                  filled: currentIndex == 3,
                ),
                label: '收藏',
                selected: currentIndex == 3,
                onTap: () => onTabSelected(3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.iconBuilder,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget Function(Color color, double size) iconBuilder;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color fg = selected ? AppTheme.primary : AppTheme.textMuted;
    return AnimatedSlide(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      offset: selected ? const Offset(0, -0.06) : Offset.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.primaryLight.withValues(alpha: 0.5)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                iconBuilder(fg, 22),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: fg,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateOptionTile extends StatelessWidget {
  const _CreateOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceVariant.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            border: Border.all(
              color: AppTheme.textMuted.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Center(child: icon),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const ArrowRightIcon(color: AppTheme.textMuted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.selectedColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;
  final Color? selectedColor;

  @override
  Widget build(BuildContext context) {
    final Color bgColor = selected
        ? (selectedColor ?? AppTheme.primary).withValues(alpha: 0.15)
        : AppTheme.surfaceVariant.withValues(alpha: 0.5);
    final Color fgColor =
        selected ? (selectedColor ?? AppTheme.primary) : AppTheme.textSecondary;

    return GestureDetector(
      onTap: onSelected,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusRound),
          border: selected
              ? Border.all(color: fgColor.withValues(alpha: 0.3), width: 1)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: fgColor,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceVariant.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppTheme.radiusRound),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SortIcon(color: AppTheme.textMuted, size: 16),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SortOption extends StatelessWidget {
  const _SortOption({
    required this.label,
    required this.value,
    required this.selected,
  });

  final String label;
  final CardSortType value;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(value),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryLight.withValues(alpha: 0.3) : null,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        ),
        child: Row(
          children: <Widget>[
            if (selected)
              CheckIcon(color: AppTheme.primary, size: 20)
            else
              const SizedBox(width: 20),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: selected ? AppTheme.primary : AppTheme.textPrimary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MemoriesPage extends StatefulWidget {
  const MemoriesPage({super.key, required this.controller});

  final AliveController controller;

  @override
  State<MemoriesPage> createState() => _MemoriesPageState();
}

class _MemoriesPageState extends State<MemoriesPage> {
  final TextEditingController _searchController = TextEditingController();
  CardTypeFilter _filter = CardTypeFilter.all;
  CardSortType _sort = CardSortType.newest;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.controller.memoriesSearchKeyword;
    _filter = widget.controller.memoriesCardTypeFilter;
    _sort = widget.controller.memoriesSortType;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AliveController controller = widget.controller;
    final String keyword = _searchController.text.trim().toLowerCase();
    final List<MemoryEvent> events =
        controller.events.where((MemoryEvent event) {
      final bool matchesFilter = switch (_filter) {
        CardTypeFilter.all => true,
        CardTypeFilter.guide => event.cardMode == CardMode.guide,
        CardTypeFilter.memory => event.cardMode == CardMode.memory,
      };
      final bool matchesSearch = keyword.isEmpty ||
          event.title.toLowerCase().contains(keyword) ||
          event.locationName.toLowerCase().contains(keyword) ||
          event.note.toLowerCase().contains(keyword);
      return matchesFilter && matchesSearch;
    }).toList();

    switch (_sort) {
      case CardSortType.newest:
        events.sort(
            (MemoryEvent a, MemoryEvent b) => b.startAt.compareTo(a.startAt));
      case CardSortType.oldest:
        events.sort(
            (MemoryEvent a, MemoryEvent b) => a.startAt.compareTo(b.startAt));
      case CardSortType.title:
        events
            .sort((MemoryEvent a, MemoryEvent b) => a.title.compareTo(b.title));
    }

    final Recommendation? topRecommendation = controller.recommendations.isEmpty
        ? null
        : controller.recommendations.first;

    final MemoryEvent? topEvent = topRecommendation == null
        ? null
        : controller.eventById(topRecommendation.eventId);

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppTheme.textMuted.withValues(alpha: 0.24),
                width: 1,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppTheme.textMuted.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                const SizedBox(width: 16),
                const SearchIcon(color: AppTheme.primary, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: '搜索卡片标题、地点、内容',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 16, horizontal: 2),
                    ),
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppTheme.textPrimary,
                    ),
                    onChanged: (String value) {
                      widget.controller.setMemoriesSearchKeyword(value);
                      setState(() {});
                    },
                  ),
                ),
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    onPressed: () {
                      _searchController.clear();
                      widget.controller.setMemoriesSearchKeyword('');
                      setState(() {});
                    },
                    icon: const CloseIcon(color: AppTheme.textMuted, size: 18),
                  )
                else
                  const SizedBox(width: 14),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _FilterChip(
                label: '全部卡片',
                selected: _filter == CardTypeFilter.all,
                onSelected: () {
                  setState(() => _filter = CardTypeFilter.all);
                  widget.controller.setMemoriesCardTypeFilter(_filter);
                },
              ),
              _FilterChip(
                label: '攻略卡',
                selected: _filter == CardTypeFilter.guide,
                selectedColor: AppTheme.guideCardColor,
                onSelected: () {
                  setState(() => _filter = CardTypeFilter.guide);
                  widget.controller.setMemoriesCardTypeFilter(_filter);
                },
              ),
              _FilterChip(
                label: '回忆卡',
                selected: _filter == CardTypeFilter.memory,
                selectedColor: AppTheme.memoryCardColor,
                onSelected: () {
                  setState(() => _filter = CardTypeFilter.memory);
                  widget.controller.setMemoriesCardTypeFilter(_filter);
                },
              ),
              _SortChip(
                label: _sortLabel(_sort),
                onTap: () async {
                  final CardSortType? result =
                      await showModalBottomSheet<CardSortType>(
                    context: context,
                    builder: (BuildContext context) {
                      return SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Text(
                                '排序方式',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ...<Widget>[
                                _SortOption(
                                  label: '按时间：最新优先',
                                  value: CardSortType.newest,
                                  selected: _sort == CardSortType.newest,
                                ),
                                _SortOption(
                                  label: '按时间：最早优先',
                                  value: CardSortType.oldest,
                                  selected: _sort == CardSortType.oldest,
                                ),
                                _SortOption(
                                  label: '按标题：A-Z',
                                  value: CardSortType.title,
                                  selected: _sort == CardSortType.title,
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                  if (result != null) {
                    setState(() => _sort = result);
                    widget.controller.setMemoriesSortType(_sort);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (topRecommendation != null && topEvent != null)
          RecommendationBanner(
            recommendation: topRecommendation,
            event: topEvent,
            onTap: () => _openEvent(context, topEvent),
          ),
        if (events.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('没有符合条件的卡片，试试调整筛选或搜索词。')),
          ),
        for (final MemoryEvent event in events)
          Dismissible(
            key: ValueKey<String>(event.id),
            direction: DismissDirection.endToStart,
            background: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: const Icon(Icons.delete_outline_rounded,
                  color: Colors.red, size: 22),
            ),
            confirmDismiss: (_) => _confirmDeleteEvent(context, event),
            onDismissed: (_) async {
              await widget.controller.deleteEvent(event.id);
              if (!context.mounted) {
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('已删除「${event.title}」')),
              );
            },
            child: EventCard(
              event: event,
              onTap: () => _openEvent(context, event),
            ),
          ),
      ],
    );
  }

  Future<bool?> _confirmDeleteEvent(BuildContext context, MemoryEvent event) {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('删除卡片'),
          content: Text('确定删除「${event.title}」吗？此操作不可撤销。'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('删除'),
            ),
          ],
        );
      },
    );
  }

  String _sortLabel(CardSortType sort) {
    switch (sort) {
      case CardSortType.newest:
        return '最新优先';
      case CardSortType.oldest:
        return '最早优先';
      case CardSortType.title:
        return '标题排序';
    }
  }

  Future<void> _openEvent(BuildContext context, MemoryEvent event) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => EventDetailPage(
          controller: widget.controller,
          event: event,
        ),
      ),
    );
  }
}

class FootprintPage extends StatefulWidget {
  const FootprintPage({super.key, required this.controller});

  final AliveController controller;

  @override
  State<FootprintPage> createState() => _FootprintPageState();
}

class _FootprintPageState extends State<FootprintPage> {
  static bool _privacyConfigured = false;
  static bool _amapInitialized = false;

  @override
  Widget build(BuildContext context) {
    final AliveController controller = widget.controller;
    final List<CityFootprintSummary> cities = controller.cityFootprints;
    final TrackSession? activeTrack = controller.activeTrackSession;

    _ensureAmapBootstrap(context);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        _buildMapCard(controller),
        const SizedBox(height: 12),
        _buildTrackBanner(controller, activeTrack),
        const SizedBox(height: 12),
        _buildTimeFilters(controller),
        const SizedBox(height: 12),
        _buildCitySection(context, controller, cities),
        const SizedBox(height: 12),
        _buildTrackSessionSection(context, controller),
      ],
    );
  }

  void _ensureAmapBootstrap(BuildContext context) {
    if (!_privacyConfigured) {
      AMapInitializer.updatePrivacyAgree(
        const AMapPrivacyStatement(
          hasContains: true,
          hasShow: true,
          hasAgree: true,
        ),
      );
      _privacyConfigured = true;
    }

    if (_amapInitialized) {
      return;
    }
    if (_resolvedAmapAndroidKey.isEmpty && _resolvedAmapIosKey.isEmpty) {
      return;
    }
    AMapInitializer.init(
      context,
      apiKey: AMapApiKey(
        androidKey: _resolvedAmapAndroidKey,
        iosKey: _resolvedAmapIosKey,
      ),
    );
    _amapInitialized = true;
  }

  Widget _buildMapCard(AliveController controller) {
    if (!_amapInitialized) {
      return Container(
        height: 220,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFE6EEF4),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('高德地图未配置', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 8),
            Text('请在启动时注入 ALIVE_AMAP_ANDROID_KEY 与 ALIVE_AMAP_IOS_KEY。'),
            SizedBox(height: 6),
            Text('配置后将展示城市足迹点、回忆点位与路径线。'),
          ],
        ),
      );
    }

    final List<MemoryEvent> markerEvents = controller.filteredFootprintEvents
        .where((MemoryEvent event) =>
            event.centerLat != null && event.centerLng != null)
        .take(80)
        .toList();
    final Set<Marker> markers = _buildMarkers(markerEvents);
    final Set<Polyline> polylines = _buildPolylines(controller);
    final CameraPosition initialCamera =
        _buildInitialCameraPosition(controller);

    return Container(
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          AMapWidget(
            initialCameraPosition: initialCamera,
            markers: markers,
            polylines: polylines,
          ),
          Positioned(
            top: 10,
            right: 10,
            child: FilledButton.tonal(
              onPressed: () => _openFullScreenMap(
                context,
                initialCamera,
                markerEvents,
                polylines,
              ),
              child: const Text('全屏查看'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFullScreenMap(
    BuildContext context,
    CameraPosition initialCamera,
    List<MemoryEvent> markerEvents,
    Set<Polyline> polylines,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => _FullScreenMapPage(
          initialCamera: initialCamera,
          markerEvents: markerEvents,
          polylines: polylines,
          onEventTap: (MemoryEvent event) => _showMarkerEventPhotos(event),
        ),
      ),
    );
  }

  CameraPosition _buildInitialCameraPosition(AliveController controller) {
    for (final MemoryEvent event in controller.filteredFootprintEvents) {
      if (event.centerLat != null && event.centerLng != null) {
        return CameraPosition(
          target: LatLng(event.centerLat!, event.centerLng!),
          zoom: 9,
        );
      }
    }
    for (final TrackSession session in controller.trackSessions) {
      if (session.points.isNotEmpty) {
        final TrackPoint first = session.points.first;
        return CameraPosition(
          target: LatLng(first.lat, first.lng),
          zoom: 11,
        );
      }
    }
    return const CameraPosition(target: LatLng(31.2304, 121.4737), zoom: 8);
  }

  Set<Marker> _buildMarkers(List<MemoryEvent> events) {
    return events
        .map(
          (MemoryEvent event) => Marker(
            position: LatLng(event.centerLat!, event.centerLng!),
            infoWindow: InfoWindow(
              title: event.title,
              snippet: '${event.photoCount} 张 · ${event.locationName}',
            ),
            onTap: (_) => _showMarkerEventPhotos(event),
          ),
        )
        .toSet();
  }

  Future<void> _showMarkerEventPhotos(MemoryEvent event) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext bottomContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(event.title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('${event.locationName} · ${event.photoCount} 张照片'),
                const SizedBox(height: 12),
                if (event.assetIds.isNotEmpty)
                  _AssetThumbPreviewStrip(assetIds: event.assetIds)
                else
                  const Text('该点位暂无可预览照片。'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      Navigator.of(bottomContext).pop();
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) => EventDetailPage(
                            controller: widget.controller,
                            event: event,
                          ),
                        ),
                      );
                    },
                    child: const Text('查看事件详情'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Set<Polyline> _buildPolylines(AliveController controller) {
    final Set<Polyline> lines = <Polyline>{};
    for (final TrackSession session in controller.trackSessions) {
      if (session.points.length < 2) {
        continue;
      }
      final List<LatLng> points = session.points
          .map((TrackPoint point) => LatLng(point.lat, point.lng))
          .toList();
      lines.add(
        Polyline(
          points: points,
          width: 8,
          color: const Color(0xFF3D7BEA),
        ),
      );
    }
    return lines;
  }

  Widget _buildTrackBanner(
      AliveController controller, TrackSession? activeTrack) {
    final bool recording = controller.isTrackRecording;
    final int points = activeTrack?.points.length ?? 0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: recording
            ? Colors.green.withValues(alpha: 0.12)
            : Colors.grey.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(recording
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              recording ? '足迹记录中 · 已采样 $points 个点位' : '足迹记录未开启（手动开启）',
            ),
          ),
          FilledButton(
            onPressed: () async {
              if (recording) {
                await controller.stopTrackRecording();
                if (mounted) {
                  await _showTrackFinishSheet(context, controller);
                }
              } else {
                await controller.startTrackRecording();
              }
              if (mounted) {
                setState(() {});
              }
            },
            child: Text(recording ? '结束记录' : '开始记录'),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeFilters(AliveController controller) {
    final FootprintTimePreset selectedPreset =
        controller.footprintTimeFilter.preset;
    final List<FootprintTimePreset> presets = <FootprintTimePreset>[
      FootprintTimePreset.all,
      FootprintTimePreset.today,
      FootprintTimePreset.sevenDays,
      FootprintTimePreset.month,
      FootprintTimePreset.custom,
    ];

    return Wrap(
      spacing: 8,
      children: presets.map((FootprintTimePreset preset) {
        final String label = FootprintTimeFilter(preset: preset).label;
        return ChoiceChip(
          label: Text(label),
          selected: selectedPreset == preset,
          onSelected: (bool selected) async {
            if (!selected) {
              return;
            }
            if (preset == FootprintTimePreset.custom) {
              final DateTimeRange? picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                await controller.setFootprintCustomRange(picked);
              }
            } else {
              await controller.setFootprintPreset(preset);
            }
            if (mounted) {
              setState(() {});
            }
          },
        );
      }).toList(),
    );
  }

  Widget _buildCitySection(
    BuildContext context,
    AliveController controller,
    List<CityFootprintSummary> cities,
  ) {
    if (cities.isEmpty) {
      return const Card(
        child: ListTile(
          title: Text('该时间范围暂无足迹'),
          subtitle: Text('请切换时间筛选，或先记录新的足迹。'),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('去过的城市', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...cities.map((CityFootprintSummary city) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.location_city),
              title: Text(city.cityName),
              subtitle: Text(
                '${city.eventCount} 个事件 · ${city.photoCount} 张照片 · 最近 ${city.lastVisitAt.month}-${city.lastVisitAt.day}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  _openCityEventsSheet(context, controller, city.cityName),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildTrackSessionSection(
      BuildContext context, AliveController controller) {
    final List<TrackSession> sessions = controller.trackSessions;
    if (sessions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Text('足迹路径会话', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        ...sessions.map((TrackSession session) {
          final String time =
              '${session.startAt.month}-${session.startAt.day} ${session.startAt.hour}:${session.startAt.minute.toString().padLeft(2, '0')}';
          final String linked =
              session.associatedMemoryEventId == null ? '未关联回忆卡' : '已关联回忆卡';
          return Card(
            child: ListTile(
              leading: const Icon(Icons.route),
              title: Text('路径会话 · $time'),
              subtitle: Text('${session.points.length} 个点位 · $linked'),
              trailing: session.isRecording
                  ? const Chip(label: Text('记录中'))
                  : TextButton(
                      onPressed: () =>
                          _showLinkDialog(context, controller, session.id),
                      child: const Text('关联回忆卡'),
                    ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _openCityEventsSheet(
    BuildContext context,
    AliveController controller,
    String cityName,
  ) async {
    final List<MemoryEvent> cityEvents = controller.eventsByCity(cityName);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) {
        return ListView(
          children: <Widget>[
            ListTile(
              title: Text('$cityName · 回忆事件'),
              subtitle: const Text('可从足迹中选择照片创建回忆卡（下一步开发）'),
            ),
            ...cityEvents.map(
              (MemoryEvent event) => ListTile(
                title: Text(event.title),
                subtitle:
                    Text('${event.photoCount} 张照片 · ${event.locationName}'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showTrackFinishSheet(
    BuildContext context,
    AliveController controller,
  ) async {
    final List<TrackSession> sessions = controller.trackSessions;
    if (sessions.isEmpty) {
      return;
    }
    final TrackSession latest = sessions.first;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text('本次足迹已保存',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text('已记录 ${latest.points.length} 个路径点位。'),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      child: const Text('稍后再说'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _showLinkDialog(this.context, controller, latest.id);
                      },
                      child: const Text('关联到回忆卡'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showLinkDialog(
    BuildContext context,
    AliveController controller,
    String sessionId,
  ) async {
    final List<MemoryEvent> events = controller.events;
    await showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return SimpleDialog(
          title: const Text('关联到回忆卡'),
          children: events
              .map(
                (MemoryEvent event) => SimpleDialogOption(
                  onPressed: () async {
                    await controller.linkTrackToEvent(sessionId, event.id);
                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                    if (mounted) {
                      setState(() {});
                    }
                  },
                  child: Text(event.title),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _FullScreenMapPage extends StatelessWidget {
  const _FullScreenMapPage({
    required this.initialCamera,
    required this.markerEvents,
    required this.polylines,
    required this.onEventTap,
  });

  final CameraPosition initialCamera;
  final List<MemoryEvent> markerEvents;
  final Set<Polyline> polylines;
  final ValueChanged<MemoryEvent> onEventTap;

  Set<Marker> _buildMarkers() {
    return markerEvents
        .map(
          (MemoryEvent event) => Marker(
            position: LatLng(event.centerLat!, event.centerLng!),
            infoWindow: InfoWindow(
              title: event.title,
              snippet: '${event.photoCount} 张 · ${event.locationName}',
            ),
            onTap: (_) => onEventTap(event),
          ),
        )
        .toSet();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('足迹地图')),
      body: AMapWidget(
        initialCameraPosition: initialCamera,
        markers: _buildMarkers(),
        polylines: polylines,
      ),
    );
  }
}

class _AssetThumbPreviewStrip extends StatefulWidget {
  const _AssetThumbPreviewStrip({required this.assetIds});

  final List<String> assetIds;

  @override
  State<_AssetThumbPreviewStrip> createState() =>
      _AssetThumbPreviewStripState();
}

class _AssetThumbPreviewStripState extends State<_AssetThumbPreviewStrip> {
  late Future<List<Uint8List>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadThumbs();
  }

  Future<List<Uint8List>> _loadThumbs() async {
    final List<Uint8List> images = <Uint8List>[];
    for (final String id in widget.assetIds.take(8)) {
      final pm.AssetEntity? entity = await pm.AssetEntity.fromId(id);
      if (entity == null) {
        continue;
      }
      final Uint8List? data =
          await entity.thumbnailDataWithSize(const pm.ThumbnailSize(280, 280));
      if (data != null) {
        images.add(data);
      }
    }
    return images;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Uint8List>>(
      future: _future,
      builder: (BuildContext context, AsyncSnapshot<List<Uint8List>> snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator(minHeight: 3);
        }
        final List<Uint8List> imgs = snap.data ?? <Uint8List>[];
        if (imgs.isEmpty) {
          return const Text('未读取到可预览照片。');
        }
        return SizedBox(
          height: 86,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imgs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, int index) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                imgs[index],
                width: 86,
                height: 86,
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }
}

class TimelinePage extends StatelessWidget {
  const TimelinePage({super.key, required this.events});

  final List<MemoryEvent> events;

  @override
  Widget build(BuildContext context) {
    final Map<String, List<MemoryEvent>> grouped =
        <String, List<MemoryEvent>>{};
    for (final MemoryEvent event in events) {
      final String bucket = monthBucket(event.startAt);
      grouped.putIfAbsent(bucket, () => <MemoryEvent>[]).add(event);
    }

    final List<String> sortedKeys = grouped.keys.toList()
      ..sort((String a, String b) => b.compareTo(a));

    return ListView.builder(
      itemCount: sortedKeys.length,
      itemBuilder: (BuildContext context, int index) {
        final String key = sortedKeys[index];
        final List<MemoryEvent> items = grouped[key]!;
        return ExpansionTile(
          title: Text(key),
          subtitle: Text('${items.length} 个事件'),
          children: items
              .map(
                (MemoryEvent event) => ListTile(
                  title: Text(event.title),
                  subtitle: Text(event.locationName),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key, required this.controller});

  final AliveController controller;

  @override
  Widget build(BuildContext context) {
    final List<MemoryEvent> favorites = controller.events
        .where((MemoryEvent event) => event.isFavorite)
        .toList();

    if (favorites.isEmpty) {
      return const Center(
        child: Text('暂未收藏事件，给重要回忆点个爱心吧。'),
      );
    }

    return ListView(
      children: favorites
          .map(
            (MemoryEvent event) => EventCard(
              event: event,
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (BuildContext context) =>
                        EventDetailPage(controller: controller, event: event),
                  ),
                );
              },
            ),
          )
          .toList(),
    );
  }
}
