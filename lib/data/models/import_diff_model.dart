// lib/data/models/import_diff_model.dart
import 'event_model.dart';
import 'attachment_model.dart';

/// 导入差异操作类型
/// keep 表示仅作为容器展示，本身不会被删除
enum DiffAction { add, update, remove, keep }

/// 导入差异节点（树形结构）
class ImportDiffNode {
  final String id;
  final String name;
  final DiffAction action;
  final DiffNodeType nodeType;

  /// 仅 action == remove 时有效：是否选中删除
  bool isSelected;

  /// 子节点
  List<ImportDiffNode> children;

  /// 关联的原始数据（用于实际执行导入/删除）
  final EventModel? eventData;
  final AttachmentModel? attachmentData;

  ImportDiffNode({
    required this.id,
    required this.name,
    required this.action,
    required this.nodeType,
    this.isSelected = true,
    List<ImportDiffNode>? children,
    this.eventData,
    this.attachmentData,
  }) : children = children ?? [];

  bool get isLeaf => children.isEmpty;

  bool get isRemovable => action == DiffAction.remove;

  /// 当前节点及所有子节点中，被选中的 remove 项数量
  int get selectedRemoveCount {
    int count = isRemovable && isSelected ? 1 : 0;
    for (final child in children) {
      count += child.selectedRemoveCount;
    }
    return count;
  }

  /// 当前节点及所有子节点中，remove 项总数
  int get totalRemoveCount {
    int count = isRemovable ? 1 : 0;
    for (final child in children) {
      count += child.totalRemoveCount;
    }
    return count;
  }
}

enum DiffNodeType { event, subEvent, attachment }

/// 导入分析结果
class ImportAnalysisResult {
  /// 差异树根节点（虚拟根）
  final List<ImportDiffNode> roots;

  /// 是否有需要用户确认的删除项
  bool get hasRemovals {
    for (final root in roots) {
      if (root.totalRemoveCount > 0) return true;
      for (final child in root.children) {
        if (child.totalRemoveCount > 0) return true;
      }
    }
    return false;
  }

  /// 解析出的原始事件数据（用于后续执行导入）
  final List<Map<String, dynamic>> rawEvents;

  /// 压缩包 Archive（用于提取文件）
  final dynamic archive;

  const ImportAnalysisResult({
    required this.roots,
    required this.rawEvents,
    required this.archive,
  });
}
