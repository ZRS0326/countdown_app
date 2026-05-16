// lib/presentation/widgets/import_diff_dialog.dart
import 'package:flutter/material.dart';
import '../../data/models/import_diff_model.dart';

/// 导入差异确认弹窗
/// 返回用户选中的待删除 ID 列表
class ImportDiffDialog extends StatefulWidget {
  final List<ImportDiffNode> roots;

  const ImportDiffDialog({super.key, required this.roots});

  @override
  State<ImportDiffDialog> createState() => _ImportDiffDialogState();

  static Future<List<String>?> show(BuildContext context, List<ImportDiffNode> roots) {
    return showDialog<List<String>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ImportDiffDialog(roots: roots),
    );
  }
}

class _ImportDiffDialogState extends State<ImportDiffDialog> {
  late final List<ImportDiffNode> _roots;
  late final Map<String, ImportDiffNode> _parentMap;

  @override
  void initState() {
    super.initState();
    _roots = widget.roots;
    _parentMap = {};
    _buildParentMap(_roots);
  }

  void _buildParentMap(List<ImportDiffNode> nodes, [ImportDiffNode? parent]) {
    for (final node in nodes) {
      if (parent != null) {
        _parentMap[node.id] = parent;
      }
      _buildParentMap(node.children, node);
    }
  }

  int get _selectedRemoveCount {
    int count = 0;
    for (final root in _roots) {
      count += root.selectedRemoveCount;
    }
    return count;
  }

  int get _totalRemoveCount {
    int count = 0;
    for (final root in _roots) {
      count += root.totalRemoveCount;
    }
    return count;
  }

  /// 收集所有被选中的 remove ID
  List<String> _collectSelectedRemoveIds() {
    final ids = <String>[];
    for (final root in _roots) {
      _collectIds(root, ids);
    }
    return ids;
  }

  void _collectIds(ImportDiffNode node, List<String> ids) {
    if (node.isRemovable && node.isSelected) {
      ids.add(node.id);
    }
    for (final child in node.children) {
      _collectIds(child, ids);
    }
  }

  /// 切换节点选中状态，级联子节点，同时向上取消父节点
  void _toggleNode(ImportDiffNode node, bool? value) {
    if (!node.isRemovable) return;
    final selected = value ?? false;
    setState(() {
      node.isSelected = selected;
      // 勾选父项时，默认选择所有子项
      if (selected) {
        _cascadeChildren(node, true);
      } else {
        // 取消子项时，父项也自动取消选择
        _cascadeChildren(node, false);
        _uncascadeParent(node);
      }
    });
  }

  void _cascadeChildren(ImportDiffNode node, bool selected) {
    for (final child in node.children) {
      if (child.isRemovable) {
        child.isSelected = selected;
        _cascadeChildren(child, selected);
      }
    }
  }

  void _uncascadeParent(ImportDiffNode node) {
    final parent = _parentMap[node.id];
    if (parent == null) return;
    if (parent.isRemovable && parent.isSelected) {
      parent.isSelected = false;
      _uncascadeParent(parent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasRemovals = _totalRemoveCount > 0;

    return AlertDialog(
      title: const Text('导入数据对比'),
      content: SizedBox(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.55,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '新增/更新的内容将直接覆盖；以下勾选的内容将被删除。',
              style: TextStyle(fontSize: 13, color: colorScheme.outline),
            ),
            const SizedBox(height: 8),
            if (hasRemovals)
              Text(
                '已选择删除 $_selectedRemoveCount / $_totalRemoveCount 项',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                itemCount: _roots.length,
                itemBuilder: (_, index) => _buildNode(_roots[index], 0),
              ),
            ),
          ],
        ),
      ),
      actions: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('取消'),
            ),
            if (hasRemovals)
              TextButton(
                onPressed: () {
                  // 忽略 = 不删除任何内容，返回空列表
                  Navigator.of(context).pop(<String>[]);
                },
                child: const Text('忽略'),
              ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: hasRemovals ? Colors.red : null,
                foregroundColor: hasRemovals ? Colors.white : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              ),
              onPressed: () {
                final ids = _collectSelectedRemoveIds();
                Navigator.of(context).pop(ids);
              },
              child: Text(
                  hasRemovals ? '删除确定 ($_selectedRemoveCount)' : '确定导入'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNode(ImportDiffNode node, int depth) {
    final colorScheme = Theme.of(context).colorScheme;
    final indent = depth * 20.0;

    // 操作对应的图标和颜色
    final (actionIcon, actionColor, label) = switch (node.action) {
      DiffAction.add => (Icons.add_circle_rounded, Colors.green, '新增'),
      DiffAction.update => (Icons.update_rounded, Colors.orange, '更新'),
      DiffAction.remove => (Icons.remove_circle_rounded, Colors.red, '删除'),
      DiffAction.keep => (Icons.folder_outlined, null, ''),
    };

    // 节点类型图标
    final (typeIcon, typeColor) = switch (node.nodeType) {
      DiffNodeType.event => (Icons.event_note_rounded, colorScheme.primary),
      DiffNodeType.subEvent => (Icons.subdirectory_arrow_right_rounded, colorScheme.secondary),
      DiffNodeType.attachment => (Icons.attach_file_rounded, colorScheme.tertiary),
    };

    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (node.isRemovable)
                Checkbox(
                  value: node.isSelected,
                  onChanged: (v) => _toggleNode(node, v),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                )
              else
                const SizedBox(width: 12),
              Icon(typeIcon, size: 16, color: typeColor),
              const SizedBox(width: 4),
              Icon(actionIcon, size: 16, color: actionColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  node.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: depth == 0 ? FontWeight.w600 : FontWeight.normal,
                    color: node.action == DiffAction.remove
                        ? colorScheme.error
                        : colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (label.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: actionColor?.withValues(alpha: 0.8) ?? colorScheme.outline,
                  ),
                ),
              ],
              const SizedBox(width: 8),
            ],
          ),
          ...node.children.map((child) => _buildNode(child, depth + 1)),
        ],
      ),
    );
  }
}
