import 'package:flutter/material.dart';

import '../models/memory_event.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'app_icons.dart';

class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.onTap,
  });

  final MemoryEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool isGuide = event.cardMode == CardMode.guide;
    final FlatBadgeStyle modeStyle =
        isGuide ? FlatBadgeStyle.guide : FlatBadgeStyle.memory;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(
          color: modeStyle.textColor.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // 左侧图标
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: modeStyle.backgroundColor,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Center(
                    child: isGuide
                        ? GuideIcon(color: modeStyle.textColor, size: 24)
                        : MemoryIcon(color: modeStyle.textColor, size: 24),
                  ),
                ),
                const SizedBox(width: 14),
                // 中间内容
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatDateRange(event.startAt, event.endAt),
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${event.locationName} · ${event.photoCount} 张照片',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: <Widget>[
                          _FlatBadge(
                            label: isGuide ? '攻略卡' : '回忆卡',
                            style: modeStyle,
                          ),
                          if (isGuide)
                            _FlatBadge(
                              label:
                                  '计划完成 ${event.planItems.where((GuidePlanItem item) => item.isCompleted).length}/${event.planItems.length}',
                              style: FlatBadgeStyle.local,
                            ),
                          _AvailabilityBadge(availability: event.availability),
                        ],
                      ),
                    ],
                  ),
                ),
                // 右侧收藏/箭头
                Column(
                  children: <Widget>[
                    const SizedBox(height: 4),
                    event.isFavorite
                        ? FavoriteIcon(
                            color: AppTheme.accentApricot,
                            size: 22,
                            filled: true,
                          )
                        : ArrowRightIcon(
                            color: AppTheme.textMuted,
                            size: 20,
                          ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlatBadge extends StatelessWidget {
  const _FlatBadge({
    required this.label,
    required this.style,
  });

  final String label;
  final FlatBadgeStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusRound),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: style.textColor,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.availability});

  final AssetAvailability availability;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final FlatBadgeStyle style;

    switch (availability) {
      case AssetAvailability.local:
        label = '可离线查看';
        style = FlatBadgeStyle.local;
      case AssetAvailability.cloudOnly:
        label = '云端照片来源';
        style = FlatBadgeStyle.cloud;
      case AssetAvailability.missing:
        label = '照片已缺失';
        style = FlatBadgeStyle.missing;
    }

    return _FlatBadge(label: label, style: style);
  }
}
