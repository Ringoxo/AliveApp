import 'package:flutter/widgets.dart';

import '../theme/app_theme.dart';

/// 自定义艺术风格图标
/// 手绘风格的扁平化图标，带有柔和的笔触感
class AppIcons {
  AppIcons._();

  /// 默认图标尺寸
  static const double defaultSize = 24.0;

  /// 笔画宽度
  static const double strokeWidth = 2.0;

  /// 构建基础图标画笔
  static Paint createPaint(Color color, {double strokeWidth = 2.0}) {
    return Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
  }
}

/// 回忆图标 - 打开的书本
class MemoryIcon extends StatelessWidget {
  const MemoryIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _MemoryIconPainter(color),
    );
  }
}

class _MemoryIconPainter extends CustomPainter {
  _MemoryIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 左页
    final Path leftPage = Path()
      ..moveTo(w * 0.5, s * 4)
      ..quadraticBezierTo(w * 0.25, s * 3, s * 4, s * 4)
      ..lineTo(s * 4, h - s * 4)
      ..quadraticBezierTo(w * 0.25, h - s * 5, w * 0.5, h - s * 4);

    // 右页
    final Path rightPage = Path()
      ..moveTo(w * 0.5, s * 4)
      ..quadraticBezierTo(w * 0.75, s * 3, w - s * 4, s * 4)
      ..lineTo(w - s * 4, h - s * 4)
      ..quadraticBezierTo(w * 0.75, h - s * 5, w * 0.5, h - s * 4);

    canvas.drawPath(leftPage, paint);
    canvas.drawPath(rightPage, paint);

    // 书脊
    canvas.drawLine(
      Offset(w * 0.5, s * 3),
      Offset(w * 0.5, h - s * 3),
      paint,
    );

    // 左页文字线
    canvas.drawLine(Offset(s * 6, s * 8), Offset(s * 10, s * 8), paint);
    canvas.drawLine(Offset(s * 6, s * 12), Offset(s * 10, s * 12), paint);
    canvas.drawLine(Offset(s * 6, s * 16), Offset(s * 9, s * 16), paint);

    // 右页文字线
    canvas.drawLine(Offset(s * 14, s * 8), Offset(s * 18, s * 8), paint);
    canvas.drawLine(Offset(s * 14, s * 12), Offset(s * 18, s * 12), paint);
    canvas.drawLine(Offset(s * 14, s * 16), Offset(s * 17, s * 16), paint);
  }

  @override
  bool shouldRepaint(covariant _MemoryIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 足迹图标 - 定位针
class FootprintIcon extends StatelessWidget {
  const FootprintIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FootprintIconPainter(color),
    );
  }
}

class _FootprintIconPainter extends CustomPainter {
  _FootprintIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 定位针主体
    final Path pin = Path()
      ..moveTo(w * 0.5, s * 3)
      ..cubicTo(w * 0.25, s * 3, s * 4, s * 6, s * 4, s * 10)
      ..cubicTo(s * 4, s * 14, w * 0.5, h - s * 4, w * 0.5, h - s * 4)
      ..cubicTo(w * 0.5, h - s * 4, w - s * 4, s * 14, w - s * 4, s * 10)
      ..cubicTo(w - s * 4, s * 6, w * 0.75, s * 3, w * 0.5, s * 3)
      ..close();

    canvas.drawPath(pin, paint);

    // 中心圆点
    canvas.drawCircle(
      Offset(w * 0.5, s * 9),
      s * 2.5,
      paint..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _FootprintIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 时间线图标 - 垂直时间轴
class TimelineIcon extends StatelessWidget {
  const TimelineIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _TimelineIconPainter(color),
    );
  }
}

class _TimelineIconPainter extends CustomPainter {
  _TimelineIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final Paint fillPaint = AppIcons.createPaint(color)
      ..style = PaintingStyle.fill;
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 主线
    canvas.drawLine(
      Offset(s * 6, s * 3),
      Offset(s * 6, h - s * 3),
      paint,
    );

    // 时间节点
    canvas.drawCircle(Offset(s * 6, s * 5), s * 2, fillPaint);
    canvas.drawCircle(Offset(s * 6, s * 12), s * 2, fillPaint);
    canvas.drawCircle(Offset(s * 6, s * 19), s * 2, fillPaint);

    // 横线
    canvas.drawLine(Offset(s * 9, s * 5), Offset(w - s * 4, s * 5), paint);
    canvas.drawLine(Offset(s * 9, s * 12), Offset(w - s * 4, s * 12), paint);
    canvas.drawLine(Offset(s * 9, s * 19), Offset(w - s * 4, s * 19), paint);
  }

  @override
  bool shouldRepaint(covariant _TimelineIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 收藏图标 - 心形
class FavoriteIcon extends StatelessWidget {
  const FavoriteIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
    this.filled = false,
  });

  final double size;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _FavoriteIconPainter(color, filled),
    );
  }
}

class _FavoriteIconPainter extends CustomPainter {
  _FavoriteIconPainter(this.color, this.filled);

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(
      color,
      strokeWidth: filled ? 0 : 2.0,
    )..style = filled ? PaintingStyle.fill : PaintingStyle.stroke;
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 心形路径
    final Path heart = Path()
      ..moveTo(w * 0.5, h - s * 5)
      ..cubicTo(w * 0.3, h - s * 8, s * 3, h - s * 10, s * 3, s * 8)
      ..cubicTo(s * 3, s * 5, s * 5, s * 3, s * 8, s * 3)
      ..cubicTo(s * 11, s * 3, w * 0.5, s * 6, w * 0.5, s * 9)
      ..cubicTo(w * 0.5, s * 6, w - s * 11, s * 3, w - s * 8, s * 3)
      ..cubicTo(w - s * 5, s * 3, w - s * 3, s * 5, w - s * 3, s * 8)
      ..cubicTo(w - s * 3, h - s * 10, w * 0.7, h - s * 8, w * 0.5, h - s * 5)
      ..close();

    canvas.drawPath(heart, paint);
  }

  @override
  bool shouldRepaint(covariant _FavoriteIconPainter oldDelegate) {
    return color != oldDelegate.color || filled != oldDelegate.filled;
  }
}

/// 攻略卡图标 - 清单
class GuideIcon extends StatelessWidget {
  const GuideIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GuideIconPainter(color),
    );
  }
}

class _GuideIconPainter extends CustomPainter {
  _GuideIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 清单外框
    final Path frame = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 4, s * 3, w - s * 8, h - s * 6),
        Radius.circular(s * 2),
      ));
    canvas.drawPath(frame, paint);

    // 勾选框和线
    _drawCheckLine(canvas, paint, s, s * 7);
    _drawCheckLine(canvas, paint, s, s * 12);
    _drawCheckLine(canvas, paint, s, s * 17);
  }

  void _drawCheckLine(Canvas canvas, Paint paint, double s, double y) {
    // 小方框
    canvas.drawRect(
      Rect.fromLTWH(s * 6, y - s * 1.5, s * 3, s * 3),
      paint,
    );
    // 横线
    canvas.drawLine(Offset(s * 12, y), Offset(s * 18, y), paint);
  }

  @override
  bool shouldRepaint(covariant _GuideIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 添加图标 - 圆形加号
class AddIcon extends StatelessWidget {
  const AddIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _AddIconPainter(color),
    );
  }
}

class _AddIconPainter extends CustomPainter {
  _AddIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color, strokeWidth: 2.5);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 圆形
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.5),
      s * 10,
      paint,
    );

    // 加号
    canvas.drawLine(
      Offset(w * 0.5, s * 7),
      Offset(w * 0.5, h - s * 7),
      paint,
    );
    canvas.drawLine(
      Offset(s * 7, h * 0.5),
      Offset(w - s * 7, h * 0.5),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _AddIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 搜索图标
class SearchIcon extends StatelessWidget {
  const SearchIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SearchIconPainter(color),
    );
  }
}

class _SearchIconPainter extends CustomPainter {
  _SearchIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 搜索圆
    canvas.drawCircle(
      Offset(s * 10, s * 10),
      s * 6.5,
      paint,
    );

    // 手柄
    canvas.drawLine(
      Offset(s * 15, s * 15),
      Offset(w - s * 4, h - s * 4),
      paint..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SearchIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 设置图标
class SettingsIcon extends StatelessWidget {
  const SettingsIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SettingsIconPainter(color),
    );
  }
}

class _SettingsIconPainter extends CustomPainter {
  _SettingsIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;
    final double cx = w * 0.5;
    final double cy = h * 0.5;

    // 简化版齿轮 - 八角形
    final Path gear = Path()
      ..moveTo(cx - s * 2, cy - s * 8)
      ..lineTo(cx + s * 2, cy - s * 8)
      ..lineTo(cx + s * 4, cy - s * 5)
      ..lineTo(cx + s * 8, cy - s * 4)
      ..lineTo(cx + s * 8, cy + s * 4)
      ..lineTo(cx + s * 4, cy + s * 5)
      ..lineTo(cx + s * 2, cy + s * 8)
      ..lineTo(cx - s * 2, cy + s * 8)
      ..lineTo(cx - s * 4, cy + s * 5)
      ..lineTo(cx - s * 8, cy + s * 4)
      ..lineTo(cx - s * 8, cy - s * 4)
      ..lineTo(cx - s * 4, cy - s * 5)
      ..close();

    canvas.drawPath(gear, paint);

    // 中心圆
    canvas.drawCircle(Offset(cx, cy), s * 3, paint);
  }

  @override
  bool shouldRepaint(covariant _SettingsIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 相机图标 - 照片
class CameraIcon extends StatelessWidget {
  const CameraIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CameraIconPainter(color),
    );
  }
}

class _CameraIconPainter extends CustomPainter {
  _CameraIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 相机机身
    final Path body = Path()
      ..moveTo(s * 4, s * 8)
      ..lineTo(s * 6, s * 8)
      ..lineTo(s * 7, s * 5)
      ..lineTo(w - s * 7, s * 5)
      ..lineTo(w - s * 6, s * 8)
      ..lineTo(w - s * 4, s * 8)
      ..lineTo(w - s * 4, h - s * 4)
      ..lineTo(s * 4, h - s * 4)
      ..close();

    canvas.drawPath(body, paint);

    // 镜头
    canvas.drawCircle(
      Offset(w * 0.5, s * 13),
      s * 4,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CameraIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 地图图标
class MapIcon extends StatelessWidget {
  const MapIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _MapIconPainter(color),
    );
  }
}

class _MapIconPainter extends CustomPainter {
  _MapIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 折叠地图
    final Path map = Path()
      ..moveTo(s * 3, s * 5)
      ..lineTo(s * 9, s * 3)
      ..lineTo(w * 0.5, s * 5)
      ..lineTo(w - s * 9, s * 3)
      ..lineTo(w - s * 3, s * 5)
      ..lineTo(w - s * 3, h - s * 5)
      ..lineTo(w - s * 9, h - s * 3)
      ..lineTo(w * 0.5, h - s * 5)
      ..lineTo(s * 9, h - s * 3)
      ..lineTo(s * 3, h - s * 5)
      ..close();

    canvas.drawPath(map, paint);

    // 中间折线
    canvas.drawLine(
      Offset(w * 0.5, s * 5),
      Offset(w * 0.5, h - s * 5),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MapIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 编辑图标 - 铅笔
class EditIcon extends StatelessWidget {
  const EditIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _EditIconPainter(color),
    );
  }
}

class _EditIconPainter extends CustomPainter {
  _EditIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 铅笔
    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-0.5);

    final Path pencil = Path()
      ..moveTo(-s * 2, s * 8)
      ..lineTo(-s * 4, s * 10)
      ..lineTo(-s * 2, s * 8)
      ..lineTo(s * 8, -s * 6)
      ..lineTo(s * 10, -s * 4)
      ..close();

    canvas.drawPath(pencil, paint);

    // 笔尖
    final Path tip = Path()
      ..moveTo(-s * 4, s * 10)
      ..lineTo(-s * 3, s * 8)
      ..lineTo(-s * 5, s * 9)
      ..close();

    canvas.drawPath(tip, paint..style = PaintingStyle.fill);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EditIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 勾选图标
class CheckIcon extends StatelessWidget {
  const CheckIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CheckIconPainter(color),
    );
  }
}

class _CheckIconPainter extends CustomPainter {
  _CheckIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color, strokeWidth: 2.5);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 勾号
    final Path check = Path()
      ..moveTo(s * 5, h * 0.5)
      ..lineTo(s * 10, h - s * 6)
      ..lineTo(w - s * 5, s * 6);

    canvas.drawPath(check, paint);
  }

  @override
  bool shouldRepaint(covariant _CheckIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 箭头右图标
class ArrowRightIcon extends StatelessWidget {
  const ArrowRightIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _ArrowRightIconPainter(color),
    );
  }
}

class _ArrowRightIconPainter extends CustomPainter {
  _ArrowRightIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color, strokeWidth: 2.0);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    final Path arrow = Path()
      ..moveTo(s * 9, s * 5)
      ..lineTo(w - s * 7, h * 0.5)
      ..lineTo(s * 9, h - s * 5);

    canvas.drawPath(arrow, paint);
  }

  @override
  bool shouldRepaint(covariant _ArrowRightIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 关闭图标
class CloseIcon extends StatelessWidget {
  const CloseIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CloseIconPainter(color),
    );
  }
}

class _CloseIconPainter extends CustomPainter {
  _CloseIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color, strokeWidth: 2.0);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    canvas.drawLine(Offset(s * 6, s * 6), Offset(w - s * 6, h - s * 6), paint);
    canvas.drawLine(Offset(w - s * 6, s * 6), Offset(s * 6, h - s * 6), paint);
  }

  @override
  bool shouldRepaint(covariant _CloseIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 录制图标 - 圆点
class RecordIcon extends StatelessWidget {
  const RecordIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
    this.filled = false,
  });

  final double size;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _RecordIconPainter(color, filled),
    );
  }
}

class _RecordIconPainter extends CustomPainter {
  _RecordIconPainter(this.color, this.filled);

  final Color color;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color)
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke;
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    canvas.drawCircle(
      Offset(w * 0.5, h * 0.5),
      s * 7,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RecordIconPainter oldDelegate) {
    return color != oldDelegate.color || filled != oldDelegate.filled;
  }
}

/// 路径图标
class RouteIcon extends StatelessWidget {
  const RouteIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _RouteIconPainter(color),
    );
  }
}

class _RouteIconPainter extends CustomPainter {
  _RouteIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 曲线路径
    final Path route = Path()
      ..moveTo(s * 5, s * 5)
      ..cubicTo(s * 5, s * 5, w * 0.5, s * 4, w * 0.5, s * 8)
      ..cubicTo(w * 0.5, s * 12, w - s * 5, s * 11, w - s * 5, s * 14)
      ..cubicTo(w - s * 5, s * 17, s * 8, s * 17, s * 8, h - s * 5);

    canvas.drawPath(route, paint);

    // 起点终点
    canvas.drawCircle(
        Offset(s * 5, s * 5), s * 2, paint..style = PaintingStyle.fill);
    canvas.drawCircle(Offset(s * 8, h - s * 5), s * 2, paint);
  }

  @override
  bool shouldRepaint(covariant _RouteIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 城市图标
class CityIcon extends StatelessWidget {
  const CityIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CityIconPainter(color),
    );
  }
}

class _CityIconPainter extends CustomPainter {
  _CityIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color);
    final double w = size.width;
    final double h = size.height;
    final double s = w / 24;

    // 建筑群
    // 左边建筑
    canvas.drawRect(
      Rect.fromLTWH(s * 4, s * 10, s * 5, h - s * 4 - s * 10),
      paint,
    );
    // 中间建筑
    canvas.drawRect(
      Rect.fromLTWH(s * 10, s * 5, s * 6, h - s * 4 - s * 5),
      paint,
    );
    // 右边建筑
    canvas.drawRect(
      Rect.fromLTWH(s * 17, s * 8, s * 4, h - s * 4 - s * 8),
      paint,
    );

    // 窗户
    canvas.drawLine(Offset(s * 12, s * 8), Offset(s * 12, s * 10), paint);
    canvas.drawLine(Offset(s * 14, s * 8), Offset(s * 14, s * 10), paint);
    canvas.drawLine(Offset(s * 12, s * 13), Offset(s * 12, s * 15), paint);
    canvas.drawLine(Offset(s * 14, s * 13), Offset(s * 14, s * 15), paint);
  }

  @override
  bool shouldRepaint(covariant _CityIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}

/// 排序图标
class SortIcon extends StatelessWidget {
  const SortIcon({
    super.key,
    this.size = AppIcons.defaultSize,
    this.color = AppTheme.textSecondary,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SortIconPainter(color),
    );
  }
}

class _SortIconPainter extends CustomPainter {
  _SortIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = AppIcons.createPaint(color, strokeWidth: 2.5);
    final double w = size.width;
    final double s = w / 24;

    // 排序线
    canvas.drawLine(Offset(s * 5, s * 6), Offset(w - s * 5, s * 6), paint);
    canvas.drawLine(Offset(s * 7, s * 12), Offset(w - s * 7, s * 12), paint);
    canvas.drawLine(Offset(s * 9, s * 18), Offset(w - s * 9, s * 18), paint);
  }

  @override
  bool shouldRepaint(covariant _SortIconPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
