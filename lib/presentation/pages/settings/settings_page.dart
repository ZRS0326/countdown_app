// lib/presentation/pages/settings/settings_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/event_providers.dart';
import '../../../data/services/file_service.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeModeAsync = ref.watch(themeModeProvider);
    final currentMode =
        themeModeAsync.when(data: (v) => v, loading: () => 'system', error: (_, __) => 'system');

    ref.listen<AsyncValue<ClearCacheResult?>>(clearCacheProvider, (_, next) {
      next.whenOrNull(
        data: (result) {
          if (result == null) return;
          if (result.directoryNotFound) {
            _showSnackBar(context, '导出目录不存在');
            return;
          }
          if (result.failedCount == 0) {
            _showSnackBar(context, '已清除 ${result.deletedCount} 个缓存文件');
          } else {
            _showSnackBar(
              context,
              '已清除 ${result.deletedCount} 个，失败 ${result.failedCount} 个',
              action: SnackBarAction(
                label: '详情',
                onPressed: () => _showErrorDetails(context, result.errors),
              ),
            );
          }
        },
        error: (err, _) => _showSnackBar(context, '清除缓存失败: $err'),
      );
    });

    final clearCacheAsync = ref.watch(clearCacheProvider);
    final isClearing = clearCacheAsync.isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          // ── 外观 ────────────────────────────────────────────────────────
          const _SectionTitle(title: '外观'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                _ThemeModeOption(
                  icon: Icons.brightness_auto_rounded,
                  label: '跟随系统',
                  value: 'system',
                  currentValue: currentMode,
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).setMode('system'),
                ),
                const Divider(height: 1, indent: 56),
                _ThemeModeOption(
                  icon: Icons.light_mode_rounded,
                  label: '浅色',
                  value: 'light',
                  currentValue: currentMode,
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).setMode('light'),
                ),
                const Divider(height: 1, indent: 56),
                _ThemeModeOption(
                  icon: Icons.dark_mode_rounded,
                  label: '深色',
                  value: 'dark',
                  currentValue: currentMode,
                  onTap: () =>
                      ref.read(themeModeProvider.notifier).setMode('dark'),
                ),
              ],
            ),
          ),

          // ── 数据管理 ────────────────────────────────────────────────────
          const _SectionTitle(title: '数据管理'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.cleaning_services_outlined),
              title: const Text('清除缓存'),
              subtitle: const Text('删除所有 .cdz 导出缓存文件'),
              trailing: isClearing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: isClearing
                  ? null
                  : () => _showClearCacheConfirm(context, ref),
            ),
          ),

          // ── 关于 ────────────────────────────────────────────────────────
          const _SectionTitle(title: '关于'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('版本'),
                  trailing: Text('1.2.0',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.outline)),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('数据格式版本'),
                  trailing: Text('v1.1',
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.outline)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showClearCacheConfirm(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清除缓存'),
        content: const Text('确定要删除所有 .cdz 导出缓存文件吗？此操作不可恢复。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(clearCacheProvider.notifier).clearCache();
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        duration: action != null ? const Duration(seconds: 5) : const Duration(seconds: 2),
      ),
    );
  }

  void _showErrorDetails(BuildContext context, List<String> errors) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('错误详情'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: errors.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(errors[i], style: const TextStyle(fontSize: 13)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _ThemeModeOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String currentValue;
  final VoidCallback onTap;

  const _ThemeModeOption({
    required this.icon,
    required this.label,
    required this.value,
    required this.currentValue,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = currentValue == value;
    return ListTile(
      leading: Icon(icon,
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : null),
      title: Text(label,
          style: TextStyle(
              fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.normal)),
      trailing: isSelected
          ? Icon(Icons.check_circle_rounded,
              color: Theme.of(context).colorScheme.primary)
          : null,
      onTap: onTap,
    );
  }
}
