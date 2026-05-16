// lib/core/utils/file_type_util.dart
import '../constants/app_constants.dart';

enum FileType { image, video, document, audio, unknown }

class FileTypeUtil {
  FileTypeUtil._();

  static FileType fromExtension(String ext) {
    final e = ext.toLowerCase().replaceAll('.', '');
    if (AppConstants.imageExtensions.contains(e)) return FileType.image;
    if (AppConstants.videoExtensions.contains(e)) return FileType.video;
    if (AppConstants.documentExtensions.contains(e)) return FileType.document;
    if (AppConstants.audioExtensions.contains(e)) return FileType.audio;
    return FileType.unknown;
  }

  static FileType fromPath(String path) {
    final ext = path.contains('.') ? path.split('.').last : '';
    return fromExtension(ext);
  }

  static String toLabel(FileType type) {
    switch (type) {
      case FileType.image:
        return 'image';
      case FileType.video:
        return 'video';
      case FileType.document:
        return 'document';
      case FileType.audio:
        return 'audio';
      case FileType.unknown:
        return 'unknown';
    }
  }

  static FileType fromLabel(String label) {
    switch (label) {
      case 'image':
        return FileType.image;
      case 'video':
        return FileType.video;
      case 'document':
        return FileType.document;
      case 'audio':
        return FileType.audio;
      default:
        return FileType.unknown;
    }
  }
}
