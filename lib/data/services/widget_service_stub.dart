// lib/data/services/widget_service_stub.dart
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
    // 非 Android 平台不操作
  }

  @override
  Future<void> clearWidget() async {
    // 非 Android 平台不操作
  }
}
