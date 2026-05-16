// lib/data/repositories/event_repository.dart
import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/attachment_model.dart';
import '../models/event_model.dart';

class EventRepository {
  EventRepository._();
  static final EventRepository instance = EventRepository._();

  Future<Database> get _db async => DatabaseHelper.instance.database;

  // ── 查询 ──────────────────────────────────────────────────────────────────

  /// 获取所有主倒数日（含子倒数日和附件）
  Future<List<EventModel>> getAllMainEvents() async {
    final db = await _db;
    final rows = await db.query(
      'events',
      where: 'parent_id IS NULL',
      orderBy: 'is_pinned DESC, sort_order ASC, created_at DESC',
    );
    final events = <EventModel>[];
    for (final row in rows) {
      final event = EventModel.fromMap(row);
      final subs = await _getSubEvents(event.id);
      final atts = await _getAttachments(event.id);
      events.add(event.copyWith(subEvents: subs, attachments: atts));
    }
    return events;
  }

  /// 获取单个事件（含子事件和附件）
  Future<EventModel?> getEventById(String id) async {
    final db = await _db;
    final rows = await db.query('events', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final event = EventModel.fromMap(rows.first);
    final subs = await _getSubEvents(id);
    final atts = await _getAttachments(id);
    return event.copyWith(subEvents: subs, attachments: atts);
  }

  Future<List<EventModel>> _getSubEvents(String parentId) async {
    final db = await _db;
    final rows = await db.query(
      'events',
      where: 'parent_id = ?',
      whereArgs: [parentId],
      orderBy: 'sort_order ASC',
    );
    final subs = <EventModel>[];
    for (final row in rows) {
      final sub = EventModel.fromMap(row);
      final atts = await _getAttachments(sub.id);
      subs.add(sub.copyWith(attachments: atts));
    }
    return subs;
  }

  Future<List<AttachmentModel>> _getAttachments(String eventId) async {
    final db = await _db;
    final rows = await db.query(
      'attachments',
      where: 'event_id = ?',
      whereArgs: [eventId],
      orderBy: 'created_at ASC',
    );
    return rows.map(AttachmentModel.fromMap).toList();
  }

  // ── 写入 ──────────────────────────────────────────────────────────────────

  Future<void> insertEvent(EventModel event) async {
    final db = await _db;
    await db.insert('events', event.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateEvent(EventModel event) async {
    final db = await _db;
    await db.update(
      'events',
      event.copyWith(updatedAt: DateTime.now()).toMap(),
      where: 'id = ?',
      whereArgs: [event.id],
    );
  }

  Future<void> deleteEvent(String id) async {
    final db = await _db;
    await db.delete('events', where: 'parent_id = ?', whereArgs: [id]);
    await db.delete('events', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> togglePin(String id, bool isPinned) async {
    final db = await _db;
    await db.update(
      'events',
      {'is_pinned': isPinned ? 1 : 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updateSortOrder(String id, int order) async {
    final db = await _db;
    await db.update(
      'events',
      {'sort_order': order},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ── 附件 ──────────────────────────────────────────────────────────────────

  Future<void> insertAttachment(AttachmentModel att) async {
    final db = await _db;
    await db.insert('attachments', att.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteAttachment(String id) async {
    final db = await _db;
    await db.delete('attachments', where: 'id = ?', whereArgs: [id]);
  }

  // ── 设置 ──────────────────────────────────────────────────────────────────

  Future<String?> getSetting(String key) async {
    final db = await _db;
    final rows = await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _db;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// 获取所有数据（用于导出），主事件已嵌套子事件
  Future<List<EventModel>> getAllEventsRaw() async {
    final db = await _db;
    final rows = await db.query('events', orderBy: 'parent_id ASC, sort_order ASC');
    final all = rows.map(EventModel.fromMap).toList();
    final result = <EventModel>[];

    for (final e in all.where((e) => e.parentId == null)) {
      final atts = await _getAttachments(e.id);
      final subs = <EventModel>[];
      for (final s in all.where((s) => s.parentId == e.id)) {
        final subAtts = await _getAttachments(s.id);
        subs.add(s.copyWith(attachments: subAtts));
      }
      result.add(e.copyWith(subEvents: subs, attachments: atts));
    }
    return result;
  }

  /// 按 ID 查询附件
  Future<AttachmentModel?> getAttachmentById(String id) async {
    final db = await _db;
    final rows = await db.query('attachments', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    return AttachmentModel.fromMap(rows.first);
  }

  /// 获取所有事件的 ID 列表（用于导入时判断新增/更新）
  Future<List<String>> getAllEventIds() async {
    final db = await _db;
    final rows = await db.query('events', columns: ['id']);
    return rows.map((r) => r['id'] as String).toList();
  }
}
