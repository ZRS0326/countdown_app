// lib/presentation/pages/home/home_page.dart
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/services/export_service.dart';
import '../../../data/services/cloud_sync_service.dart';
import '../../../data/services/widget_service.dart';
import '../../providers/event_providers.dart';
import '../../widgets/countdown_card.dart';
import '../../widgets/import_diff_dialog.dart';
import '../event_detail/event_detail_page.dart';
import '../event_edit/event_edit_page.dart';
import '../settings/settings_page.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(eventsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('倒数日',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 22)),
        titleSpacing: 12,
        actions: [
          _SortToggleButton(),
          IconButton(
            icon: const Icon(Icons.file_download_outlined, size: 20),
            tooltip: '导入数据',
            onPressed: _importData,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          IconButton(
            icon: const Icon(Icons.file_upload_outlined, size: 20),
            tooltip: '导出数据',
            onPressed: _exportData,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_upload_outlined, size: 20),
            tooltip: '上传到云端',
            onPressed: _cloudUpload,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          IconButton(
            icon: const Icon(Icons.cloud_download_outlined, size: 20),
            tooltip: '从云端下载',
            onPressed: _cloudDownload,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 20),
            tooltip: '设置',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: eventsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('加载失败: $err')),
        data: (events) {
          if (events.isEmpty) {
            return _buildEmptyState(context);
          }
          return RefreshIndicator(
            onRefresh: () => ref.read(eventsProvider.notifier).refresh(),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  sliver: SliverList.separated(
                    itemCount: events.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final event = events[index];
                      return SizedBox(
                        height: 180,
                        child: CountdownCard(
                          event: event,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EventDetailPage(eventId: event.id),
                            ),
                          ),
                          onLongPress: () => _showEventMenu(event.id, event.title, event.isPinned, event),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EventEditPage()),
        ).then((_) => ref.read(eventsProvider.notifier).refresh()),
        icon: const Icon(Icons.add_rounded),
        label: const Text('新建倒数日'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_note_rounded,
              size: 72,
              color: Theme.of(context).colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text(
            '还没有倒数日',
            style: TextStyle(
              fontSize: 18,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '点击右下角按钮，开始记录重要的日子',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }

  void _showEventMenu(String id, String title, bool isPinned, dynamic event) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(isPinned
                  ? Icons.push_pin_outlined
                  : Icons.push_pin_rounded),
              title: Text(isPinned ? '取消置顶' : '置顶'),
              onTap: () {
                Navigator.pop(ctx);
                ref.read(eventsProvider.notifier).togglePin(id, !isPinned);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('编辑'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => EventEditPage(eventId: id)),
                ).then((_) => ref.read(eventsProvider.notifier).refresh());
              },
            ),
            // 仅 Android 显示"添加到桌面"
            if (Platform.isAndroid)
              ListTile(
                leading: const Icon(Icons.widgets_outlined),
                title: const Text('添加到桌面'),
                subtitle: const Text('添加为桌面小组件', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  WidgetService.instance.updateWidget(event);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('小组件已更新，请从桌面小组件列表添加')),
                  );
                },
              ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error),
              title: Text('删除',
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.error)),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDelete(id, title);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(String id, String title) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('删除「$title」后，其子倒数日和所有附件也将被一并删除，此操作不可撤销。'),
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
      await ref.read(eventsProvider.notifier).deleteEvent(id);
    }
  }

  Future<void> _exportData() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      messenger.showSnackBar(
          const SnackBar(content: Text('正在导出，请稍候…')));
      final path = await ExportService.instance.exportAll();
      messenger.hideCurrentSnackBar();
      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
          title: const Text('导出成功'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('数据备份文件已保存至：'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  path,
                  style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('关闭')),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Share.shareXFiles([XFile(path)], text: '倒数日数据备份');
              },
              icon: const Icon(Icons.share_rounded, size: 18),
              label: const Text('分享'),
            ),
          ],
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('导出失败: $e')));
    }
  }

  Future<void> _importData() async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final isAndroid = Platform.isAndroid;

      final result = await FilePicker.platform.pickFiles(
        type: isAndroid ? FileType.any : FileType.custom,
        allowedExtensions: isAndroid ? null : ['cdz'],
        allowMultiple: false,
        lockParentWindow: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final filePath = file.path;

      final String ext;
      if (filePath != null && filePath.isNotEmpty) {
        ext = filePath.toLowerCase().split('.').last;
      } else if (file.name.contains('.')) {
        ext = file.name.toLowerCase().split('.').last;
      } else {
        ext = '';
      }

      if (ext != 'cdz') {
        messenger.showSnackBar(
          const SnackBar(content: Text('请选择 .cdz 格式的备份文件')),
        );
        return;
      }

      if (!mounted) return;
      messenger.showSnackBar(
          const SnackBar(content: Text('正在分析导入数据…')));

      // 1. 读取文件字节
      final List<int> bytes;
      if (filePath != null && filePath.isNotEmpty) {
        bytes = await File(filePath).readAsBytes();
      } else if (file.bytes != null) {
        bytes = file.bytes!;
      } else {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          const SnackBar(content: Text('无法读取文件内容')),
        );
        return;
      }

      // 2. 分析差异（不写入数据库）
      final analysis = await ExportService.instance.analyzeImport(bytes);
      messenger.hideCurrentSnackBar();

      // 3. 如果有删除项，弹窗让用户确认
      List<String> idsToDelete = [];
      if (analysis.hasRemovals && mounted) {
        final selected = await ImportDiffDialog.show(context, analysis.roots);
        if (selected == null) return; // 用户点击取消
        idsToDelete = selected;
      }

      if (!mounted) return;
      messenger.showSnackBar(
          const SnackBar(content: Text('正在执行导入…')));

      // 4. 执行实际导入
      final importResult = await ExportService.instance.executeImport(
        analysis,
        idsToDelete: idsToDelete,
      );

      await ref.read(eventsProvider.notifier).refresh();
      ref.read(dataChangeProvider.notifier).state++;
      messenger.hideCurrentSnackBar();

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
          title: const Text('导入完成'),
          content: Text(
            '新增 ${importResult.eventsImported} 个倒数日，'
            '更新 ${importResult.eventsUpdated} 个倒数日，'
            '${importResult.attachmentsImported} 个附件。'
            '${importResult.errors.isNotEmpty ? "\n\n出现 ${importResult.errors.length} 个错误，部分内容可能未完整导入。" : ""}',
          ),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('确定')),
          ],
        ),
      );
    } catch (e) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(SnackBar(content: Text('导入失败: $e')));
    }
  }

  Future<void> _cloudUpload() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => _CloudSyncDialog(isUpload: true),
    );
    if (result == null) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('正在上传到云端…'), duration: Duration(minutes: 5)));

    final syncResult = await CloudSyncService.instance.upload(
      result['password']!,
      result['syncId']!,
    );

    messenger.hideCurrentSnackBar();
    if (!mounted) return;
    messenger.showSnackBar(SnackBar(
      content: Text(syncResult.message),
      backgroundColor: syncResult.success ? Colors.green : Colors.red,
    ));
  }

  Future<void> _cloudDownload() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => _CloudSyncDialog(isUpload: false),
    );
    if (result == null) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('正在从云端下载…'), duration: Duration(minutes: 5)));

    // 1. 下载并解密
    final downloadData = await CloudSyncService.instance.downloadBytes(
      result['password']!,
      result['syncId']!,
    );

    messenger.hideCurrentSnackBar();
    if (!mounted) return;

    if (!downloadData.success) {
      messenger.showSnackBar(SnackBar(
        content: Text(downloadData.error!),
        backgroundColor: Colors.red,
      ));
      return;
    }

    // 2. 分析差异（和本地导入一样的逻辑）
    messenger.showSnackBar(const SnackBar(content: Text('正在分析数据…')));
    final analysis = await ExportService.instance.analyzeImport(downloadData.bytes!);
    messenger.hideCurrentSnackBar();

    // 3. 如果有删除项，弹窗让用户确认
    List<String> idsToDelete = [];
    if (analysis.hasRemovals && mounted) {
      final selected = await ImportDiffDialog.show(context, analysis.roots);
      if (selected == null) return; // 用户取消
      idsToDelete = selected;
    }

    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text('正在执行导入…')));

    // 4. 执行实际导入
    final importResult = await ExportService.instance.executeImport(
      analysis,
      idsToDelete: idsToDelete,
    );

    await ref.read(eventsProvider.notifier).refresh();
    ref.read(dataChangeProvider.notifier).state++;
    messenger.hideCurrentSnackBar();

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
        title: const Text('云端下载完成'),
        content: Text(
          '新增 ${importResult.eventsImported} 个倒数日，'
          '更新 ${importResult.eventsUpdated} 个倒数日，'
          '${importResult.attachmentsImported} 个附件。'
          '${importResult.errors.isNotEmpty ? "\n\n出现 ${importResult.errors.length} 个错误。" : ""}',
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('确定')),
        ],
      ),
    );
  }
}

/// 云端同步弹窗（输入同步ID和密码）
class _CloudSyncDialog extends StatefulWidget {
  final bool isUpload;
  const _CloudSyncDialog({required this.isUpload});

  @override
  State<_CloudSyncDialog> createState() => _CloudSyncDialogState();
}

class _CloudSyncDialogState extends State<_CloudSyncDialog> {
  final _syncIdController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _syncIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isUpload ? '上传到云端' : '从云端下载'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _syncIdController,
            decoration: const InputDecoration(
              labelText: '同步ID',
              hintText: '自定义标识，如：myphone',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _passwordController,
            obscureText: true,
            decoration: InputDecoration(
              labelText: '密码',
              hintText: widget.isUpload ? '设置加密密码' : '输入解密密码',
              border: const OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            final syncId = _syncIdController.text.trim();
            final password = _passwordController.text;
            if (syncId.isEmpty || password.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('请填写同步ID和密码')),
              );
              return;
            }
            Navigator.pop(context, {'syncId': syncId, 'password': password});
          },
          child: Text(widget.isUpload ? '上传' : '下载'),
        ),
      ],
    );
  }
}

class _SortToggleButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sortAsync = ref.watch(homeSortAscendingProvider);

    return sortAsync.when(
      data: (ascending) => IconButton(
        icon: Icon(
          ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
        ),
        tooltip: ascending ? '日期由早到晚（过去→未来）' : '日期由晚到早（未来→过去）',
        onPressed: () async {
          final newVal = await ref.read(homeSortAscendingProvider.notifier).toggle();
          ref.read(eventsProvider.notifier).applySort(newVal);
        },
      ),
      loading: () => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
