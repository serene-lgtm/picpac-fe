import 'package:flutter/material.dart';

/// Picpac's type scale. Each row specifies size, line height and weight.
/// Let Flutter resolve the platform font and its language-specific fallbacks.
abstract final class PicpacTypography {
  static const ink = Color(0xFF173733);
  static const muted = Color(0xFF546D67);
  static const heading = Color(0xFF0B2727);

  // 展示标题、弹层与详情标题、页面顶栏
  static final display = _style(24, 30, FontWeight.w700);
  static final contentTitle = _style(18, 24, FontWeight.w600, color: heading);
  static final pageTitle = _style(18, 24, FontWeight.w700, color: heading);

  // 列表名称、正文与输入、辅助说明
  static final listTitle = _style(16, 22, FontWeight.w600, color: ink);
  static final body = _style(16, 24, FontWeight.w400, color: ink);
  static final caption = _style(13, 18, FontWeight.w400, color: muted);

  // 操作按钮、分类标签、底部导航
  static final action = _style(16, 22, FontWeight.w500);
  static final label = _style(14, 20, FontWeight.w500);
  static final navigation = _style(12, 16, FontWeight.w500);

  static final selectedLabel = _selected(label);
  static final selectedNavigation = _selected(navigation);
  static final hint = body.copyWith(color: muted);

  static TextStyle tab(
    bool selected, {
    Color selectedColor = ink,
    Color inactiveColor = muted,
  }) => (selected ? selectedLabel : label).copyWith(
    color: selected ? selectedColor : inactiveColor,
  );

  static final textTheme = TextTheme(
    displayLarge: display,
    displayMedium: display,
    displaySmall: display,
    headlineLarge: display,
    headlineMedium: contentTitle,
    headlineSmall: contentTitle,
    titleLarge: pageTitle,
    titleMedium: listTitle,
    titleSmall: label,
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: caption,
    labelLarge: action,
    labelMedium: label,
    labelSmall: navigation,
  );

  static TextStyle _style(
    double size,
    double lineHeight,
    FontWeight weight, {
    Color? color,
  }) => TextStyle(
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: 0,
    color: color,
  );

  static TextStyle _selected(TextStyle base) {
    final index = base.fontWeight!.index + 2;
    final weights = FontWeight.values;
    return base.copyWith(
      fontWeight: weights[index.clamp(0, weights.length - 1)],
    );
  }
}
