// lib/data/services/widget_service_android.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';
import '../models/event_model.dart';

abstract class IWidgetService {
  Future<void> updateWidget(EventModel event);
  Future<void> clearWidget();
}

class WidgetService implements IWidgetService {
  WidgetService._();
  static final WidgetService instance = WidgetService._();

  @override
  Future<void> updateWidget(EventModel event) async {
    if (!Platform.isAndroid) return;

    try {
      final days = event.daysRemaining;
      String daysStr;
      String label;

      if (days == 0) {
        daysStr = '今天';
        label = '';
      } else if (days > 0) {
        daysStr = '$days';
        label = '天后';
      } else {
        daysStr = '${-days}';
        label = '天前';
      }

      final dateStr =
          '${event.targetDate.year}.${event.targetDate.month}.${event.targetDate.day}';

      // 使用 SharedPreferences 方式保存数据（home_widget 0.6.0 推荐方式）
      await HomeWidget.saveWidgetData<String>('widget_title', event.title);
      await HomeWidget.saveWidgetData<String>('widget_days', daysStr);
      await HomeWidget.saveWidgetData<String>('widget_label', label);
      await HomeWidget.saveWidgetData<String>('widget_date', dateStr);
      await HomeWidget.saveWidgetData<String>('widget_event_id', event.id);
      await HomeWidget.saveWidgetData<String>('widget_theme_color', event.themeColor);
      await HomeWidget.saveWidgetData<String>(
          'widget_bg_image',
          event.backgroundImagePath ?? '');
      // 保存目标日期原始值，供 Android 端 onUpdate 实时计算天数
      await HomeWidget.saveWidgetData<String>(
          'widget_target_date',
          event.targetDate.toIso8601String().substring(0, 10));

      // 同时保存到 Flutter 默认 SharedPreferences 以确保兼容性
      await HomeWidget.saveWidgetData<String>('appWidgetCount', '1');

      await HomeWidget.updateWidget(
        name: 'CountdownWidgetReceiver',
        androidName: 'CountdownWidgetReceiver',
        qualifiedAndroidName: 'com.countdown.countdown_app.CountdownWidgetReceiver',
      );
    } catch (e, stack) {
      debugPrint('Widget update failed: $e');
      debugPrint(stack.toString());
    }
  }

  @override
  Future<void> clearWidget() async {
    if (!Platform.isAndroid) return;
    try {
      await HomeWidget.saveWidgetData<String>('widget_title', '倒数日');
      await HomeWidget.saveWidgetData<String>('widget_days', '--');
      await HomeWidget.saveWidgetData<String>('widget_label', '');
      await HomeWidget.saveWidgetData<String>('widget_date', '');
      await HomeWidget.saveWidgetData<String>('widget_event_id', '');
      await HomeWidget.saveWidgetData<String>('widget_theme_color', '#5C6BC0');
      await HomeWidget.saveWidgetData<String>('widget_bg_image', '');

      await HomeWidget.updateWidget(
        name: 'CountdownWidgetReceiver',
        androidName: 'CountdownWidgetReceiver',
        qualifiedAndroidName: 'com.countdown.countdown_app.CountdownWidgetReceiver',
      );
    } catch (_) {}
  }
}
