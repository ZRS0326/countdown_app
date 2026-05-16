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
          return uri.queryParameters['widget_event_id'];
        }
      }
    } catch (_) {}
    return null;
  }
}
