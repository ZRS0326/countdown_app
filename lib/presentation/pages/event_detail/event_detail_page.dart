// lib/presentation/pages/event_detail/event_detail_page.dart
import 'dart:io';
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../../../data/models/event_model.dart';
import '../../../data/services/file_service.dart';
import '../../../data/services/widget_service.dart';
import '../../providers/event_providers.dart';
import '../../widgets/attachment_tile.dart';
import '../event_edit/event_edit_page.dart';

class EventDetailPage extends ConsumerWidget {
  final String eventId;

  const EventDetailPage({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(eventDetailProvider(eventId));

    return eventAsync.when(
      loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text('加载失败: $e'))),
      data: (event) {
        if (event == null) {
          return const Scaffold(body: Center(child: Text('事件不存在')));
        }
        return _EventDetailView(event: event, ref: ref);
      },
    );
  }
}

class _EventDetailView extends StatelessWidget {
  final EventModel event;
  final WidgetRef ref;

  const _EventDetailView({required this.event, required this.ref});

  @override
  Widget build(BuildContext context) {
    final days = event.daysRemaining;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EventEditPage(eventId: event.id),
                  ),
                ).then((_) =>
                    ref.read(eventDetailProvider(event.id).notifier).refresh()),
              ),
              PopupMenuButton(
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'add_attachment',
                    child: ListTile(
                      leading: Icon(Icons.attach_file_rounded),
                      title: Text('添加附件'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'add_sub',
                    child: ListTile(
                      leading: Icon(Icons.add_circle_outline_rounded),
                      title: Text('添加子倒数日'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  if (Platform.isAndroid)
                    const PopupMenuItem(
                      value: 'add_widget',
                      child: ListTile(
                        leading: Icon(Icons.widgets_outlined),
                        title: Text('添加到桌面'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete_outline_rounded, color: Colors.red),
                      title: Text('删除',
                          style: TextStyle(color: Colors.red)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
                onSelected: (val) {
                  if (val == 'add_attachment') {
                    _pickAttachment(context);
                  } else if (val == 'add_sub') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EventEditPage(parentId: event.id),
                      ),
                    ).then((_) =>
                        ref.read(eventDetailProvider(event.id).notifier).refresh());
                  } else if (val == 'add_widget') {
                    WidgetService.instance.updateWidget(event);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('小组件已更新，请从桌面小组件列表添加')),
                    );
                  } else if (val == 'delete') {
                    _confirmDelete(context);
                  }
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _buildHeroBackground(),
              title: Text(
                event.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCountdownHero(context, days, colorScheme),
                  const SizedBox(height: 24),

                  if (event.description?.isNotEmpty == true) ...[
                    Text('备注',
                        style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.outline,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    Text(event.description!,
                        style: const TextStyle(fontSize: 15, height: 1.6)),
                    const SizedBox(height: 24),
                  ],

                  _SectionHeader(
                      icon: Icons.subdirectory_arrow_right_rounded,
                      title: '子倒数日',
                      count: event.subEvents.length,
                      action: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SubEventSortToggle(eventId: event.id),
                          TextButton.icon(
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: const Text('添加'),
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => EventEditPage(parentId: event.id),
                              ),
                            ).then((_) => ref
                                .read(eventDetailProvider(event.id).notifier)
                                .refresh()),
                          ),
                        ],
                      )),
                  const SizedBox(height: 12),
                  if (event.subEvents.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('暂无子倒数日',
                            style: TextStyle(
                                color: colorScheme.outline, fontSize: 14)),
                      ),
                    )
                  else
                    ...event.subEvents.map((sub) => _SubEventTile(
                          sub: sub,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EventDetailPage(eventId: sub.id),
                            ),
                          ),
                        )),
                  const SizedBox(height: 24),

                  _SectionHeader(
                      icon: Icons.attach_file_rounded,
                      title: '附件',
                      count: event.attachments.length,
                      action: TextButton.icon(
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('添加'),
                        onPressed: () => _pickAttachment(context),
                      )),
                  const SizedBox(height: 8),
                  if (event.attachments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('暂无附件',
                            style: TextStyle(
                                color: colorScheme.outline, fontSize: 14)),
                      ),
                    )
                  else
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: event.attachments.map((att) {
                          return Column(
                            children: [
                              AttachmentTile(
                                attachment: att,
                                onTap: () => _openAttachment(context, att.filePath),
                                onDelete: () => _confirmDeleteAttachment(
                                    context, att),
                              ),
                              if (att != event.attachments.last)
                                const Divider(height: 1, indent: 16),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBackground() {
    if (event.backgroundImagePath != null) {
      return SizedBox.expand(
        child: Image.file(
          File(event.backgroundImagePath!),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _colorBackground(),
        ),
      );
    }
    return _colorBackground();
  }

  Widget _colorBackground() {
    Color color;
    try {
      final hex = event.themeColor.replaceAll('#', '');
      color = Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      color = const Color(0xFF5C6BC0);
    }
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, Colors.black, 0.4)!],
        ),
      ),
    );
  }

  Widget _buildCountdownHero(
      BuildContext context, int days, ColorScheme colorScheme) {
    String label;
    String sublabel;
    Color color;

    if (days == 0) {
      label = '就是今天！';
      sublabel = '这个重要的日子终于到了';
      color = Colors.orange;
    } else if (days > 0) {
      label = '$days';
      sublabel = '天后';
      color = colorScheme.primary;
    } else {
      label = '${-days}';
      sublabel = '天前';
      color = colorScheme.secondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          if (days != 0)
            Text(
              label,
              style: TextStyle(
                  fontSize: 72,
                  fontWeight: FontWeight.w700,
                  color: color,
                  height: 1),
            ),
          const SizedBox(width: 8),
          Text(
            days == 0 ? label : sublabel,
            style: TextStyle(
                fontSize: 20, color: color, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAttachment(BuildContext context) async {
    final result = await fp.FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: fp.FileType.custom,
      allowedExtensions: [
        'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic',
        'mp4', 'mov', 'avi', 'mkv', 'wmv',
        'pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt',
        'mp3', 'aac', 'wav', 'flac', 'm4a',
      ],
    );
    if (result == null) return;

    for (final file in result.files) {
      if (file.path == null) continue;
      final att = await FileService.instance.saveAttachment(
          sourcePath: file.path!, eventId: event.id);
      await ref.read(eventDetailProvider(event.id).notifier).addAttachment(att);
    }
  }

  Future<void> _openAttachment(BuildContext context, String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('文件不存在')),
        );
        return;
      }

      if (Platform.isAndroid || Platform.isIOS) {
        // 移动端使用 open_filex（自动处理 FileProvider 和 MIME 类型）
        final result = await OpenFilex.open(path);
        if (result.type != ResultType.done && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('无法打开文件: ${result.message}')),
          );
        }
      } else if (Platform.isWindows) {
        // Windows: 使用 cmd /c start 打开文件
        await Process.start('cmd', ['/c', 'start', '', path]);
      } else if (Platform.isLinux) {
        await Process.start('xdg-open', [path]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [path]);
      } else {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('文件路径: $path')),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('打开文件失败: $e')),
      );
    }
  }

  Future<void> _confirmDeleteAttachment(
      BuildContext context, dynamic att) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除附件'),
        content: Text('确定删除「${att.fileName}」？此操作不可撤销。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref
          .read(eventDetailProvider(event.id).notifier)
          .deleteAttachment(att);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.red),
        title: const Text('确认删除'),
        content: Text(
            '删除「${event.title}」后，其子倒数日和所有附件也将被一并删除，此操作不可撤销。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(eventsProvider.notifier).deleteEvent(event.id);
      // 如果删除的是子倒数日，刷新父事件详情
      if (event.parentId != null) {
        await ref.read(eventDetailProvider(event.parentId!).notifier).refresh();
      }
      if (context.mounted) {
        Navigator.of(context).pop(); // 返回上一页
      }
    }
  }
}

class _SubEventSortToggle extends ConsumerWidget {
  final String eventId;

  const _SubEventSortToggle({required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sortAsync = ref.watch(subEventSortAscendingProvider);

    return sortAsync.when(
      data: (ascending) => IconButton(
        icon: Icon(
          ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: 18,
        ),
        tooltip: ascending ? '日期由早到晚（过去→未来）' : '日期由晚到早（未来→过去）',
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        onPressed: () async {
          final newVal = await ref.read(subEventSortAscendingProvider.notifier).toggle();
          ref.read(eventDetailProvider(eventId).notifier).applySort(newVal);
        },
      ),
      loading: () => const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final int count;
  final Widget? action;

  const _SectionHeader(
      {required this.icon,
      required this.title,
      required this.count,
      this.action});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Text(title,
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text('$count',
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600)),
        ),
        const Spacer(),
        if (action != null) action!,
      ],
    );
  }
}

class _SubEventTile extends StatelessWidget {
  final EventModel sub;
  final VoidCallback onTap;

  const _SubEventTile({required this.sub, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final days = sub.daysRemaining;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          child: Icon(Icons.event_rounded,
              size: 18, color: colorScheme.onPrimaryContainer),
        ),
        title: Text(sub.title,
            style: const TextStyle(
                fontWeight: FontWeight.w500, fontSize: 14)),
        subtitle: Text(
          '${sub.targetDate.year}-${sub.targetDate.month}-${sub.targetDate.day}',
          style: TextStyle(fontSize: 12, color: colorScheme.outline),
        ),
        trailing: _DaysChip(days: days),
      ),
    );
  }
}

class _DaysChip extends StatelessWidget {
  final int days;
  const _DaysChip({required this.days});

  @override
  Widget build(BuildContext context) {
    String text;
    Color color;
    final colorScheme = Theme.of(context).colorScheme;

    if (days == 0) {
      text = '今天';
      color = Colors.orange;
    } else if (days > 0) {
      text = '还有 $days 天';
      color = colorScheme.primary;
    } else {
      text = '已过 ${-days} 天';
      color = colorScheme.outline;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(text,
          style: TextStyle(
              fontSize: 11, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
