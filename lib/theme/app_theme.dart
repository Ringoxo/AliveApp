import 'package:flutter/material.dart';

/// 轻松、艺术感、扁平化的视觉风格
/// Relaxed, artistic, flat visual style
class AppTheme {
  AppTheme._();

  // ===== 主色调 / Primary Colors =====
  /// 暖陶土色 - 温暖、艺术感
  static const Color primary = Color(0xFF8C674D);
  static const Color primaryLight = Color(0xFFE8DACE);
  static const Color primaryDark = Color(0xFF6D4F3B);

  // ===== 背景色 / Background Colors =====
  /// 米色纸张质感
  static const Color background = Color(0xFFF7F2EA);
  static const Color surface = Color(0xFFFFFCF7);
  static const Color surfaceVariant = Color(0xFFF0E7DB);

  // ===== 文字色 / Text Colors =====
  static const Color textPrimary = Color(0xFF2F241A);
  static const Color textSecondary = Color(0xFF4A3A2A);
  static const Color textMuted = Color(0xFF6A5A49);

  // ===== 辅助色 / Accent Colors =====
  /// 鼠尾草绿 - 平和
  static const Color accentGreen = Color(0xFF6E8A63);

  /// 薰衣草灰 - 柔和
  static const Color accentLavender = Color(0xFF746596);

  /// 暖杏色 - 活力
  static const Color accentApricot = Color(0xFFC88664);

  /// 淡蓝 - 清爽
  static const Color accentBlue = Color(0xFF5D7893);

  // ===== 状态色 / Status Colors =====
  static const Color success = Color(0xFF4F7A4C);
  static const Color warning = Color(0xFF9C6A2F);
  static const Color error = Color(0xFF9A4A4A);
  static const Color info = Color(0xFF496B8A);

  // ===== 卡片模式色 / Card Mode Colors =====
  static const Color guideCardColor = Color(0xFF4F7A4C); // 攻略卡 - 深鼠尾草绿
  static const Color memoryCardColor = Color(0xFF5C4F86); // 回忆卡 - 深薰衣草紫

  // ===== 间距 / Spacing =====
  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing32 = 32.0;

  // ===== 圆角 / Border Radius =====
  static const double radiusSmall = 8.0;
  static const double radiusMedium = 12.0;
  static const double radiusLarge = 16.0;
  static const double radiusXLarge = 20.0;
  static const double radiusRound = 100.0;

  // ===== 阴影 / Shadows =====
  static List<BoxShadow> shadowSoft = <BoxShadow>[
    const BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static List<BoxShadow> shadowNone = <BoxShadow>[];

  /// 构建扁平艺术风格主题
  static ThemeData buildTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme(
        brightness: Brightness.light,
        primary: primary,
        onPrimary: Colors.white,
        primaryContainer: primaryLight,
        onPrimaryContainer: textPrimary,
        secondary: accentGreen,
        onSecondary: Colors.white,
        secondaryContainer: accentGreen.withValues(alpha: 0.2),
        onSecondaryContainer: textPrimary,
        tertiary: accentLavender,
        onTertiary: Colors.white,
        surface: surface,
        onSurface: textPrimary,
        surfaceContainerHighest: surfaceVariant,
        error: error,
        onError: Colors.white,
        outline: textMuted.withValues(alpha: 0.45),
        outlineVariant: textMuted.withValues(alpha: 0.25),
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          side: BorderSide(
            color: textMuted.withValues(alpha: 0.24),
            width: 1,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceVariant,
        selectedColor: primaryLight,
        disabledColor: surfaceVariant.withValues(alpha: 0.5),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
        side: BorderSide.none,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: textMuted.withValues(alpha: 0.35)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: textMuted.withValues(alpha: 0.35)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spacing16,
          vertical: spacing12,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: surface,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: spacing24,
            vertical: spacing12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: surface,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: spacing24,
            vertical: spacing12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: spacing24,
            vertical: spacing12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMedium),
          ),
          side: BorderSide(color: textMuted.withValues(alpha: 0.45)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(
            horizontal: spacing12,
            vertical: spacing8,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusXLarge),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: textMuted.withValues(alpha: 0.2),
        thickness: 1,
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w600,
          letterSpacing: -1,
        ),
        displayMedium: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.5,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 24,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 20,
        ),
        titleLarge: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w600,
          fontSize: 18,
        ),
        titleMedium: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w500,
          fontSize: 16,
        ),
        bodyLarge: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontSize: 16,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontFamily: 'system-ui',
          color: textSecondary,
          fontSize: 14,
          height: 1.5,
        ),
        bodySmall: TextStyle(
          fontFamily: 'system-ui',
          color: textMuted,
          fontSize: 12,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          fontFamily: 'system-ui',
          color: textPrimary,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
      ),
    );
  }
}

/// 扁平风格徽章样式
class FlatBadgeStyle {
  const FlatBadgeStyle({
    required this.backgroundColor,
    required this.textColor,
  });

  final Color backgroundColor;
  final Color textColor;

  /// 攻略卡样式
  static const FlatBadgeStyle guide = FlatBadgeStyle(
    backgroundColor: Color(0xFFE8EDE4),
    textColor: Color(0xFF6B7A5E),
  );

  /// 回忆卡样式
  static const FlatBadgeStyle memory = FlatBadgeStyle(
    backgroundColor: Color(0xFFE9E5EF),
    textColor: Color(0xFF7A6B8A),
  );

  /// 可离线查看
  static const FlatBadgeStyle local = FlatBadgeStyle(
    backgroundColor: Color(0xFFE8EDE4),
    textColor: Color(0xFF6B7A5E),
  );

  /// 云端来源
  static const FlatBadgeStyle cloud = FlatBadgeStyle(
    backgroundColor: Color(0xFFEDE8E4),
    textColor: Color(0xFF8A7A6B),
  );

  /// 照片缺失
  static const FlatBadgeStyle missing = FlatBadgeStyle(
    backgroundColor: Color(0xFFEDE4E4),
    textColor: Color(0xFF8A6B6B),
  );
}
