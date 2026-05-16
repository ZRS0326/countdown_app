// lib/data/models/attachment_model.dart
import '../../core/utils/file_type_util.dart';

class AttachmentModel {
  final String id;
  final String eventId;
  final String fileName;
  final FileType fileType;
  final String mimeType;
  final String filePath;
  final int? fileSize;
  final String? thumbnailPath;
  final DateTime createdAt;

  const AttachmentModel({
    required this.id,
    required this.eventId,
    required this.fileName,
    required this.fileType,
    required this.mimeType,
    required this.filePath,
    this.fileSize,
    this.thumbnailPath,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'event_id': eventId,
        'file_name': fileName,
        'file_type': FileTypeUtil.toLabel(fileType),
        'mime_type': mimeType,
        'file_path': filePath,
        'file_size': fileSize,
        'thumbnail_path': thumbnailPath,
        'created_at': createdAt.toIso8601String(),
      };

  factory AttachmentModel.fromMap(Map<String, dynamic> map) => AttachmentModel(
        id: map['id'] as String,
        eventId: map['event_id'] as String,
        fileName: map['file_name'] as String,
        fileType: FileTypeUtil.fromLabel(map['file_type'] as String),
        mimeType: map['mime_type'] as String,
        filePath: map['file_path'] as String,
        fileSize: map['file_size'] as int?,
        thumbnailPath: map['thumbnail_path'] as String?,
        createdAt: DateTime.parse(map['created_at'] as String),
      );

  /// 用于导出 JSON（file_path 替换为相对路径）
  Map<String, dynamic> toExportJson(String relativePath) => {
        'id': id,
        'event_id': eventId,
        'file_name': fileName,
        'file_type': FileTypeUtil.toLabel(fileType),
        'mime_type': mimeType,
        'file_path': relativePath,
        'file_size': fileSize,
        'created_at': createdAt.toIso8601String(),
      };

  AttachmentModel copyWith({
    String? id,
    String? eventId,
    String? fileName,
    FileType? fileType,
    String? mimeType,
    String? filePath,
    int? fileSize,
    String? thumbnailPath,
    DateTime? createdAt,
  }) =>
      AttachmentModel(
        id: id ?? this.id,
        eventId: eventId ?? this.eventId,
        fileName: fileName ?? this.fileName,
        fileType: fileType ?? this.fileType,
        mimeType: mimeType ?? this.mimeType,
        filePath: filePath ?? this.filePath,
        fileSize: fileSize ?? this.fileSize,
        thumbnailPath: thumbnailPath ?? this.thumbnailPath,
        createdAt: createdAt ?? this.createdAt,
      );
}
