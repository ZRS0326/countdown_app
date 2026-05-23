// lib/data/services/cloud_sync_service.dart
// 云端同步服务：通过 Gitee API 实现加密上传/下载
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as encrypt_pkg;
import 'package:http/http.dart' as http;

import 'export_service.dart';

class CloudSyncService {
  CloudSyncService._();
  static final CloudSyncService instance = CloudSyncService._();

  static const String _token = 'f6a757b9efdcdf9cc7fcd0a304b9f27e';
  static const String _owner = 'zhangrs326';
  static const String _repo = 'chutdowndatas';
  static const String _branch = 'master';
  static const String _baseUrl = 'https://gitee.com/api/v5';
  // Gitee 单文件限制约 1MB (Base64 后)，原始数据控制在 700KB 以内
  static const int _chunkSize = 700 * 1024;

  /// 上传数据到云端
  /// [password] 加密密码
  /// [syncId] 同步标识（用于多设备识别同一份数据）
  Future<CloudSyncResult> upload(String password, String syncId) async {
    try {
      // 1. 导出数据为 bytes（和本地导出一样的逻辑）
      final exportBytes = await ExportService.instance.exportAllToBytes();

      // 2. 用密码 AES 加密
      final encryptedBytes = _encrypt(Uint8List.fromList(exportBytes), password);

      // 3. 分片上传
      final totalChunks = (encryptedBytes.length / _chunkSize).ceil();
      final manifest = <String, dynamic>{
        'sync_id': syncId,
        'total_chunks': totalChunks,
        'total_size': encryptedBytes.length,
        'created_at': DateTime.now().toIso8601String(),
        'checksum': md5.convert(encryptedBytes).toString(),
      };

      // 上传每个分片
      for (var i = 0; i < totalChunks; i++) {
        final start = i * _chunkSize;
        final end = min(start + _chunkSize, encryptedBytes.length);
        final chunk = encryptedBytes.sublist(start, end);
        final chunkPath = 'data/$syncId/chunk_${i.toString().padLeft(3, '0')}';

        await _uploadFile(chunkPath, chunk, '上传分片 ${i + 1}/$totalChunks');
      }

      // 上传 manifest
      final manifestPath = 'data/$syncId/manifest.json';
      final manifestBytes = utf8.encode(jsonEncode(manifest));
      await _uploadFile(manifestPath, Uint8List.fromList(manifestBytes), '上传清单');

      return CloudSyncResult(success: true, message: '上传成功（$totalChunks 个分片）');
    } catch (e) {
      return CloudSyncResult(success: false, message: '上传失败: $e');
    }
  }

  /// 从云端下载并解密数据，返回原始 bytes（不执行导入）
  /// 调用方拿到 bytes 后可以走本地导入的完整流程（差异分析+确认）
  Future<CloudDownloadData> downloadBytes(String password, String syncId) async {
    try {
      // 1. 下载 manifest
      final manifestPath = 'data/$syncId/manifest.json';
      final manifestBytes = await _downloadFile(manifestPath);
      if (manifestBytes == null) {
        return CloudDownloadData(error: '未找到云端数据，请检查同步ID');
      }

      final manifest = jsonDecode(utf8.decode(manifestBytes)) as Map<String, dynamic>;
      final totalChunks = manifest['total_chunks'] as int;
      final checksum = manifest['checksum'] as String;

      // 2. 下载所有分片
      final chunks = <Uint8List>[];
      for (var i = 0; i < totalChunks; i++) {
        final chunkPath = 'data/$syncId/chunk_${i.toString().padLeft(3, '0')}';
        final chunkData = await _downloadFile(chunkPath);
        if (chunkData == null) {
          return CloudDownloadData(error: '分片 ${i + 1} 下载失败');
        }
        chunks.add(chunkData);
      }

      // 3. 合并分片
      final totalLength = chunks.fold<int>(0, (sum, c) => sum + c.length);
      final encryptedBytes = Uint8List(totalLength);
      var offset = 0;
      for (final chunk in chunks) {
        encryptedBytes.setRange(offset, offset + chunk.length, chunk);
        offset += chunk.length;
      }

      // 4. 校验完整性
      final actualChecksum = md5.convert(encryptedBytes).toString();
      if (actualChecksum != checksum) {
        return CloudDownloadData(error: '数据校验失败，文件可能损坏');
      }

      // 5. 用密码解密
      Uint8List decryptedBytes;
      try {
        decryptedBytes = _decrypt(encryptedBytes, password);
      } catch (e) {
        return CloudDownloadData(error: '密码错误');
      }

      // 6. 验证解密后的数据是否为有效 zip (PK 头)
      if (decryptedBytes.length < 4 || decryptedBytes[0] != 0x50 || decryptedBytes[1] != 0x4B) {
        return CloudDownloadData(error: '密码错误（解密数据无效）');
      }

      return CloudDownloadData(bytes: decryptedBytes);
    } catch (e) {
      return CloudDownloadData(error: '下载失败: $e');
    }
  }

  /// 检查云端是否存在数据
  Future<bool> checkExists(String syncId) async {
    final manifestPath = 'data/$syncId/manifest.json';
    final url = '$_baseUrl/repos/$_owner/$_repo/contents/$manifestPath?access_token=$_token&ref=$_branch';
    final resp = await http.get(Uri.parse(url));
    return resp.statusCode == 200;
  }

  // ── 内部方法 ──────────────────────────────────────────────────────────────

  Future<void> _uploadFile(String path, Uint8List data, String message) async {
    final b64Content = base64Encode(data);
    final url = '$_baseUrl/repos/$_owner/$_repo/contents/$path';

    // 先检查文件是否已存在（需要 sha 来更新）
    String? existingSha;
    try {
      final checkResp = await http.get(Uri.parse('$url?access_token=$_token&ref=$_branch'));
      if (checkResp.statusCode == 200) {
        final decoded = jsonDecode(checkResp.body);
        // Gitee 返回单个文件时是 Map，返回目录时是 List
        if (decoded is Map<String, dynamic>) {
          existingSha = decoded['sha'] as String?;
        }
      }
    } catch (_) {
      // 检查失败，当作新文件处理
    }

    Map<String, dynamic> body = {
      'access_token': _token,
      'content': b64Content,
      'message': message,
      'branch': _branch,
    };

    http.Response resp;
    if (existingSha != null) {
      body['sha'] = existingSha;
      resp = await http.put(Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body));
    } else {
      resp = await http.post(Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body));
    }

    if (resp.statusCode != 200 && resp.statusCode != 201) {
      final errMsg = resp.body.length > 200 ? resp.body.substring(0, 200) : resp.body;
      throw Exception('Gitee API (${resp.statusCode}): $errMsg');
    }
  }

  Future<Uint8List?> _downloadFile(String path) async {
    final url = '$_baseUrl/repos/$_owner/$_repo/contents/$path?access_token=$_token&ref=$_branch';
    final resp = await http.get(Uri.parse(url));
    if (resp.statusCode != 200) return null;

    final decoded = jsonDecode(resp.body);
    // Gitee 对单个文件返回 Map，对目录返回 List
    if (decoded is! Map<String, dynamic>) return null;
    final content = decoded['content'] as String?;
    if (content == null || content.isEmpty) return null;
    // Gitee 返回的 base64 可能有换行符
    return base64Decode(content.replaceAll('\n', '').replaceAll('\r', ''));
  }

  // ── 加密/解密 ─────────────────────────────────────────────────────────────

  Uint8List _encrypt(Uint8List data, String password) {
    final key = _deriveKey(password);
    final iv = encrypt_pkg.IV.fromSecureRandom(16);
    final encrypter = encrypt_pkg.Encrypter(encrypt_pkg.AES(key, mode: encrypt_pkg.AESMode.cbc));
    final encrypted = encrypter.encryptBytes(data, iv: iv);
    // 前 16 字节是 IV，后面是密文
    final result = Uint8List(16 + encrypted.bytes.length);
    result.setRange(0, 16, iv.bytes);
    result.setRange(16, result.length, encrypted.bytes);
    return result;
  }

  Uint8List _decrypt(Uint8List data, String password) {
    final key = _deriveKey(password);
    final iv = encrypt_pkg.IV(data.sublist(0, 16));
    final cipherBytes = data.sublist(16);
    final encrypter = encrypt_pkg.Encrypter(encrypt_pkg.AES(key, mode: encrypt_pkg.AESMode.cbc));
    final decrypted = encrypter.decryptBytes(encrypt_pkg.Encrypted(cipherBytes), iv: iv);
    return Uint8List.fromList(decrypted);
  }

  encrypt_pkg.Key _deriveKey(String password) {
    // 用 SHA-256 派生 32 字节 key
    final hash = sha256.convert(utf8.encode(password));
    return encrypt_pkg.Key(Uint8List.fromList(hash.bytes));
  }
}

class CloudSyncResult {
  final bool success;
  final String message;
  const CloudSyncResult({required this.success, required this.message});
}

class CloudDownloadData {
  final Uint8List? bytes;
  final String? error;
  const CloudDownloadData({this.bytes, this.error});
  bool get success => bytes != null;
}
