// lib/core/constants/app_constants.dart
class AppConstants {
  AppConstants._();

  static const String appName = '倒数日';
  static const String dbName = 'countdown.db';
  static const int dbVersion = 1;

  // 导出文件后缀
  static const String exportExtension = 'cdz';
  static const String manifestFileName = 'manifest.json';
  static const String backgroundsDir = 'backgrounds';
  static const String attachmentsDir = 'attachments';
  static const String exportVersion = '1.1';

  // 附件类型
  static const List<String> imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic'];
  static const List<String> videoExtensions = ['mp4', 'mov', 'avi', 'mkv', 'wmv'];
  static const List<String> documentExtensions = ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt'];
  static const List<String> audioExtensions = ['mp3', 'aac', 'wav', 'flac', 'm4a'];

  // 附件大小上限：单文件 200MB
  static const int maxAttachmentBytes = 200 * 1024 * 1024;

  // 桌面小组件 AppGroup（iOS 用，Android 无需）
  static const String widgetGroupId = 'com.countdown.widget';

  // 通知 Channel
  static const String notificationChannelId = 'countdown_reminders';
  static const String notificationChannelName = '倒数日提醒';
}
