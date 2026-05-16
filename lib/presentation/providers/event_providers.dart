// lib/presentation/providers/event_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/attachment_model.dart';
import '../../data/models/event_model.dart';
import '../../data/repositories/event_repository.dart';
import '../../data/services/file_service.dart';
import '../../data/services/export_service.dart';

// ── 全局数据变更触发器（用于通知所有 Provider 重新加载）─────────────────────

final dataChangeProvider = StateProvider<int>((ref) => 0);

// ── 排序工具 ──────────────────────────────────────────────────────────────

/// 按日期排序（用于倒数日）
/// ascending=true : 过去 → 今天 → 未来（daysRemaining 升序）
/// ascending=false: 未来 → 今天 → 过去（daysRemaining 降序）
List<EventModel> sortEventsByDate(List<EventModel> events, bool ascending) {
  final sorted = List<EventModel>.from(events);
  sorted.sort((a, b) => _eventDateCompare(a, b, ascending));
  return sorted;
}

int _eventDateCompare(EventModel a, EventModel b, bool ascending) {
  if (ascending) {
    return a.daysRemaining.compareTo(b.daysRemaining);
  } else {
    return b.daysRemaining.compareTo(a.daysRemaining);
  }
}

/// 主页排序状态（持久化）
final homeSortAscendingProvider =
    AsyncNotifierProvider<HomeSortNotifier, bool>(HomeSortNotifier.new);

class HomeSortNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final v = await EventRepository.instance.getSetting('home_sort_asc');
    return v != 'false'; // 默认 true（最近日期在前）
  }

  Future<bool> toggle() async {
    final newVal = !state.valueOrNull!;
    await EventRepository.instance.setSetting('home_sort_asc', newVal.toString());
    state = AsyncData(newVal);
    return newVal;
  }
}

/// 子倒数日排序状态（持久化）
final subEventSortAscendingProvider =
    AsyncNotifierProvider<SubEventSortNotifier, bool>(SubEventSortNotifier.new);

class SubEventSortNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final v = await EventRepository.instance.getSetting('sub_sort_asc');
    return v != 'false'; // 默认 true
  }

  Future<bool> toggle() async {
    final newVal = !state.valueOrNull!;
    await EventRepository.instance.setSetting('sub_sort_asc', newVal.toString());
    state = AsyncData(newVal);
    return newVal;
  }
}

// ── 事件列表 Provider ─────────────────────────────────────────────────────

final eventsProvider =
    AsyncNotifierProvider<EventsNotifier, List<EventModel>>(EventsNotifier.new);

class EventsNotifier extends AsyncNotifier<List<EventModel>> {
  final _repo = EventRepository.instance;

  @override
  Future<List<EventModel>> build() async {
    final events = await _repo.getAllMainEvents();
    // 不再监听排序 Provider，避免排序切换触发整库重读
    final sortAsc = await EventRepository.instance.getSetting('home_sort_asc');
    return _sortMainEvents(events, sortAsc != 'false');
  }

  /// 在内存中对当前列表重新排序（无闪烁）
  void applySort(bool ascending) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(_sortMainEvents(current, ascending));
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build());
  }

  Future<void> addEvent(EventModel event) async {
    await _repo.insertEvent(event);
    _notifyDataChange();
    await refresh();
  }

  Future<void> updateEvent(EventModel event) async {
    await _repo.updateEvent(event);
    _notifyDataChange();
    await refresh();
  }

  Future<void> deleteEvent(String id) async {
    // 同时删除关联文件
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
    }
    await _repo.deleteEvent(id);
    _notifyDataChange();
    await refresh();
  }

  Future<void> togglePin(String id, bool isPinned) async {
    await _repo.togglePin(id, isPinned);
    await refresh();
  }

  List<EventModel> _sortMainEvents(List<EventModel> events, bool ascending) {
    final pinned = events.where((e) => e.isPinned).toList();
    final unpinned = events.where((e) => !e.isPinned).toList();
    return [
      ...sortEventsByDate(pinned, ascending),
      ...sortEventsByDate(unpinned, ascending),
    ];
  }

  void _notifyDataChange() {
    ref.read(dataChangeProvider.notifier).state++;
  }
}

// ── 单个事件详情 Provider ─────────────────────────────────────────────────

final eventDetailProvider =
    AsyncNotifierProviderFamily<EventDetailNotifier, EventModel?, String>(
        EventDetailNotifier.new);

class EventDetailNotifier
    extends FamilyAsyncNotifier<EventModel?, String> {
  final _repo = EventRepository.instance;

  @override
  Future<EventModel?> build(String arg) async {
    // 监听全局数据变更信号，导入/删除等操作后自动重新加载
    ref.watch(dataChangeProvider);
    // 不再监听排序 Provider，避免排序切换触发数据库重读
    final event = await _repo.getEventById(arg);
    if (event == null) return null;
    final sortAsc = await EventRepository.instance.getSetting('sub_sort_asc');
    final sortedSubs = sortEventsByDate(event.subEvents, sortAsc != 'false');
    return event.copyWith(subEvents: sortedSubs);
  }

  /// 在内存中对子事件重新排序（无闪烁）
  void applySort(bool ascending) {
    final current = state.valueOrNull;
    if (current == null) return;
    final sortedSubs = sortEventsByDate(current.subEvents, ascending);
    state = AsyncData(current.copyWith(subEvents: sortedSubs));
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build(arg));
  }

  Future<void> addSubEvent(EventModel sub) async {
    await _repo.insertEvent(sub);
    _notifyDataChange();
    await refresh();
  }

  Future<void> addAttachment(AttachmentModel att) async {
    await _repo.insertAttachment(att);
    _notifyDataChange();
    await refresh();
  }

  Future<void> deleteAttachment(AttachmentModel att) async {
    await FileService.instance.deleteAttachmentFile(att.filePath);
    await _repo.deleteAttachment(att.id);
    _notifyDataChange();
    await refresh();
  }

  void _notifyDataChange() {
    ref.read(dataChangeProvider.notifier).state++;
  }
}

// ── 主题 Provider ─────────────────────────────────────────────────────────

final themeModeProvider =
    AsyncNotifierProvider<ThemeModeNotifier, String>(ThemeModeNotifier.new);

class ThemeModeNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    return (await EventRepository.instance.getSetting('theme_mode')) ?? 'system';
  }

  Future<void> setMode(String mode) async {
    await EventRepository.instance.setSetting('theme_mode', mode);
    state = AsyncData(mode);
  }
}

// ── 导出 Provider ─────────────────────────────────────────────────────────

final exportProvider = AsyncNotifierProvider<ExportNotifier, String?>(ExportNotifier.new);

class ExportNotifier extends AsyncNotifier<String?> {
  @override
  Future<String?> build() async => null;

  Future<String> exportAll() async {
    state = const AsyncLoading();
    final path = await ExportService.instance.exportAll();
    state = AsyncData(path);
    return path;
  }
}

// ── 清除缓存 Provider ─────────────────────────────────────────────────────

final clearCacheProvider =
    AsyncNotifierProvider<ClearCacheNotifier, ClearCacheResult?>(ClearCacheNotifier.new);

class ClearCacheNotifier extends AsyncNotifier<ClearCacheResult?> {
  @override
  Future<ClearCacheResult?> build() async => null;

  Future<ClearCacheResult> clearCache() async {
    state = const AsyncLoading();
    final result = await FileService.instance.clearCdzCache();
    state = AsyncData(result);
    return result;
  }
}
