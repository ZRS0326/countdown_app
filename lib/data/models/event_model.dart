// lib/data/models/event_model.dart
import 'attachment_model.dart';

class EventModel {
  final String id;
  final String? parentId; // null = 主倒数日，非 null = 子倒数日
  final String title;
  final String? description;
  final DateTime targetDate;
  final String? backgroundImagePath;
  final String themeColor;
  final bool isPinned;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  // 关联数据（非数据库字段，查询后填充）
  final List<EventModel> subEvents;
  final List<AttachmentModel> attachments;

  const EventModel({
    required this.id,
    this.parentId,
    required this.title,
    this.description,
    required this.targetDate,
    this.backgroundImagePath,
    this.themeColor = '#2196F3',
    this.isPinned = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
    this.subEvents = const [],
    this.attachments = const [],
  });

  /// 剩余天数
  int get daysRemaining {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return target.difference(today).inDays;
  }

  bool get isToday => daysRemaining == 0;
  bool get isPast => daysRemaining < 0;
  bool get isFuture => daysRemaining > 0;

  Map<String, dynamic> toMap() => {
        'id': id,
        'parent_id': parentId,
        'title': title,
        'description': description,
        'target_date': targetDate.toIso8601String().substring(0, 10),
        'background_image_path': backgroundImagePath,
        'theme_color': themeColor,
        'is_pinned': isPinned ? 1 : 0,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  factory EventModel.fromMap(Map<String, dynamic> map) {
    final dateStr = map['target_date'] as String;
    final parts = dateStr.split('-');
    return EventModel(
      id: map['id'] as String,
      parentId: map['parent_id'] as String?,
      title: map['title'] as String,
      description: map['description'] as String?,
      targetDate: DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2])),
      backgroundImagePath: map['background_image_path'] as String?,
      themeColor: map['theme_color'] as String? ?? '#2196F3',
      isPinned: (map['is_pinned'] as int? ?? 0) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// 用于导出 JSON
  Map<String, dynamic> toExportJson({String? relativeBgPath}) => {
        'id': id,
        'parent_id': parentId,
        'title': title,
        'description': description,
        'target_date': targetDate.toIso8601String().substring(0, 10),
        'background_image': relativeBgPath,
        'theme_color': themeColor,
        'is_pinned': isPinned,
        'sort_order': sortOrder,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
        'sub_events': subEvents
            .map((e) => e.toExportJson())
            .toList(),
        'attachments': attachments
            .map((a) => a.toExportJson('${_kAttachmentsDir}/${a.id}${_ext(a.fileName)}'))
            .toList(),
      };

  static String _ext(String fileName) {
    final idx = fileName.lastIndexOf('.');
    return idx >= 0 ? fileName.substring(idx) : '';
  }

  static const String _kAttachmentsDir = 'attachments';

  EventModel copyWith({
    String? id,
    String? parentId,
    String? title,
    String? description,
    DateTime? targetDate,
    String? backgroundImagePath,
    String? themeColor,
    bool? isPinned,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<EventModel>? subEvents,
    List<AttachmentModel>? attachments,
  }) =>
      EventModel(
        id: id ?? this.id,
        parentId: parentId ?? this.parentId,
        title: title ?? this.title,
        description: description ?? this.description,
        targetDate: targetDate ?? this.targetDate,
        backgroundImagePath: backgroundImagePath ?? this.backgroundImagePath,
        themeColor: themeColor ?? this.themeColor,
        isPinned: isPinned ?? this.isPinned,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        subEvents: subEvents ?? this.subEvents,
        attachments: attachments ?? this.attachments,
      );
}
