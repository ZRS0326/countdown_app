// lib/data/services/file_service.dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/file_type_util.dart';
import '../models/attachment_model.dart';

class ClearCacheResult {
  final int deletedCount;
  final int failedCount;
  final List<String> errors;
  final bool directoryNotFound;

  const ClearCacheResult({
    this.deletedCount = 0,
    this.failedCount = 0,
    this.errors = const [],
    this.directoryNotFound = false,
  });
}

class FileService {
  FileService._();
  static final FileService instance = FileService._();

  final _uuid = const Uuid();

  // ── 目录获取 ──────────────────────────────────────────────────────────────

  Future<Directory> get _appDir async => getApplicationDocumentsDirectory();

  Future<Directory> get _backgroundsDir async {
    final dir = Directory(p.join((await _appDir).path, AppConstants.backgroundsDir));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<Directory> get _attachmentsDir async {
    final dir = Directory(p.join((await _appDir).path, AppConstants.attachmentsDir));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  // ── 背景图管理 ─────────────────────────────────────────────────────────────

  /// 将选中图片复制到背景目录，返回新路径
  Future<String> saveBackgroundImage(String sourcePath, String eventId) async {
    final bgDir = await _backgroundsDir;
    final ext = p.extension(sourcePath);
    final destPath = p.join(bgDir.path, '$eventId$ext');
    await File(sourcePath).copy(destPath);
    return destPath;
  }

  Future<void> deleteBackgroundImage(String? path) async {
    if (path == null) return;
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  // ── 附件管理 ──────────────────────────────────────────────────────────────

  /// 保存附件文件，返回 AttachmentModel
  Future<AttachmentModel> saveAttachment({
    required String sourcePath,
    required String eventId,
  }) async {
    final attDir = await _attachmentsDir;
    final fileName = p.basename(sourcePath);
    final ext = p.extension(sourcePath);
    final id = _uuid.v4();
    final destPath = p.join(attDir.path, '$id$ext');

    final srcFile = File(sourcePath);
    await srcFile.copy(destPath);
    final stat = await File(destPath).stat();

    final fileType = FileTypeUtil.fromPath(sourcePath);

    return AttachmentModel(
      id: id,
      eventId: eventId,
      fileName: fileName,
      fileType: fileType,
      mimeType: _guessMimeType(ext),
      filePath: destPath,
      fileSize: stat.size,
      createdAt: DateTime.now(),
    );
  }

  Future<void> deleteAttachmentFile(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  // ── 缓存清理 ──────────────────────────────────────────────────────────────

  /// 清除应用文档目录下所有 .cdz 导出缓存文件
  Future<ClearCacheResult> clearCdzCache() async {
    final docsDir = await getApplicationDocumentsDirectory();
    if (!await docsDir.exists()) {
      return const ClearCacheResult(directoryNotFound: true);
    }

    int deletedCount = 0;
    int failedCount = 0;
    final errors = <String>[];

    await for (final entity in docsDir.list()) {
      if (entity is File && p.extension(entity.path).toLowerCase() == '.cdz') {
        try {
          await entity.delete();
          deletedCount++;
        } on PathAccessException catch (_) {
          failedCount++;
          errors.add('文件被占用: ${p.basename(entity.path)}');
        } on FileSystemException catch (e) {
          failedCount++;
          errors.add('删除失败: ${p.basename(entity.path)} — ${e.message}');
        } catch (e) {
          failedCount++;
          errors.add('未知错误: ${p.basename(entity.path)} — $e');
        }
      }
    }

    return ClearCacheResult(
      deletedCount: deletedCount,
      failedCount: failedCount,
      errors: errors,
    );
  }

  /// 获取文件大小（字节）
  Future<int?> getFileSize(String path) async {
    try {
      return (await File(path).stat()).size;
    } catch (_) {
      return null;
    }
  }

  String _guessMimeType(String ext) {
    switch (ext.toLowerCase().replaceAll('.', '')) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
      case 'docx':
        return 'application/msword';
      case 'mp3':
        return 'audio/mpeg';
      default:
        return 'application/octet-stream';
    }
  }
}
