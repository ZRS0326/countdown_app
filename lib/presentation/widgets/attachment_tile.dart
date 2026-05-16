// lib/presentation/widgets/attachment_tile.dart
import 'dart:io';
import 'package:flutter/material.dart';

import '../../core/utils/file_type_util.dart';
import '../../data/models/attachment_model.dart';

class AttachmentTile extends StatelessWidget {
  final AttachmentModel attachment;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const AttachmentTile({
    super.key,
    required this.attachment,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: _buildLeading(context),
      title: Text(
        attachment.fileName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14),
      ),
      subtitle: attachment.fileSize != null
          ? Text(
              _formatSize(attachment.fileSize!),
              style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
            )
          : null,
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline_rounded, size: 20),
        color: theme.colorScheme.error,
        onPressed: onDelete,
      ),
      onTap: onTap,
    );
  }

  Widget _buildLeading(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (attachment.fileType == FileType.image) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Image.file(
            File(attachment.filePath),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _iconContainer(
                Icons.image_not_supported_rounded, colorScheme.primaryContainer),
          ),
        ),
      );
    }

    IconData icon;
    Color bg;
    switch (attachment.fileType) {
      case FileType.video:
        icon = Icons.videocam_rounded;
        bg = colorScheme.tertiaryContainer;
        break;
      case FileType.document:
        icon = Icons.description_rounded;
        bg = colorScheme.secondaryContainer;
        break;
      case FileType.audio:
        icon = Icons.audiotrack_rounded;
        bg = colorScheme.primaryContainer;
        break;
      default:
        icon = Icons.attach_file_rounded;
        bg = colorScheme.surfaceContainerHighest;
    }
    return _iconContainer(icon, bg);
  }

  Widget _iconContainer(IconData icon, Color bg) => Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 24),
      );

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
  }
}
