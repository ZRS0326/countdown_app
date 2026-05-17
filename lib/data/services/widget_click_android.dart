// lib/data/services/widget_click_android.dart
import 'dart:io';
import 'package:home_widget/home_widget.dart';

class WidgetClickService {
  static Future<String?> getInitialEventId() async {
    if (!Platform.isAndroid) return null;
    try {
      final launched = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (launched != null) {
        final uri = Uri.tryParse(launched.toString());
        if (uri != null) {
          return uri.queryParameters['event_id'];
        }
      }
    } catch (_) {}
    return null;
  }

  /// 监听桌面小组件点击事件流（App 已运行时也能响应）
  static Stream<String?> get widgetClickedStream {
    if (!Platform.isAndroid) return const Stream.empty();
    return HomeWidget.widgetClicked.map((uri) {
      try {
        return uri?.queryParameters['event_id'];
      } catch (_) {
        return null;
      }
    });
  }
}
