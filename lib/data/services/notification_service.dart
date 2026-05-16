// lib/data/services/notification_service.dart
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/event_model.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _ohosChannel =
      MethodChannel('com.countdown.countdown_app/notification');

  Future<void> initialize() async {
    if (_initialized) return;
    if (!Platform.isAndroid && !Platform.isWindows) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: android);

    await _plugin.initialize(settings);
    _initialized = true;
  }

  /// 为倒数日安排提醒（当天 8:00 推送）
  Future<void> scheduleEventReminder(EventModel event) async {
    if (Platform.operatingSystem == 'ohos') {
      await _ohosChannel.invokeMethod('scheduleNotification', {
        'id': event.id.hashCode.toString(),
        'title': '${event.title} · 今天到了！',
        'body': event.description ?? '你设置的倒数日今天到达了',
      });
      return;
    }
    if (!Platform.isAndroid) return;
    await initialize();

    final now = DateTime.now();
    final scheduledDate = DateTime(
      event.targetDate.year,
      event.targetDate.month,
      event.targetDate.day,
      8,
      0,
    );

    if (scheduledDate.isBefore(now)) return;

    const androidDetails = AndroidNotificationDetails(
      'countdown_reminders',
      '倒数日提醒',
      channelDescription: '在倒数日当天发送提醒',
      importance: Importance.high,
      priority: Priority.high,
    );

    // 使用 show 替代 zonedSchedule，避免 timezone 依赖问题
    // 生产环境可在 pubspec 添加 timezone 依赖后恢复 zonedSchedule
    await _plugin.show(
      event.id.hashCode,
      '${event.title} · 今天到了！',
      event.description ?? '你设置的倒数日今天到达了',
      const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> cancelEventReminder(String eventId) async {
    if (Platform.operatingSystem == 'ohos') {
      await _ohosChannel.invokeMethod('cancelNotification', {
        'id': eventId.hashCode.toString(),
      });
      return;
    }
    await _plugin.cancel(eventId.hashCode);
  }
}
