// lib/data/services/export_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/constants/app_constants.dart';
import '../models/attachment_model.dart';
import '../models/event_model.dart';
import '../models/import_diff_model.dart';
import '../repositories/event_repository.dart';
import 'file_service.dart';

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

class _ImportEventResult {
  final int inserted;
  final int updated;
  final int attachments;
  _ImportEventResult(this.inserted, this.updated, this.attachments);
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

      // 打包主事件背景图
      if (event.backgroundImagePath != null) {
        final bgFile = File(event.backgroundImagePath!);
        if (await bgFile.exists()) {
          final ext = p.extension(event.backgroundImagePath!);
          relativeBgPath = '${AppConstants.backgroundsDir}/${event.id}$ext';
          final bytes = await bgFile.readAsBytes();
          archive.addFile(ArchiveFile(relativeBgPath, bytes.length, bytes));
        }
      }

      // 打包主事件附件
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

      // 打包子事件及其附件
      final subJsonList = <Map<String, dynamic>>[];
      for (final sub in event.subEvents) {
        String? subRelativeBgPath;

        // 子事件背景图
        if (sub.backgroundImagePath != null) {
          final bgFile = File(sub.backgroundImagePath!);
          if (await bgFile.exists()) {
            final ext = p.extension(sub.backgroundImagePath!);
            subRelativeBgPath = '${AppConstants.backgroundsDir}/${sub.id}$ext';
            final bytes = await bgFile.readAsBytes();
            archive.addFile(ArchiveFile(subRelativeBgPath, bytes.length, bytes));
          }
        }

        // 子事件附件
        final subAttJsonList = <Map<String, dynamic>>[];
        for (final att in sub.attachments) {
          final attFile = File(att.filePath);
          if (await attFile.exists()) {
            final ext = p.extension(att.filePath);
            final relativePath = '${AppConstants.attachmentsDir}/${att.id}$ext';
            final bytes = await attFile.readAsBytes();
            archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
            subAttJsonList.add(att.toExportJson(relativePath));
          } else {
            subAttJsonList.add(att.toExportJson(att.filePath));
          }
        }

        final subJson = sub.toExportJson(relativeBgPath: subRelativeBgPath);
        subJson['attachments'] = subAttJsonList;
        subJsonList.add(subJson);
      }

      final eventJson = event.toExportJson(relativeBgPath: relativeBgPath);
      eventJson['attachments'] = attJsonList;
      eventJson['sub_events'] = subJsonList;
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

  /// 导出所有数据为字节数组（用于云端同步，不写本地文件）
  Future<List<int>> exportAllToBytes() async {
    final events = await _repo.getAllEventsRaw();

    final archive = Archive();
    final eventsJson = <Map<String, dynamic>>[];

    for (final event in events) {
      String? relativeBgPath;

      if (event.backgroundImagePath != null) {
        final bgFile = File(event.backgroundImagePath!);
        if (await bgFile.exists()) {
          final ext = p.extension(event.backgroundImagePath!);
          relativeBgPath = '${AppConstants.backgroundsDir}/${event.id}$ext';
          final bytes = await bgFile.readAsBytes();
          archive.addFile(ArchiveFile(relativeBgPath, bytes.length, bytes));
        }
      }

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

      final subJsonList = <Map<String, dynamic>>[];
      for (final sub in event.subEvents) {
        String? subRelativeBgPath;
        if (sub.backgroundImagePath != null) {
          final bgFile = File(sub.backgroundImagePath!);
          if (await bgFile.exists()) {
            final ext = p.extension(sub.backgroundImagePath!);
            subRelativeBgPath = '${AppConstants.backgroundsDir}/${sub.id}$ext';
            final bytes = await bgFile.readAsBytes();
            archive.addFile(ArchiveFile(subRelativeBgPath, bytes.length, bytes));
          }
        }
        final subAttJsonList = <Map<String, dynamic>>[];
        for (final att in sub.attachments) {
          final attFile = File(att.filePath);
          if (await attFile.exists()) {
            final ext = p.extension(att.filePath);
            final relativePath = '${AppConstants.attachmentsDir}/${att.id}$ext';
            final bytes = await attFile.readAsBytes();
            archive.addFile(ArchiveFile(relativePath, bytes.length, bytes));
            subAttJsonList.add(att.toExportJson(relativePath));
          }
        }
        final subJson = sub.toExportJson(relativeBgPath: subRelativeBgPath);
        subJson['attachments'] = subAttJsonList;
        subJsonList.add(subJson);
      }

      final eventJson = event.toExportJson(relativeBgPath: relativeBgPath);
      eventJson['attachments'] = attJsonList;
      eventJson['sub_events'] = subJsonList;
      eventsJson.add(eventJson);
    }

    final manifest = {
      'version': AppConstants.exportVersion,
      'export_time': DateTime.now().toIso8601String(),
      'app_name': 'CountdownDay',
      'data': {'events': eventsJson},
    };
    final manifestBytes = utf8.encode(jsonEncode(manifest));
    archive.addFile(ArchiveFile(
        AppConstants.manifestFileName, manifestBytes.length, manifestBytes));

    final encoder = ZipEncoder();
    return encoder.encode(archive)!;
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
        final result = await _importSingleEvent(
          rawEvent as Map<String, dynamic>,
          archive,
          docsDir.path,
          existingSet,
          errors,
        );
        eventsInserted += result.inserted;
        eventsUpdated += result.updated;
        attachmentsCount += result.attachments;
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

  // ── 导入差异分析 ──────────────────────────────────────────────────────────

  /// 分析导入文件与本地数据的差异，仅返回需要用户确认的 remove 树。
  /// 如果主事件本身不删除但下面有需要删除的子项，该主事件作为 keep 容器展示。
  Future<ImportAnalysisResult> analyzeImport(List<int> bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes);

    // 解析 manifest
    final manifestFile = archive.findFile(AppConstants.manifestFileName);
    if (manifestFile == null) {
      throw Exception('文件格式错误：找不到 manifest.json');
    }
    final manifestStr = utf8.decode(manifestFile.content as List<int>);
    final manifest = jsonDecode(manifestStr) as Map<String, dynamic>;
    final version = manifest['version'] as String? ?? '1.0';
    if (!_isSupportedVersion(version)) {
      throw Exception('不支持的文件版本');
    }

    final data = manifest['data'] as Map<String, dynamic>;
    final eventsRaw = data['events'] as List<dynamic>;

    // 收集导入文件中的 ID
    final importEventIds = <String>{};
    final importAttIds = <String>{};
    for (final raw in eventsRaw) {
      final eMap = raw as Map<String, dynamic>;
      importEventIds.add(eMap['id'] as String);
      final subs = (eMap['sub_events'] as List<dynamic>? ?? []);
      for (final s in subs) {
        importEventIds.add((s as Map<String, dynamic>)['id'] as String);
      }
      final atts = (eMap['attachments'] as List<dynamic>? ?? []);
      for (final a in atts) {
        importAttIds.add((a as Map<String, dynamic>)['id'] as String);
      }
    }

    // 获取本地所有数据（主事件已嵌套子事件）
    final localEvents = await _repo.getAllEventsRaw();

    // 只构建 remove 差异树
    final roots = <ImportDiffNode>[];

    for (final localEvent in localEvents) {
      final eventRemoved = !importEventIds.contains(localEvent.id);
      final eventChildren = <ImportDiffNode>[];

      // 子事件 remove
      for (final sub in localEvent.subEvents) {
        final subRemoved = !importEventIds.contains(sub.id);
        final subAttsRemoved = <ImportDiffNode>[];
        for (final att in sub.attachments) {
          if (!importAttIds.contains(att.id)) {
            subAttsRemoved.add(ImportDiffNode(
              id: att.id,
              name: att.fileName,
              action: DiffAction.remove,
              nodeType: DiffNodeType.attachment,
              isSelected: true,
            ));
          }
        }
        if (subRemoved || subAttsRemoved.isNotEmpty) {
          eventChildren.add(ImportDiffNode(
            id: sub.id,
            name: sub.title,
            action: subRemoved ? DiffAction.remove : DiffAction.keep,
            nodeType: DiffNodeType.subEvent,
            isSelected: subRemoved,
            children: subAttsRemoved,
          ));
        }
      }

      // 主事件附件 remove
      for (final att in localEvent.attachments) {
        if (!importAttIds.contains(att.id)) {
          eventChildren.add(ImportDiffNode(
            id: att.id,
            name: att.fileName,
            action: DiffAction.remove,
            nodeType: DiffNodeType.attachment,
            isSelected: true,
          ));
        }
      }

      // 若主事件或其下有任何 remove 项，则加入树根
      if (eventRemoved || eventChildren.isNotEmpty) {
        roots.add(ImportDiffNode(
          id: localEvent.id,
          name: localEvent.title,
          action: eventRemoved ? DiffAction.remove : DiffAction.keep,
          nodeType: DiffNodeType.event,
          isSelected: eventRemoved,
          children: eventChildren,
        ));
      }
    }

    return ImportAnalysisResult(
      roots: roots,
      rawEvents: eventsRaw.cast<Map<String, dynamic>>(),
      archive: archive,
    );
  }

  /// 根据用户确认的删除列表执行实际导入
  /// [idsToDelete] 需要删除的本地事件/附件 ID 列表
  Future<ImportResult> executeImport(
    ImportAnalysisResult analysis, {
    required List<String> idsToDelete,
  }) async {
    final errors = <String>[];
    final docsDir = await getApplicationDocumentsDirectory();
    final eventsRaw = analysis.rawEvents;
    final archive = analysis.archive as Archive;

    int eventsInserted = 0;
    int eventsUpdated = 0;
    int attachmentsCount = 0;

    // 1. 先删除用户选中的本地多余项
    for (final id in idsToDelete) {
      try {
        // 尝试作为事件删除（含子事件级联）
        final event = await _repo.getEventById(id);
        if (event != null) {
          final fileService = FileService.instance;
          await fileService.deleteBackgroundImage(event.backgroundImagePath);
          for (final sub in event.subEvents) {
            await fileService.deleteBackgroundImage(sub.backgroundImagePath);
            for (final att in sub.attachments) {
              await fileService.deleteAttachmentFile(att.filePath);
            }
          }
          for (final att in event.attachments) {
            await fileService.deleteAttachmentFile(att.filePath);
          }
          await _repo.deleteEvent(id);
          continue;
        }

        // 尝试作为附件删除
        final att = await _repo.getAttachmentById(id);
        if (att != null) {
          await FileService.instance.deleteAttachmentFile(att.filePath);
          await _repo.deleteAttachment(att.id);
        }
      } catch (e) {
        errors.add('删除本地数据失败: $e');
      }
    }

    // 2. 写入导入数据
    final existingIds = await _repo.getAllEventIds();
    final existingSet = existingIds.toSet();

    for (final rawEvent in eventsRaw) {
      try {
        final result = await _importSingleEvent(
          rawEvent,
          archive,
          docsDir.path,
          existingSet,
          errors,
        );
        eventsInserted += result.inserted;
        eventsUpdated += result.updated;
        attachmentsCount += result.attachments;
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

  // ── 内部方法 ──────────────────────────────────────────────────────────────

  /// 导入单个事件（含子事件与附件递归）
  Future<_ImportEventResult> _importSingleEvent(
    Map<String, dynamic> eMap,
    Archive archive,
    String docsDirPath,
    Set<String> existingIds,
    List<String> errors,
  ) async {
    int inserted = 0;
    int updated = 0;
    int attachmentsCount = 0;
    final eventId = eMap['id'] as String;

    // 处理背景图
    String? bgPath;
    final relativeBg = eMap['background_image'] as String?;
    if (relativeBg != null) {
      final bgArchiveFile = archive.findFile(relativeBg);
      if (bgArchiveFile != null) {
        final ext = p.extension(relativeBg);
        final destPath = p.join(
            docsDirPath, AppConstants.backgroundsDir, '$eventId$ext');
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
      updatedAt: DateTime.now(),
    );

    // 判断是新增还是更新
    if (existingIds.contains(eventId)) {
      updated++;
    } else {
      inserted++;
      existingIds.add(eventId);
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
              docsDirPath, AppConstants.attachmentsDir, '$attId$ext');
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

    // 递归处理子事件
    final subsRaw = eMap['sub_events'] as List<dynamic>? ?? [];
    for (final rawSub in subsRaw) {
      try {
        final subResult = await _importSingleEvent(
          rawSub as Map<String, dynamic>,
          archive,
          docsDirPath,
          existingIds,
          errors,
        );
        inserted += subResult.inserted;
        updated += subResult.updated;
        attachmentsCount += subResult.attachments;
      } catch (e) {
        errors.add('子事件导入失败: $e');
      }
    }

    return _ImportEventResult(inserted, updated, attachmentsCount);
  }

  bool _isSupportedVersion(String version) {
    return version == '1.0' || version == '1.1' || version == '1.2' || version == '1.3';
  }
}
