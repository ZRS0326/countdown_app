# 倒数日 APP — 鸿蒙（HarmonyOS）开发环境搭建与适配指南

## 一、环境搭建

### 1.1 安装 DevEco Studio

1. 下载地址：https://developer.huawei.com/consumer/cn/deveco-studio/
2. 安装 DevEco Studio **5.0+**（推荐最新版）
3. 安装时勾选 HarmonyOS SDK（API Version 10+ / HarmonyOS NEXT）

### 1.2 获取鸿蒙版 Flutter SDK

官方 Flutter 不支持鸿蒙，需要使用 **OpenHarmony SIG 社区维护的 Flutter 分支**：

```bash
# 创建鸿蒙 Flutter SDK 目录
mkdir C:\flutter_harmonyos
cd C:\flutter_harmonyos

# 克隆 OpenHarmony 适配版 Flutter SDK（选择稳定分支）
git clone -b oh-3.27.4-dev https://gitcode.com/openharmony-tpc/flutter_flutter.git
```

> **仓库地址备选**：
> - https://atomgit.com/openharmony-tpc/flutter_flutter （AtomGit 镜像）
> - https://gitee.com/openharmony-sig/flutter_flutter （Gitee 镜像）

### 1.3 配置环境变量

将以下路径添加到系统 `PATH` 环境变量（根据实际安装路径调整）：

```text
# Flutter SDK（鸿蒙版）
C:\flutter_harmonyos\flutter_flutter\bin

# DevEco Studio 工具链
E:\app\HarmonyOS\DevEco Studio\sdk\default\openharmony\toolchains
E:\app\HarmonyOS\DevEco Studio\tools\ohpm\bin
E:\app\HarmonyOS\DevEco Studio\tools\node
E:\app\HarmonyOS\DevEco Studio\tools\hvigor\bin
```

新建系统环境变量：

| 变量名 | 值（示例） |
|--------|-----------|
| `DEVECO_SDK_HOME` | `E:\app\HarmonyOS\DevEco Studio\sdk` |
| `JAVA_HOME` | `C:\Program Files\Android\Android Studio\jbr` 或 DevEco 自带 JDK |

> **重要**：配置完成后必须**重启终端**。

### 1.4 验证环境

```bash
# 验证鸿蒙版 Flutter
flutter --version
# 应显示带有 oh-* 分支标识的版本号

# 验证设备工具
hdc version
# 应显示 HDC (HarmonyOS Device Connector) 版本

# 查看可用设备
flutter devices
# 应列出 HarmonyOS 设备/模拟器
```

---

## 二、已有项目适配鸿蒙

### 2.1 生成鸿蒙工程目录

```bash
cd C:\Users\zrsBook\WorkBuddy\2026-05-16-task-2\countdown_app

# 切换到鸿蒙版 Flutter SDK
set PATH=C:\flutter_harmonyos\flutter_flutter\bin;%PATH%

# 生成鸿蒙平台目录（只生成 ohos，不影响现有 android/windows）
flutter create --platforms ohos .

# 获取依赖（Flutter 会自动处理鸿蒙相关依赖）
flutter pub get
```

执行后项目根目录会新增 `ohos/` 目录。

### 2.2 统一 API 版本号

鸿蒙版 SDK 默认 API 版本可能与你安装的 DevEco Studio SDK 不一致，需要全局替换：

1. 在 DevEco Studio 中查看 Compile SDK Version：`File → Settings → HarmonyOS SDK`
2. 在项目中全局搜索默认版本号（如 `5.0.0`），替换为实际版本（如 `6.0.0`）
3. 需要修改的文件（在 `ohos/` 目录下）：
   - `build-profile.json5`
   - `oh-package.json5`
   - `module.json5`

### 2.3 配置签名

1. 用 **DevEco Studio** 打开 `ohos/` 目录
2. `File → Project Structure → Modules` → 选择 ohos 项目
3. 配置签名方式（推荐自动签名）
4. 重新执行 `flutter run`

### 2.4 运行

```bash
# 连接鸿蒙真机（需开启开发者模式和 USB 调试）
flutter run
# 或指定设备
flutter run -d <device-id>
```

---

## 三、插件兼容性分析与替代方案

### 3.1 当前项目使用的插件

| 插件 | 用途 | 鸿蒙适配状态 | 替代方案 |
|------|------|:-----------:|---------|
| `flutter_riverpod` | 状态管理 | ✅ 纯 Dart | 无需适配 |
| `riverpod_annotation` | 状态管理注解 | ✅ 纯 Dart | 无需适配 |
| `sqflite` | 本地数据库 | ⚠️ 需替换 | `openharmony-sig/flutter_sqflite` |
| `sqflite_common_ffi` | Windows FFI 数据库 | ❌ 不需要 | 鸿蒙用 sqflite 即可 |
| `path_provider` | 路径管理 | ✅ 已适配 | 无需适配 |
| `path` | 路径工具 | ✅ 纯 Dart | 无需适配 |
| `file_picker` | 文件选择 | ✅ 已适配 | 无需适配 |
| `image_picker` | 图片选择 | ✅ 已适配 | 无需适配 |
| `intl` | 日期格式化 | ✅ 纯 Dart | 无需适配 |
| `uuid` | UUID 生成 | ✅ 纯 Dart | 无需适配 |
| `archive` | 压缩/解压 | ✅ 纯 Dart | 无需适配 |
| `share_plus` | 分享 | ✅ 已适配 | 无需适配 |
| `flutter_local_notifications` | 本地通知 | ❌ 未适配 | 需原生插件开发 |
| `home_widget` | 桌面小组件 | ❌ 未适配 | 需用鸿蒙 Widget API |
| `cupertino_icons` | iOS 图标 | ⚠️ 无需 | 鸿蒙不需要 |

### 3.2 分类处理策略

#### ✅ 第一类：纯 Dart 包（无需任何适配）
```
flutter_riverpod, riverpod_annotation, path, intl, uuid, archive
```
这些包完全由 Dart 实现，不依赖平台原生代码，鸿蒙上直接可用。

#### ✅ 第二类：已有鸿蒙适配版（替换依赖源即可）
```
path_provider, file_picker, image_picker, share_plus
```
这些插件在 OpenHarmony TPC 的 `flutter_packages` 仓库中已有适配版本。

**使用方式**：在 `pubspec.yaml` 中通过 git 引用替代版本：

```yaml
# 示例：使用鸿蒙适配版 share_plus
dependency_overrides:
  share_plus:
    git:
      url: https://gitcode.com/OpenHarmony-SIG/flutter_plus_plugins.git
      path: packages/share_plus/share_plus
      ref: master
```

#### ⚠️ 第三类：需要适配（sqflite）
`sqflite` 已有鸿蒙适配版，通过 OpenHarmony SIG 社区维护：

```yaml
# 使用鸿蒙适配版 sqflite
dependency_overrides:
  sqflite:
    git:
      url: https://gitcode.com/openharmony-sig/flutter_sqflite.git
      ref: master
```

> **仓库地址**：
> - https://gitcode.com/openharmony-sig/flutter_sqflite
> - https://gitee.com/openharmony-sig/flutter_sqflite

适配版 API 与原版 `sqflite` 完全兼容，使用方式不变。底层通过鸿蒙的关系型数据库（RDB）实现。

#### ❌ 第四类：需要原生开发

##### flutter_local_notifications → 鸿蒙通知服务

鸿蒙没有直接适配的 Flutter 通知插件，需要开发原生插件封装鸿蒙的 `@ohos.notificationManager` API：

```typescript
// ohos/entry/src/main/ets/plugins/NotificationPlugin.ets
import notificationManager from '@ohos.notificationManager';

export function scheduleNotification(title: string, body: string): void {
  const request: notificationManager.NotificationRequest = {
    id: 1,
    content: {
      contentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
      normal: { title: title, text: body }
    }
  };
  notificationManager.publish(request);
}
```

通过 `MethodChannel` 在 Flutter 侧调用。

##### home_widget → 鸿蒙桌面小组件

鸿蒙有自己的 Widget 开发体系（`@ohos.app.ability.FormExtensionAbility`），开发方式与 Android AppWidgetProvider 完全不同：

1. 在 `ohos/entry/src/main/module.json5` 中声明 Widget ExtensionAbility
2. 创建 `ohos/entry/src/main/ets/widget/CountdownFormAbility.ets`
3. 使用鸿蒙的 `FormExtension` API 渲染卡片数据

由于 `home_widget` 在鸿蒙上不可用，这部分需要用鸿蒙原生方式重新开发，数据同步仍可通过 `shared_preferences` 或本地文件实现。

---

## 四、跨平台代码架构调整

### 4.1 平台条件编译

为支持鸿蒙，需要在代码中添加平台判断：

```dart
import 'dart:io' show Platform;

// 通知服务初始化
void initNotification() {
  if (Platform.isAndroid) {
    // Android 通知初始化
  } else if (Platform.isWindows) {
    // Windows 暂不支持通知
  } else {
    // 鸿蒙 — 通过 MethodChannel 调用原生通知
    // 或使用鸿蒙适配版通知插件（如果有的话）
  }
}

// 桌面小组件数据推送
void pushWidgetData(Map<String, dynamic> data) {
  if (Platform.isAndroid) {
    HomeWidget.saveWidgetData('countdown', data);
  } else {
    // 鸿蒙 — 通过鸿蒙原生 Widget 数据接口
    // 或使用 shared_preferences / 本地文件同步
  }
}
```

### 4.2 推荐的 `dependency_overrides` 配置（鸿蒙构建时）

在 `pubspec.yaml` 中添加（仅鸿蒙构建时生效）：

```yaml
# ====== 鸿蒙构建时取消注释以下配置 ======
# dependency_overrides:
#   sqflite:
#     git:
#       url: https://gitcode.com/openharmony-sig/flutter_sqflite.git
#       ref: master
#   file_picker:
#     git:
#       url: https://gitcode.com/openharmony-tpc/flutter_packages.git
#       path: packages/file_picker/file_picker
#       ref: master
#   image_picker:
#     git:
#       url: https://gitcode.com/openharmony-tpc/flutter_packages.git
#       path: packages/image_picker/image_picker
#       ref: master
#   path_provider:
#     git:
#       url: https://gitcode.com/openharmony-tpc/flutter_packages.git
#       path: packages/path_provider/path_provider
#       ref: master
#   share_plus:
#     git:
#       url: https://gitcode.com/OpenHarmony-SIG/flutter_plus_plugins.git
#       path: packages/share_plus/share_plus
#       ref: master
```

> **提示**：Android/Windows 构建时不要启用 `dependency_overrides`，否则会拉入鸿蒙版插件导致冲突。

---

## 五、ohos 目录结构说明

```
countdown_app/
├── android/          # Android 平台代码
├── windows/          # Windows 平台代码
├── ohos/             # 鸿蒙平台代码（新增）
│   ├── oh-package.json5       # 包管理配置
│   ├── build-profile.json5    # 构建配置
│   ├── entry/                 # 主模块
│   │   ├── src/main/
│   │   │   ├── ets/           # ArkTS 代码（对应 Kotlin/Java）
│   │   │   │   ├── entryability/    # 应用入口
│   │   │   │   └── pages/          # 鸿蒙原生页面（如有）
│   │   │   ├── module.json5  # 模块配置（权限、Ability 声明）
│   │   │   └── resources/    # 鸿蒙资源文件
│   │   └── build-profile.json5
│   └── hvigorfile.ts          # 构建脚本
├── lib/              # Flutter Dart 代码（三端共享）
└── pubspec.yaml
```

---

## 六、鸿蒙权限声明

在 `ohos/entry/src/main/module.json5` 中声明所需权限：

```json5
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.INTERNET" },
      { "name": "ohos.permission.READ_MEDIA" },
      { "name": "ohos.permission.WRITE_MEDIA" },
      { "name": "ohos.permission.NOTIFICATION_CONTROLLER" },
      { "name": "ohos.permission.APP_TRACKING_CONSENT" }
    ]
  }
}
```

---

## 七、完整适配工作清单

### 阶段一：环境搭建（1 天）
- [ ] 安装 DevEco Studio 5.0+
- [ ] 克隆鸿蒙版 Flutter SDK
- [ ] 配置环境变量（PATH、DEVECO_SDK_HOME）
- [ ] 验证 `flutter devices` 能识别鸿蒙设备

### 阶段二：项目适配（1-2 天）
- [ ] `flutter create --platforms ohos .` 生成鸿蒙目录
- [ ] 统一 API 版本号
- [ ] 配置 `dependency_overrides` 替换已适配插件
- [ ] `flutter pub get` 验证依赖解析

### 阶段三：功能适配（2-3 天）
- [ ] 验证 sqflite 数据库读写（使用鸿蒙适配版）
- [ ] 验证 file_picker / image_picker
- [ ] 验证 share_plus 分享功能
- [ ] 开发鸿蒙通知原生插件（MethodChannel）
- [ ] 开发鸿蒙桌面小组件（FormExtension）
- [ ] 添加平台条件编译代码

### 阶段四：测试与发布（1-2 天）
- [ ] 真机测试全部功能
- [ ] UI 适配（状态栏、导航栏、安全区域）
- [ ] 配置签名并打包 HAP
- [ ] 提交华为应用市场

---

## 八、参考资源

| 资源 | 地址 |
|------|------|
| OpenHarmony TPC Flutter SDK | https://gitcode.com/openharmony-tpc/flutter_flutter |
| OpenHarmony TPC 插件仓库 | https://gitcode.com/openharmony-tpc/flutter_packages |
| flutter_sqflite 鸿蒙适配 | https://gitcode.com/openharmony-sig/flutter_sqflite |
| flutter_plus_plugins (share_plus) | https://gitcode.com/OpenHarmony-SIG/flutter_plus_plugins |
| DevEco Studio 下载 | https://developer.huawei.com/consumer/cn/deveco-studio/ |
| 鸿蒙开发者文档 | https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ |
| Flutter 鸿蒙适配教程 | https://cloud.tencent.com/developer/article/2605514 |
