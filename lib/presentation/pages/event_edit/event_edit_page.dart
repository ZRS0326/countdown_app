// lib/presentation/pages/event_edit/event_edit_page.dart
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../data/models/event_model.dart';
import '../../../data/repositories/event_repository.dart';
import '../../../data/services/file_service.dart';
import '../../providers/event_providers.dart';

class EventEditPage extends ConsumerStatefulWidget {
  final String? eventId;   // null = 新建主事件
  final String? parentId;  // 非 null = 新建子事件

  const EventEditPage({super.key, this.eventId, this.parentId});

  @override
  ConsumerState<EventEditPage> createState() => _EventEditPageState();
}

class _EventEditPageState extends ConsumerState<EventEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  DateTime _selectedDate = DateTime.now().add(const Duration(days: 7));
  String _themeColor = '#5C6BC0';
  String? _backgroundImagePath;
  bool _isPinned = false;
  bool _isLoading = false;

  EventModel? _existingEvent;

  final _colorOptions = [
    '#5C6BC0', '#42A5F5', '#26A69A', '#66BB6A',
    '#FFA726', '#EF5350', '#EC407A', '#AB47BC',
    '#78909C', '#8D6E63',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.eventId != null) {
      _loadEvent();
    }
  }

  Future<void> _loadEvent() async {
    final event = await EventRepository.instance.getEventById(widget.eventId!);
    if (event != null && mounted) {
      setState(() {
        _existingEvent = event;
        _titleController.text = event.title;
        _descController.text = event.description ?? '';
        _selectedDate = event.targetDate;
        _themeColor = event.themeColor;
        _backgroundImagePath = event.backgroundImagePath;
        _isPinned = event.isPinned;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.eventId != null;
    final isSub = widget.parentId != null;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing
            ? '编辑倒数日'
            : isSub
                ? '新建子倒数日'
                : '新建倒数日'),
        actions: [
          if (_isLoading)
            const Center(
                child: Padding(
                    padding: EdgeInsets.only(right: 16),
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))))
          else
            FilledButton(
              onPressed: _save,
              child: const Text('保存'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 背景预览 + 选择按钮
            _buildBackgroundPicker(theme),
            const SizedBox(height: 24),

            // 标题
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: '倒数日名称 *',
                hintText: '例如：高考、生日、纪念日',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              maxLength: 50,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? '请输入倒数日名称' : null,
            ),
            const SizedBox(height: 16),

            // 描述
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
              maxLines: 3,
              maxLength: 200,
            ),
            const SizedBox(height: 16),

            // 目标日期
            _buildDatePicker(theme),
            const SizedBox(height: 24),

            // 主题色
            _buildColorPicker(theme),
            const SizedBox(height: 16),

            // 置顶开关（仅主事件）
            if (!isSub)
              SwitchListTile(
                value: _isPinned,
                onChanged: (v) => setState(() => _isPinned = v),
                title: const Text('置顶显示'),
                secondary: const Icon(Icons.push_pin_rounded),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.colorScheme.outlineVariant)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundPicker(ThemeData theme) {
    return GestureDetector(
      onTap: _pickBackground,
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: theme.colorScheme.surfaceContainerHighest,
          border: Border.all(
              color: theme.colorScheme.outlineVariant, style: BorderStyle.solid),
          image: _backgroundImagePath != null
              ? DecorationImage(
                  image: FileImage(File(_backgroundImagePath!)),
                  fit: BoxFit.cover)
              : null,
        ),
        child: Stack(
          children: [
            if (_backgroundImagePath != null)
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.black.withValues(alpha: 0.3),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _backgroundImagePath != null
                        ? Icons.edit_rounded
                        : Icons.add_photo_alternate_outlined,
                    size: 36,
                    color: _backgroundImagePath != null
                        ? Colors.white
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _backgroundImagePath != null ? '更换背景图片' : '点击设置背景图片',
                    style: TextStyle(
                      color: _backgroundImagePath != null
                          ? Colors.white
                          : theme.colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (_backgroundImagePath != null)
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: () =>
                      setState(() => _backgroundImagePath = null),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle),
                    child: const Icon(Icons.close_rounded,
                        size: 16, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDatePicker(ThemeData theme) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border:
              Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_month_rounded,
                color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('目标日期 *',
                      style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.outline)),
                  const SizedBox(height: 2),
                  Text(
                    '${_selectedDate.year} 年 ${_selectedDate.month} 月 ${_selectedDate.day} 日',
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Text(
              _daysHint(),
              style: TextStyle(
                  fontSize: 13, color: theme.colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }

  String _daysHint() {
    final today = DateTime(DateTime.now().year, DateTime.now().month,
        DateTime.now().day);
    final target = DateTime(
        _selectedDate.year, _selectedDate.month, _selectedDate.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return '就是今天';
    if (diff > 0) return '还有 $diff 天';
    return '已过 ${-diff} 天';
  }

  Widget _buildColorPicker(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('主题色',
            style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _colorOptions.map((hex) {
            Color color;
            try {
              color = Color(int.parse('FF${hex.replaceAll("#", "")}',
                  radix: 16));
            } catch (_) {
              color = Colors.grey;
            }
            final isSelected = _themeColor == hex;
            return GestureDetector(
              onTap: () => setState(() => _themeColor = hex),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected
                        ? theme.colorScheme.onSurface
                        : Colors.transparent,
                    width: 2.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                              color: color.withValues(alpha: 0.5),
                              blurRadius: 8,
                              offset: const Offset(0, 2))
                        ]
                      : null,
                ),
                child: isSelected
                    ? const Icon(Icons.check_rounded,
                        size: 18, color: Colors.white)
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _pickBackground() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result?.files.single.path != null) {
      setState(() => _backgroundImagePath = result!.files.single.path);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // 处理背景图
      String? savedBgPath;
      if (_backgroundImagePath != null) {
        // 如果是新选的图片（不是已存储的）
        final isNewImage = _existingEvent == null ||
            _backgroundImagePath != _existingEvent!.backgroundImagePath;
        if (isNewImage) {
          // 先删除旧背景图，再保存新图，避免同名文件被覆盖后又被删除
          if (_existingEvent?.backgroundImagePath != null) {
            await FileService.instance
                .deleteBackgroundImage(_existingEvent!.backgroundImagePath);
          }
          final eventId = _existingEvent?.id ?? const Uuid().v4();
          savedBgPath = await FileService.instance.saveBackgroundImage(
              _backgroundImagePath!, eventId);
        } else {
          savedBgPath = _backgroundImagePath;
        }
      } else if (_existingEvent?.backgroundImagePath != null) {
        // 用户主动清除了背景图
        await FileService.instance
            .deleteBackgroundImage(_existingEvent!.backgroundImagePath);
      }

      final now = DateTime.now();
      final uuid = const Uuid();

      if (_existingEvent != null) {
        // 编辑模式
        final updated = _existingEvent!.copyWith(
          title: _titleController.text.trim(),
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          targetDate: _selectedDate,
          backgroundImagePath: savedBgPath,
          themeColor: _themeColor,
          isPinned: _isPinned,
          updatedAt: now,
        );
        await ref.read(eventsProvider.notifier).updateEvent(updated);
      } else {
        // 新建模式
        final event = EventModel(
          id: uuid.v4(),
          parentId: widget.parentId,
          title: _titleController.text.trim(),
          description: _descController.text.trim().isEmpty
              ? null
              : _descController.text.trim(),
          targetDate: _selectedDate,
          backgroundImagePath: savedBgPath,
          themeColor: _themeColor,
          isPinned: _isPinned,
          createdAt: now,
          updatedAt: now,
        );
        await ref.read(eventsProvider.notifier).addEvent(event);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('保存失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}
