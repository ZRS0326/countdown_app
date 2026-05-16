// lib/data/services/export_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../models/attachment_model.dart';
import '../models/event_model.dart';
import '../repositories/event_repository.dart';

class ImportResult {
  final int eventsImported;
  final int eventsUpdated;
  final int attachmentsImported;
  final List<String> errors;

  const ImportResult({
    required this.eventsImported,
    this.eventsUpdated = 0,
    required this.attachmentsImported,
    this.errors = const [],
  });
}

class ExportService {
  ExportService._();
  static final ExportService instance = ExportService._();

  final _repo = EventRepository.instance;

  // ── 导出 ──────────────────────────────────────────────────────────────────

  /// 导出所有数据为 .cdz 文件，返回文件路径
  Future<String> exportAll() async {
    final events = await _repo.getAllEventsRaw();

    final archive = Archive();
    final eventsJson = <Map<String, dynamic>>[];

    for (final event in events) {
      String? relativeBgPath;

      // 打包背景图
      if (event.backgroundImagePath != null) {
        final bgFile = File(event.backgroundImagePath!);
        if (await bgFile.exists()) {
          final ext = p.extension(event.backgroundImagePath!);
          relativeBgPath = '${AppConstants.backgroundsDir}/${event.id}$ext';
          final bytes = await bgFile.readAsBytes();
          archive.addFile(ArchiveFile(relativeBgPath, bytes.length, bytes));
        }
      }

      // 打包附件
      final attJsonList = <Map<String, dynamic>>[];
      for (final att in event.attachments) {
        final attFile = File(att.filePath);
        if (await attFile.exists()) {
          final ext = p.extension(att.filePath);
          final relativePath = '${AppConstants.attachmentsDir}/${att.id}$ext';
          final bytes = await attFile.readAsBytes();
          archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
          attJsonList.add(att.toExportJson(relativePath));
        } else {
          attJsonList.add(att.toExportJson(att.filePath));
        }
      }

      final eventJson = event.toExportJson(relativeBgPath: relativeBgPath);
      eventJson['attachments'] = attJsonList;
      eventsJson.add(eventJson);
    }

    // manifest.json
    final manifest = {
      'version': AppConstants.exportVersion,
      'export_time': DateTime.now().toIso8601String(),
      'app_name': 'CountdownDay',
      'data': {'events': eventsJson},
    };
    final manifestBytes = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile(
        AppConstants.manifestFileName, manifestBytes.length, manifestBytes));

    // 写出 zip
    final encoder = ZipEncoder();
    final zipData = encoder.encode(archive)!;

    final docsDir = await getApplicationDocumentsDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final outPath = p.join(docsDir.path, 'countdown_backup_$ts.${AppConstants.exportExtension}');
    await File(outPath).writeAsBytes(zipData);

    return outPath;
  }

  // ── 导入 ──────────────────────────────────────────────────────────────────

  /// 从 .cdz 文件导入数据（基于 ID 合并：相同 ID 则覆盖，新增 ID 则插入）
  Future<ImportResult> importFromFile(String cdzPath) async {
    final bytes = await File(cdzPath).readAsBytes();
    return importFromBytes(bytes);
  }

  /// 从 .cdz 字节数据直接导入
  Future<ImportResult> importFromBytes(List<int> bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    final errors = <String>[];

    // 解析 manifest.json
    final manifestFile = archive.findFile(AppConstants.manifestFileName);
    if (manifestFile == null) {
      return const ImportResult(
          eventsImported: 0,
          attachmentsImported: 0,
          errors: ['文件格式错误：找不到 manifest.json']);
    }

    final manifestStr = utf8.decode(manifestFile.content as List<int>);
    final manifest = jsonDecode(manifestStr) as Map<String, dynamic>;
    final version = manifest['version'] as String? ?? '1.0';

    if (!_isSupportedVersion(version)) {
      return const ImportResult(
          eventsImported: 0,
          attachmentsImported: 0,
          errors: ['不支持的文件版本']);
    }

    final data = manifest['data'] as Map<String, dynamic>;
    final eventsRaw = data['events'] as List<dynamic>;

    final docsDir = await getApplicationDocumentsDirectory();
    int eventsInserted = 0;
    int eventsUpdated = 0;
    int attachmentsCount = 0;

    // 先收集所有已存在的 ID
    final existingIds = await _repo.getAllEventIds();
    final existingSet = existingIds.toSet();

    for (final rawEvent in eventsRaw) {
      try {
        final eMap = rawEvent as Map<String, dynamic>;
        final eventId = eMap['id'] as String;

        // 处理背景图
        String? bgPath;
        final relativeBg = eMap['background_image'] as String?;
        if (relativeBg != null) {
          final bgArchiveFile = archive.findFile(relativeBg);
          if (bgArchiveFile != null) {
            final ext = p.extension(relativeBg);
            final destPath = p.join(
                docsDir.path, AppConstants.backgroundsDir, '$eventId$ext');
            await Directory(p.dirname(destPath)).create(recursive: true);
            await File(destPath).writeAsBytes(bgArchiveFile.content as List<int>);
            bgPath = destPath;
          }
        }

        // 重建 EventModel
        final dateStr = eMap['target_date'] as String;
        final parts = dateStr.split('-');
        final event = EventModel(
          id: eventId,
          parentId: eMap['parent_id'] as String?,
          title: eMap['title'] as String,
          description: eMap['description'] as String?,
          targetDate: DateTime(
              int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2])),
          backgroundImagePath: bgPath,
          themeColor: eMap['theme_color'] as String? ?? '#2196F3',
          isPinned: eMap['is_pinned'] as bool? ?? false,
          sortOrder: eMap['sort_order'] as int? ?? 0,
          createdAt: DateTime.parse(eMap['created_at'] as String),
          updatedAt: DateTime.now(), // 更新时间刷新
        );

        // 判断是新增还是更新
        if (existingSet.contains(eventId)) {
          eventsUpdated++;
        } else {
          eventsInserted++;
          existingSet.add(eventId);
        }

        await _repo.insertEvent(event);

        // 处理附件
        final attsRaw = eMap['attachments'] as List<dynamic>? ?? [];
        for (final rawAtt in attsRaw) {
          try {
            final aMap = rawAtt as Map<String, dynamic>;
            final relativePath = aMap['file_path'] as String;
            final attArchiveFile = archive.findFile(relativePath);
            if (attArchiveFile != null) {
              final ext = p.extension(relativePath);
              final attId = aMap['id'] as String;
              final destPath = p.join(
                  docsDir.path, AppConstants.attachmentsDir, '$attId$ext');
              await Directory(p.dirname(destPath)).create(recursive: true);
              await File(destPath).writeAsBytes(attArchiveFile.content as List<int>);

              final att = AttachmentModel.fromMap({
                ...aMap,
                'file_path': destPath,
              });
              await _repo.insertAttachment(att);
              attachmentsCount++;
            }
          } catch (e) {
            errors.add('附件导入失败: $e');
          }
        }
      } catch (e) {
        errors.add('事件导入失败: $e');
      }
    }

    return ImportResult(
      eventsImported: eventsInserted,
      eventsUpdated: eventsUpdated,
      attachmentsImported: attachmentsCount,
      errors: errors,
    );
  }

  bool _isSupportedVersion(String version) {
    return version == '1.0' || version == '1.1';
  }
}
